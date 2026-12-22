package com.garynunez.mobilelogicpro

import android.content.ContentValues
import android.content.Context
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.provider.MediaStore
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import kotlin.concurrent.thread
import kotlin.math.log10
import kotlin.math.sqrt

/** Records the mix, each input before its effects and the drums to audio files, and saves each one as a video in the folder Movies/MobileLogicPro of the phone. An audio file is removed only after its video is saved, so a failure does not lose the recording. */
class Recorder(private val context: Context, private val report: (String) -> Unit) {
    /** The start of the recording that runs, in milliseconds. */
    var since by mutableStateOf<Long?>(null)
        private set
    var saving by mutableStateOf(false)
        private set
    /** The thread that takes the sound from the engine. */
    var reader: Thread? = null
        private set
    private val scope = MainScope()
    @Volatile private var stopping = false
    @Volatile private var failure: Exception? = null
    private var tracks = listOf<Track>()

    private class Track(val input: Int?, val drums: Boolean, val file: AudioFile, vararg val sources: Int)

    fun start(inputs: List<Int>) {
        val now = System.currentTimeMillis()
        val folder = context.getExternalFilesDir(null) ?: context.filesDir
        val name = "${tr("Gig", "Grabación")} ${SimpleDateFormat("yyyy-MM-dd HH.mm.ss", Locale.US).format(Date(now))}"
        val word = tr("input", "entrada")
        val drums = (context as App).audio.drumInput
        try {
            // The sources are the tracks of `Native.readRecording`.
            tracks = listOf(Track(null, false, AudioFile(File(folder, "$name.m4a"), 2), 0, 1)) +
                inputs.map { Track(it, false, AudioFile(File(folder, "$name $word $it.m4a"), 1), 1 + it) } +
                Track(null, true, AudioFile(File(folder, "$name $word $drums.m4a"), 1), 6)
        } catch (error: Exception) {
            report(tr("Recording did not start: ${error.message}", "La grabación no inició: ${error.message}"))
            return
        }
        stopping = false
        failure = null
        since = now
        reader = thread(name = "recorder") {
            val samples = ShortArray(7 * BLOCK)
            Native.record(true)
            if (stopping) Native.record(false)
            while (true) {
                val count = Native.readRecording(samples, BLOCK)
                if (count < 0) break
                if (count == 0) {
                    Thread.sleep(20)
                    continue
                }
                // After a failure the loop only empties the queues.
                if (failure == null) try {
                    for (track in tracks) track.file.write(samples, track.sources.map { it * BLOCK }, count)
                } catch (error: Exception) {
                    failure = error
                }
            }
            for (track in tracks) try {
                track.file.close()
            } catch (error: Exception) {
                failure = failure ?: error
            }
        }
    }

    fun stop(cards: Cards) {
        stopping = true
        Native.record(false)
        since = null
        saving = true
        scope.launch {
            val problem = withContext(Dispatchers.IO) {
                reader?.join()
                var problem = failure
                for (track in tracks) {
                    val card = if (track.drums) cards.drums() else if (track.input != null) cards.input(track.input) else cards.mix()
                    if (card == null) {
                        track.file.file.delete()
                        continue
                    }
                    try {
                        RecordingVideo.save(context, track.file, card)
                        track.file.file.delete()
                    } catch (error: Exception) {
                        problem = problem ?: error
                        if (runCatching { saveSound(track.file.file) }.isSuccess) track.file.file.delete()
                    }
                }
                problem
            }
            saving = false
            if (problem != null) report(tr("A video was not saved. The recordings without a video are in the folder Music/MobileLogicPro of the phone. ${problem.message}", "Un video no se guardó. Las grabaciones sin video están en la carpeta Music/MobileLogicPro del teléfono. ${problem.message}"))
        }
    }

    private fun saveSound(file: File) {
        val uri = MediaStore.Audio.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        insert(context, uri, file.name, "audio/mp4", "Music/MobileLogicPro") { target ->
            ParcelFileDescriptor.AutoCloseOutputStream(target).use { output -> file.inputStream().use { it.copyTo(output) } }
        }
    }

