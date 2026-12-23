package com.garynunez.mobilelogicpro

import android.content.ContentValues
import android.content.Context
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaFormat
import android.media.MediaMuxer
import android.net.Uri
import android.os.ParcelFileDescriptor
import android.os.Process
import android.provider.MediaStore
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import java.io.File
import java.io.FileInputStream
import java.io.FileOutputStream
import java.nio.ByteBuffer
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.atomic.AtomicInteger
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
    var writer: Thread? = null
        private set
    private var encoder: Thread? = null
    /** Blocks in the raw file. */
    private val blocks = AtomicInteger()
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
        blocks.set(0)
        since = now
        val raw = File(folder, "recording.raw")
        val writing = thread(name = "recording") { write(raw) }
        writer = writing
        encoder = thread(name = "encoding") { encode(raw, writing) }
    }

    /** Copies the sound from the engine to one raw file. It does nothing slow, so it is always in time. */
    private fun write(raw: File) {
        Process.setThreadPriority(Process.THREAD_PRIORITY_AUDIO)
        val samples = ShortArray(TRACKS * BLOCK)
        val bytes = ByteBuffer.allocate(2 * samples.size)
        val shorts = bytes.asShortBuffer()
        var output: FileOutputStream? = null
        try {
            output = FileOutputStream(raw)
        } catch (error: Exception) {
            failure = error
        }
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
                shorts.clear()
                for (track in 0 until TRACKS) shorts.put(samples, track * BLOCK, count)
                output!!.write(bytes.array(), 0, 2 * TRACKS * count)
                blocks.incrementAndGet()
            } catch (error: Exception) {
                failure = error
            }
        }
        output?.close()
    }

    /** Encodes the raw file while it grows. The encoder can be slower than the sound for some time, for example when the phone is hot: then it needs longer after the end. */
    private fun encode(raw: File, writer: Thread) {
        var done = 0
        try {
            while (!raw.exists() && writer.isAlive) Thread.sleep(20)
            FileInputStream(raw).use { input ->
                val bytes = ByteArray(2 * TRACKS * BLOCK)
                val samples = ShortArray(TRACKS * BLOCK)
                while (true) {
                    // Read before `blocks`, so no block between the two gets lost.
                    val ended = !writer.isAlive
                    val ready = blocks.get()
                    if (done == ready) {
                        if (ended) break
                        Thread.sleep(50)
                        continue
                    }
                    // Only the last block can be shorter.
                    val size = input.readNBytes(bytes, 0, bytes.size)
                    val count = size / 2 / TRACKS
                    ByteBuffer.wrap(bytes).asShortBuffer().get(samples, 0, TRACKS * count)
                    for (track in tracks) track.file.write(samples, track.sources.map { it * count }, count)
                    done += 1
                }
            }
        } catch (error: Exception) {
            failure = failure ?: error
        }
        for (track in tracks) try {
            track.file.close()
        } catch (error: Exception) {
            failure = failure ?: error
        }
        raw.delete()
    }

    fun stop(cards: Cards) {
        stopping = true
        Native.record(false)
        since = null
        saving = true
        scope.launch {
            val problem = withContext(Dispatchers.IO) {
                encoder?.join()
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
        /** The tracks of `Native.readRecording`. */
        private const val TRACKS = 7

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
        // Plain loops on arrays: a list or a buffer call for each sample is too slow.
        val sound = ShortArray(count * channels)
        for (channel in 0 until channels) {
            val start = starts[channel]
            for (i in 0 until count) sound[i * channels + channel] = samples[start + i]
        }
        measure(sound, count)
        var done = 0
        while (done < count) {
            drain(false)
            val index = codec.dequeueInputBuffer(10_000)
            if (index < 0) continue
            val target = codec.getInputBuffer(index)!!.asShortBuffer()
            val part = minOf(count - done, target.capacity() / channels)
            target.put(sound, done * channels, part * channels)
            codec.queueInputBuffer(index, 0, part * channels * 2, duration, 0)
            frames += part
            done += part
        }
    }

    private fun measure(sound: ShortArray, count: Int) {
        for (i in 0 until count) {
            for (channel in 0 until channels) {
                val sample = sound[i * channels + channel] / 32768.0
                sums[channel] += sample * sample
            }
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
