package com.garynunez.mobilelogicpro

import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RadialGradient
import android.graphics.RectF
import android.graphics.Shader
import android.graphics.SweepGradient
import android.graphics.Typeface
import android.media.Image
import android.media.MediaCodec
import android.media.MediaCodecInfo
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import android.provider.MediaStore
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.lerp
import androidx.compose.ui.graphics.toArgb
import java.nio.ByteBuffer
import java.text.DateFormat
import java.util.Date
import kotlin.math.roundToInt

/** What the pictures of one recording show. `drums` is the input number of the drums, null when no drum played. */
class Cards(private val song: String?, private val date: Date, private val settings: Settings, private val strips: Int, private val drums: Int?, private val checks: String, private val clean: Boolean) {
    /** One input in the picture. `detail` is the preset or the drum kit, and `effects` are the effects that are on. */
    class Track(val input: Int, val icon: Path, val tint: Color, val name: String, val detail: String, val effects: List<String>, val muted: Boolean)

    inner class Card(val tag: String, val note: String?, val tracks: List<Track>, val isMix: Boolean) {
        val title = song ?: tr("Recording", "Grabación")
        val date: String = DateFormat.getDateTimeInstance(DateFormat.MEDIUM, DateFormat.SHORT, Language.locale).format(this@Cards.date)
        val key = if (settings.noKey) tr("No key", "Sin tonalidad") else settings.keyName
        val tempo = "${settings.tempo.toInt()} BPM"
        val checks = this@Cards.checks
        val clean = this@Cards.clean
        val tints = tracks.map { it.tint }.ifEmpty { listOf(Theme.green) }
        val icon = if (isMix || tracks.isEmpty()) InstrumentIcon.mix else tracks[0].icon
        /** White for the mix, the color of the input for the other videos. */
        val accent = if (isMix) Color.White else tints[0]
    }

    fun mix() = Card(tr("Mix", "Mezcla"), null, (0 until strips).filter { settings.strips[it].enabled }.map(::track) + listOfNotNull(drums?.let(::drumTrack)), true)

    /** The signal of one input of the interface before the channel strip. */
    fun input(input: Int) = Card("${tr("Input", "Entrada")} $input", tr("Raw signal without effects", "Señal sin efectos"), listOf(track(settings.stripOfInput(input))), false)

    /** The drums before the reverb. null when no drum played. */
    fun drums() = drums?.let { Card("${tr("Input", "Entrada")} $it", "${settings.kit.name}, ${tr("without reverb", "sin reverb")}", listOf(drumTrack(it)), false) }

    private fun track(index: Int): Track {
        val strip = settings.strips[index]
        return Track(settings.input(index), InstrumentIcon.instruments[strip.instrument], Theme.tints[index], trName(strip.kind.name), trName(strip.kind.presets[strip.preset].name), strip.active, strip.muted)
    }

    private fun drumTrack(input: Int) = Track(input, InstrumentIcon.drums, Theme.pink, tr("Drums", "Batería"), settings.kit.name, emptyList(), false)
}

/** Turns an audio recording into a video. The picture is one still image: the badge of the instrument, the song, the settings and the waveform of the recording. The sound takes almost all the storage of a video. */
object RecordingVideo {
    private const val SIDE = 1080