    companion object {
        private const val BLOCK = 4096

        /** Makes a file in a folder that every app can see. The file appears when `write` ends without an error. */
        fun insert(context: Context, collection: Uri, name: String, type: String, folder: String, write: (ParcelFileDescriptor) -> Unit) {
            val resolver = context.contentResolver
            val values = ContentValues().apply {
                put(MediaStore.MediaColumns.DISPLAY_NAME, name)
                put(MediaStore.MediaColumns.MIME_TYPE, type)
                put(MediaStore.MediaColumns.RELATIVE_PATH, folder)
                put(MediaStore.MediaColumns.IS_PENDING, 1)
            }
            val uri = resolver.insert(collection, values) ?: error("no new file")
            try {
                (resolver.openFileDescriptor(uri, "rw") ?: error("the file does not open")).use(write)
                resolver.update(uri, ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) }, null, null)
            } catch (error: Exception) {
                resolver.delete(uri, null, null)
                throw error
            }
        }
    }
}

/** An AAC file at 192 kbit/s, and the loudness of the sound for the waveform. */
class AudioFile(val file: File, private val channels: Int) {
    private val codec = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_AUDIO_AAC)
    private val muxer = MediaMuxer(file.path, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
    private val info = MediaCodec.BufferInfo()
    private var track = -1
    private var frames = 0L
    /** The loudness of each tenth of a second. */
    private val loudness = mutableListOf<Float>()
    private val sums = DoubleArray(channels)
    private var summed = 0

    init {
        val format = MediaFormat.createAudioFormat(MediaFormat.MIMETYPE_AUDIO_AAC, RATE, channels)
        format.setInteger(MediaFormat.KEY_AAC_PROFILE, MediaCodecInfo.CodecProfileLevel.AACObjectLC)
        format.setInteger(MediaFormat.KEY_BIT_RATE, 192_000)
        codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
        codec.start()
    }

    /** Microseconds. */
    val duration get() = frames * 1_000_000 / RATE

    /** `starts` has the place of the first sample of each channel in `samples`. */
    fun write(samples: ShortArray, starts: List<Int>, count: Int) {
        measure(samples, starts, count)
        var done = 0
        while (done < count) {
            drain(false)
            val index = codec.dequeueInputBuffer(10_000)
            if (index < 0) continue
            val target = codec.getInputBuffer(index)!!.asShortBuffer()
            val part = minOf(count - done, target.capacity() / channels)
            for (i in done until done + part) for (start in starts) target.put(samples[start + i])
            codec.queueInputBuffer(index, 0, part * channels * 2, duration, 0)
            frames += part
            done += part
        }
    }

    private fun measure(samples: ShortArray, starts: List<Int>, count: Int) {
        for (i in 0 until count) {
            starts.forEachIndexed { channel, start -> (samples[start + i] / 32768.0).let { sums[channel] += it * it } }
            summed += 1
            if (summed == RATE / 10) {
                loudness += sqrt(sums.max() / summed).toFloat()
                sums.fill(0.0)
                summed = 0
            }
        }
    }

    /** Moves what the encoder has made to the file. `end` true waits for the last part. */
    private fun drain(end: Boolean) {
        while (true) {
            val index = codec.dequeueOutputBuffer(info, if (end) 10_000 else 0)
            if (index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                track = muxer.addTrack(codec.outputFormat)
                muxer.start()
            } else if (index >= 0) {
                if (info.size > 0 && info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG == 0) muxer.writeSampleData(track, codec.getOutputBuffer(index)!!, info)
                codec.releaseOutputBuffer(index, false)
                if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) return
            } else if (!end) return
        }
    }

    fun close() {
        try {
            var index = -1
            while (index < 0) {
                drain(false)
                index = codec.dequeueInputBuffer(10_000)
            }
            codec.queueInputBuffer(index, 0, 0, duration, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
            drain(true)
            muxer.stop()
        } finally {
            codec.release()
            muxer.release()
        }
    }

    /** One value for each bar of the waveform, from 0 for silence or 24 dB below the loudest moment, to 1 for the loudest moment. */
    fun bars(count: Int): List<Float> {
        val loudest = loudness.maxOrNull() ?: 0f
        // A recording that stays 60 dB below full level counts as silence, for example an input with nothing connected.
        if (loudest <= 0.001f) return List(count) { 0f }
        return List(count) { bar ->
            val start = bar * loudness.size / count
            val part = loudness.subList(start, maxOf((bar + 1) * loudness.size / count, start + 1))
            maxOf(0f, 1 + 20 * log10(maxOf(part.average().toFloat(), 1e-9f) / loudest) / 24)
        }
    }

    private companion object {
        const val RATE = 48000
    }
}