    /** Writes the video to the folder Movies/MobileLogicPro of the phone. */
    fun save(context: Context, sound: AudioFile, card: Cards.Card) {
        val picture = CardPicture(card, sound.bars(CardPicture.BARS), sound.duration / 1_000_000).draw(SIDE)
        val (format, frame) = encode(picture)
        val collection = MediaStore.Video.Media.getContentUri(MediaStore.VOLUME_EXTERNAL_PRIMARY)
        Recorder.insert(context, collection, sound.file.nameWithoutExtension + ".mp4", "video/mp4", "Movies/MobileLogicPro") { file ->
            val extractor = MediaExtractor().apply { setDataSource(sound.file.path) }
            val muxer = MediaMuxer(file.fileDescriptor, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4)
            try {
                extractor.selectTrack(0)
                val videoTrack = muxer.addTrack(format)
                val audioTrack = muxer.addTrack(extractor.getTrackFormat(0))
                muxer.start()
                val info = MediaCodec.BufferInfo()
                info.set(0, frame.remaining(), 0, MediaCodec.BUFFER_FLAG_KEY_FRAME)
                muxer.writeSampleData(videoTrack, frame, info)
                // The audio is copied without a new encoding, so it keeps its quality.
                val buffer = ByteBuffer.allocate(64 * 1024)
                while (true) {
                    val size = extractor.readSampleData(buffer, 0)
                    if (size < 0) break
                    info.set(0, size, extractor.sampleTime, MediaCodec.BUFFER_FLAG_KEY_FRAME)
                    muxer.writeSampleData(audioTrack, buffer, info)
                    extractor.advance()
                }
                // An empty sample at the end of the sound makes the one frame show until then.
                info.set(0, 0, sound.duration, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                muxer.writeSampleData(videoTrack, ByteBuffer.allocate(0), info)
                muxer.stop()
            } finally {
                muxer.release()
                extractor.release()
            }
        }
    }

    /** One H.264 frame with the picture, and its format. */
    private fun encode(picture: Bitmap): Pair<MediaFormat, ByteBuffer> {
        val format = MediaFormat.createVideoFormat(MediaFormat.MIMETYPE_VIDEO_AVC, SIDE, SIDE)
        format.setInteger(MediaFormat.KEY_COLOR_FORMAT, MediaCodecInfo.CodecCapabilities.COLOR_FormatYUV420Flexible)
        format.setInteger(MediaFormat.KEY_COLOR_STANDARD, MediaFormat.COLOR_STANDARD_BT709)
        format.setInteger(MediaFormat.KEY_COLOR_RANGE, MediaFormat.COLOR_RANGE_LIMITED)
        format.setInteger(MediaFormat.KEY_COLOR_TRANSFER, MediaFormat.COLOR_TRANSFER_SDR_VIDEO)
        format.setInteger(MediaFormat.KEY_BIT_RATE, 12_000_000)
        format.setInteger(MediaFormat.KEY_FRAME_RATE, 30)
        format.setInteger(MediaFormat.KEY_I_FRAME_INTERVAL, 1)
        val codec = MediaCodec.createEncoderByType(MediaFormat.MIMETYPE_VIDEO_AVC)
        try {
            codec.configure(format, null, null, MediaCodec.CONFIGURE_FLAG_ENCODE)
            codec.start()
            val first = codec.dequeueInputBuffer(1_000_000)
            fill(codec.getInputImage(first)!!, picture)
            codec.queueInputBuffer(first, 0, SIDE * SIDE * 3 / 2, 0, 0)
            codec.queueInputBuffer(codec.dequeueInputBuffer(1_000_000), 0, 0, 33_333, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
            val info = MediaCodec.BufferInfo()
            var result: MediaFormat? = null
            val end = System.nanoTime() + 5_000_000_000
            while (System.nanoTime() < end) {
                val index = codec.dequeueOutputBuffer(info, 10_000)
                if (index == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) result = codec.outputFormat
                if (index < 0) continue
                val data = codec.getOutputBuffer(index)!!
                if (info.size > 0 && info.flags and MediaCodec.BUFFER_FLAG_CODEC_CONFIG == 0) {
                    data.position(info.offset).limit(info.offset + info.size)
                    val frame = ByteBuffer.allocateDirect(info.size).put(data).flip() as ByteBuffer
                    return result!! to frame
                }
                codec.releaseOutputBuffer(index, false)
            }
            error(tr("The image of the video was not made.", "La imagen del video no se hizo."))
        } finally {
            codec.release()
        }
    }

    /** Writes the picture as brightness and two colour values (BT.709). The encoder takes one colour for each 2 by 2 pixels. */
    private fun fill(image: Image, picture: Bitmap) {
        val pixels = IntArray(SIDE * SIDE)
        picture.getPixels(pixels, 0, SIDE, 0, 0, SIDE, SIDE)
        fun plane(index: Int, step: Int, red: Float, green: Float, blue: Float, base: Float) {
            val plane = image.planes[index]
            for (y in 0 until SIDE / step) for (x in 0 until SIDE / step) {
                var r = 0
                var g = 0
                var b = 0
                for (dy in 0 until step) for (dx in 0 until step) {
                    val pixel = pixels[(y * step + dy) * SIDE + x * step + dx]
                    r += pixel shr 16 and 0xFF
                    g += pixel shr 8 and 0xFF
                    b += pixel and 0xFF
                }
                val value = base + (red * r + green * g + blue * b) / (step * step)
                plane.buffer.put(y * plane.rowStride + x * plane.pixelStride, value.roundToInt().toByte())
            }
        }
        plane(0, 1, 0.1826f, 0.6142f, 0.0620f, 16f)
        plane(1, 2, -0.1006f, -0.3386f, 0.4392f, 128f)
        plane(2, 2, 0.4392f, -0.3989f, -0.0403f, 128f)
    }
}

/** The still image of the video: the background, the header, the badge, the text, the waveform and the line about the sound problems. Positions are in points from the top left, in a square of 540 points. */
private class CardPicture(private val card: Cards.Card, private val bars: List<Float>, private val seconds: Long) {
    private val badgeX = if (card.isMix) 88f else 270f
    private val badgeY = if (card.isMix) 122f else 150f
    private val badgeSize = if (card.isMix) 104f else 150f
    private lateinit var canvas: Canvas

    fun draw(side: Int): Bitmap {
        val bitmap = Bitmap.createBitmap(side, side, Bitmap.Config.ARGB_8888)
        canvas = Canvas(bitmap)
        canvas.scale(side / 540f, side / 540f)
        background()
        header()
        canvas.drawCircle(badgeX, badgeY, badgeSize / 2, fill(Color.Black).apply { setShadowLayer(badgeSize / 5, 0f, 0f, card.accent.copy(0.45f).toArgb()) })
        badge(card.icon, card.tints, badgeX, badgeY, badgeSize)
        if (card.isMix) mix() else single()
        wave()
        text("0:00", 32f, 469f, 13f, 600, Color.White.copy(0.5f))
        text("%d:%02d".format(seconds / 60, seconds % 60), 508f, 469f, 13f, 600, Color.White.copy(0.5f), align = 1f)
        seal(39f, 504f)
        text(card.checks, 53f, 504f, 13f, 500, Theme.secondary, width = 455f)
        return bitmap
    }

    private fun fill(color: Color) = Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color.toArgb() }

    private fun shaded(shader: Shader) = Paint(Paint.ANTI_ALIAS_FLAG or Paint.DITHER_FLAG).apply { this.shader = shader }

    private fun outline(color: Color, width: Float = 1f) = fill(color).apply {
        style = Paint.Style.STROKE
        strokeWidth = width
    }

    private fun Color.toWhite(share: Float) = lerp(this, Color.White, share)

    /** Draws one line of text around the height `y`, smaller when it is wider than `width`. `align` is 0 for a start at `x`, 0.5 for the middle at `x` and 1 for an end at `x`. Returns the width. */
    private fun text(text: String, x: Float, y: Float, size: Float, weight: Int, color: Color, align: Float = 0f, width: Float = 476f, spacing: Float = 0f): Float {
        val paint = fill(color).apply {
            textSize = size
            typeface = Typeface.create(Typeface.SANS_SERIF, weight, false)
            letterSpacing = spacing / size
        }
        val natural = paint.measureText(text)
        if (natural > width) paint.textSize = size * width / natural
        val used = minOf(natural, width)
        canvas.drawText(text, x - align * used, y - (paint.ascent() + paint.descent()) / 2, paint)
        return used
    }

    private fun measure(text: String, size: Float, weight: Int) = Paint().apply {
        textSize = size
        typeface = Typeface.create(Typeface.SANS_SERIF, weight, false)
    }.measureText(text)

    /** Light from the color of each input on a dark ground, and circles around the badge like the waves of a sound. */
    private fun background() {
        canvas.drawColor(Theme.ground.toArgb())
        fun glow(color: Color, opacity: Float, x: Float, y: Float, radius: Float) =
            canvas.drawRect(0f, 0f, 540f, 540f, shaded(RadialGradient(x, y, radius, color.copy(opacity).toArgb(), color.copy(0f).toArgb(), Shader.TileMode.CLAMP)))
        val tint = card.tints[0]
        if (card.isMix) {
            val spots = listOf(54f to 81f, 513f to 54f, 497f to 432f, 43f to 497f, 270f to 270f)
            card.tints.forEachIndexed { i, color -> glow(color, 0.3f, spots[i % 5].first, spots[i % 5].second, 340f) }
        } else {
            glow(tint, 0.5f, badgeX, badgeY, 330f)
            glow(tint.toWhite(0.3f), 0.2f, 540f, 540f, 380f)
            glow(tint, 0.1f, 0f, 540f, 300f)
        }
        listOf(20, 46, 78, 116, 160, 210).forEachIndexed { i, gap -> canvas.drawCircle(badgeX, badgeY, badgeSize / 2 + gap, outline(Color.White.copy(0.09f - i * 0.012f))) }
        val dark = intArrayOf(0, 0, Color.Black.copy(0.5f).toArgb())
        canvas.drawRect(0f, 0f, 540f, 540f, shaded(RadialGradient(270f, 270f, 420f, dark, floatArrayOf(0f, 230f / 420, 1f), Shader.TileMode.CLAMP)))
    }

    private fun shape(path: Path, x: Float, y: Float, size: Float, paint: Paint) {
        canvas.save()
        canvas.translate(x, y)
        canvas.scale(size / 100, size / 100)
        canvas.drawPath(path, paint)
        canvas.restore()
    }

    private fun header() {
        val quiet = Color.White.copy(0.45f)
        shape(InstrumentIcon.waveform(), 32f, 32f, 14f, fill(quiet))
        text("MOBILELOGICPRO", 52f, 39f, 11f, 700, quiet, spacing = 2.5f)
        val tag = card.tag.uppercase()
        val width = measure(tag, 11f, 800) + 1.5f * tag.length + 20
        capsule(RectF(508 - width, 27f, 508f, 51f), card.accent.copy(0.18f), card.accent.copy(0.45f))
        text(tag, 508 - width + 10, 39f, 11f, 800, card.accent.toWhite(0.35f), spacing = 1.5f)
    }

    private fun capsule(area: RectF, color: Color, border: Color? = null, radius: Float = area.height() / 2) {
        canvas.drawRoundRect(area, radius, radius, fill(color))
        if (border != null) canvas.drawRoundRect(RectF(area).apply { inset(0.5f, 0.5f) }, radius, radius, outline(border))
    }

    /** One input: the badge in the middle, and the text under it. */
    private fun single() {
        text(card.title, 270f, 266f, 36f, 800, Color.White, 0.5f)
        text(card.tracks.firstOrNull()?.name ?: "", 270f, 305f, 20f, 700, card.accent.toWhite(0.3f), 0.5f)
        card.note?.let { text(it, 270f, 328f, 14f, 500, Theme.secondary, 0.5f) }
        val chips = listOf(note to card.key, metronome to card.tempo, calendar to card.date)
        var x = 270 - (chips.sumOf { chipWidth(it.second).toDouble() }.toFloat() + 16) / 2
        for ((icon, text) in chips) x += chip(icon, text, x, 366f) + 8
    }

    private fun chipWidth(text: String) = measure(text, 13f, 600) + 38

    private fun chip(icon: Path, text: String, x: Float, y: Float): Float {
        val width = chipWidth(text)
        capsule(RectF(x, y - 14, x + width, y + 14), Color.White.copy(0.08f), Color.White.copy(0.1f))
        shape(icon, x + 10, y - 6.5f, 13f, fill(card.accent.toWhite(0.3f)))
        text(text, x + 28, y, 13f, 600, Color.White)
        return width
    }

    /** The mix: the badge and the title at the top, and one row for each input. */
    private fun mix() {
        text(card.title, 160f, 92f, 30f, 800, Color.White, width = 348f)
        text(card.date, 160f, 120f, 14f, 500, Theme.secondary, width = 348f)
        val width = chip(note, card.key, 160f, 154f)
        chip(metronome, card.tempo, 168 + width, 154f)
        // Up to three inputs have large rows. Five inputs fill the space with small rows.
        val compact = card.tracks.size > 3
        val height = if (compact) 35f else 54f
        val gap = if (compact) 3f else 8f
        var y = 292 - (card.tracks.size * (height + gap) - gap) / 2
        for (track in card.tracks) {
            row(track, y, height, compact)
            y += height + gap
        }
    }

    private fun row(track: Cards.Track, y: Float, height: Float, compact: Boolean) {
        val middle = y + height / 2
        val badge = if (compact) 28f else 40f
        val opacity = if (track.muted) 0.45f else 1f
        capsule(RectF(32f, y, 508f, y + height), Color.White.copy(0.05f), track.tint.copy(0.3f), 12f)
        text("${track.input}", 42f, middle, 13f, 700, Color.White.copy(0.4f))
        badge(track.icon, listOf(track.tint), 64 + badge / 2, middle, badge)
        var end = 498f
        val chips = track.effects.take(2) + if (track.effects.size > 2) listOf("+${track.effects.size - 2}") else emptyList()
        for (chip in chips.reversed()) {
            val width = measure(chip, 10.5f, 600) + 14
            capsule(RectF(end - width, middle - 9.5f, end, middle + 9.5f), track.tint.copy(0.18f))
            text(chip, end - width + 7, middle, 10.5f, 600, track.tint.toWhite(0.4f))
            end -= width + 10
        }
        if (track.muted) {
            shape(speakerOff, end - 14, middle - 7, 14f, fill(Theme.red))
            end -= 24
        }
        val x = 74 + badge
        text(track.name, x, middle - if (compact) 7f else 9f, if (compact) 14f else 17f, 700, Color.White.copy(opacity), width = end - x)
        text(track.detail, x, middle + if (compact) 8f else 11f, if (compact) 11f else 13f, 500, Theme.secondary.copy(opacity), width = end - x)
    }

    /** A circle in the color of the input, or in the colors of all inputs for the mix, with the drawing of the instrument. */
    private fun badge(icon: Path, tints: List<Color>, x: Float, y: Float, size: Float) {
        val radius = size / 2
        val shader = if (tints.size > 1) {
            SweepGradient(x, y, (tints + tints[0]).map { it.toArgb() }.toIntArray(), null)
        } else {
            LinearGradient(x - radius, y - radius, x + radius, y + radius, tints[0].toWhite(0.15f).toArgb(), lerp(tints[0], Color.Black, 0.4f).toArgb(), Shader.TileMode.CLAMP)
        }
        canvas.drawCircle(x, y, radius, shaded(shader))
        canvas.drawCircle(x, y, radius, shaded(LinearGradient(x, y - radius, x, y, Color.White.copy(0.3f).toArgb(), Color.White.copy(0f).toArgb(), Shader.TileMode.CLAMP)))
        val border = maxOf(1f, size / 80)
        canvas.drawCircle(x, y, radius - border / 2, outline(Color.White.copy(0.3f), border))
        shape(icon, x - size * 0.31f, y - size * 0.31f, size * 0.62f, fill(Color.White))
    }

    /** Mirrored bars of the loudness, from the start of the recording on the left to its end on the right. */
    private fun wave() {
        val tints = card.tints
        val paint = shaded(if (card.isMix) {
            val colors = tints.map { it.toWhite(0.15f).toArgb() }
            LinearGradient(32f, 0f, 508f, 0f, (if (colors.size > 1) colors else colors + colors).toIntArray(), null, Shader.TileMode.CLAMP)
        } else {
            LinearGradient(0f, 404f, 0f, 452f, intArrayOf(tints[0].toArgb(), tints[0].toWhite(0.5f).toArgb(), tints[0].toArgb()), null, Shader.TileMode.CLAMP)
        })
        val pitch = 476f / bars.size
        bars.forEachIndexed { i, bar ->
            val half = maxOf(pitch * 0.6f, bar * 48) / 2
            val x = 32 + i * pitch
            canvas.drawRoundRect(x + pitch * 0.2f, 428 - half, x + pitch * 0.8f, 428 + half, pitch * 0.3f, pitch * 0.3f, paint)
        }
    }

    /** A green seal when the recording has no sound problem, or else an orange warning sign. */
    private fun seal(x: Float, y: Float) {
        val mark = outline(Color.Black, 1.8f).apply { strokeCap = Paint.Cap.ROUND }
        if (card.clean) {
            canvas.drawCircle(x, y, 7f, fill(Theme.green))
            canvas.drawPath(polygon(false, x - 3, y, x - 0.8f, y + 2.5f, x + 3.2f, y - 2.5f), mark)
        } else {
            canvas.drawPath(polygon(true, x, y - 7, x + 7.5f, y + 6.5f, x - 7.5f, y + 6.5f), fill(Theme.orange))
            canvas.drawLine(x, y - 2.5f, x, y + 1.5f, mark)
            canvas.drawPoint(x, y + 4.5f, mark)
        }
    }

    companion object {
        const val BARS = 96

        private fun polygon(closed: Boolean, vararg points: Float) = Path().apply {
            moveTo(points[0], points[1])
            for (i in 2 until points.size step 2) lineTo(points[i], points[i + 1])
            if (closed) close()
        }

        private fun outline(path: Path, width: Float) = Path().also {
            Paint().apply {
                style = Paint.Style.STROKE
                strokeWidth = width
                strokeCap = Paint.Cap.ROUND
            }.getFillPath(path, it)
        }

        // Small drawings in a square of 100 by 100 units.
        private val note = Path().apply {
            addOval(18f, 62f, 58f, 94f, Path.Direction.CW)
            addRect(48f, 8f, 58f, 80f, Path.Direction.CW)
            addPath(polygon(true, 58f, 8f, 86f, 26f, 86f, 44f, 58f, 28f))
        }
        private val metronome = outline(polygon(true, 38f, 10f, 62f, 10f, 82f, 90f, 18f, 90f), 10f).apply { addPath(outline(polygon(false, 50f, 72f, 84f, 22f), 10f)) }
        private val calendar = outline(Path().apply { addRoundRect(RectF(12f, 18f, 88f, 90f), 12f, 12f, Path.Direction.CW) }, 10f).apply {
            addRect(12f, 28f, 88f, 46f, Path.Direction.CW)
            addRect(28f, 6f, 38f, 26f, Path.Direction.CW)
            addRect(62f, 6f, 72f, 26f, Path.Direction.CW)
        }
        private val speakerOff = polygon(true, 6f, 34f, 28f, 34f, 56f, 10f, 56f, 90f, 28f, 66f, 6f, 66f).apply {
            addPath(outline(polygon(false, 68f, 38f, 94f, 62f), 9f))
            addPath(outline(polygon(false, 94f, 38f, 68f, 62f), 9f))
        }
    }
}
