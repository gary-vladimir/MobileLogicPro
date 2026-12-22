package com.garynunez.mobilelogicpro

import android.graphics.Matrix
import android.graphics.Paint
import android.graphics.Path
import android.graphics.RectF

/** Drawing of a sound source for the badges of the recording videos. Each drawing is one white shape in a square of 100 by 100 units: holes in the shape show the details, for example the sound hole of a guitar or the black keys of a piano. */
object InstrumentIcon {
    /** In the order of `Instrument.all`. */
    val instruments by lazy { listOf(microphone(), acousticGuitar(), electricGuitar(), keyboard(), ukulele(), waveform()) }
    val drums by lazy(::snare)
    val mix by lazy(::faders)

    /** A studio microphone in its holder, on a stand. */
    private fun microphone(): Path {
        val head = (0..4).fold(box(33f, 4f, 67f, 58f, 17f)) { path, i -> path - box(39f, 13f + i * 7, 61f, 16.5f + i * 7, 1.75f) }
        val arc = Path().apply {
            moveTo(24f, 32f)
            lineTo(24f, 46f)
            cubicTo(24f, 81f, 76f, 81f, 76f, 46f)
            lineTo(76f, 32f)
        }
        return head + stroked(arc, 5f) + box(24f, 36f, 34f, 40f) + box(66f, 36f, 76f, 40f) + circle(24f, 38f, 4f) + circle(76f, 38f, 4f) +
            box(47.5f, 72f, 52.5f, 88f) + box(30f, 87f, 70f, 94f, 3.5f)
    }

    /** Guitars stand upright in their square, then turn so that the neck points to the top right. */
    private fun acousticGuitar(): Path {
        val body = circle(50f, 73f, 21f) + circle(50f, 47f, 15f) + box(46.5f, 10f, 53.5f, 40f) + box(43f, 0f, 57f, 14f, 3f)
        val pegs = listOf(3.5f, 7.5f, 11.5f).fold(body) { path, y -> path + circle(41.5f, y, 1.8f) + circle(58.5f, y, 1.8f) }
        return turned(pegs - circle(50f, 53f, 6.5f) - box(42f, 78f, 58f, 81.5f, 1.5f), 40f)
    }

    private fun electricGuitar(): Path {
        val body = circle(50f, 72f, 20f) + ellipse(50f, 56f, 17f, 13f) + turned(ellipse(36.5f, 43f, 5.5f, 14f), -14f, 36.5f, 43f) + turned(ellipse(64f, 46.5f, 5f, 11.5f), 16f, 64f, 46.5f) +
            box(46.5f, 10f, 53.5f, 50f) + box(46.5f, 0f, 59f, 14f, 3f)
        return turned(body - box(41f, 57f, 59f, 60.5f, 1.75f) - box(41f, 65f, 59f, 68.5f, 1.75f) - box(42f, 76f, 58f, 79f, 1.5f) - circle(61f, 84f, 2.2f) - circle(55.5f, 88.5f, 2.2f), 40f)
    }

    /** Shorter and rounder than the acoustic guitar, with four tuning pegs. */
    private fun ukulele(): Path {
        val body = circle(50f, 73f, 15f) + circle(50f, 54f, 12.5f) + box(46.5f, 22f, 53.5f, 45f) + box(44f, 10f, 56f, 22f, 3f)
        val pegs = listOf(13f, 18f).fold(body) { path, y -> path + circle(42f, y, 2f) + circle(58f, y, 2f) }
        return turned(pegs - circle(50f, 57f, 5f) - box(44f, 76f, 56f, 79f, 1.5f), 35f)
    }

    /** One octave of a keyboard below its cover. */
    private fun keyboard(): Path {
        val width = 88f / 7
        val whites = (0..6).fold(box(6f, 18f, 94f, 29f, 3f)) { path, i -> path + box(6 + i * width + 0.9f, 33f, 6 + (i + 1) * width - 0.9f, 84f, 2.5f) }
        return listOf(1, 2, 4, 5, 6).fold(whites) { path, i -> path - box(6 + i * width - 4, 31f, 6 + i * width + 4, 62f, 1.5f) }
    }

    fun waveform() = listOf(20, 42, 64, 86, 54, 74, 36, 58, 24).foldIndexed(Path()) { i, path, height -> path + box(10 + i * 9.5f, 50 - height / 2f, 16 + i * 9.5f, 50 + height / 2f, 3f) }

    /** A snare drum with two crossed sticks. A gap around each stick keeps it apart from what is behind it. */
    private fun snare(): Path {
        val shell = box(16f, 50f, 84f, 82f) + ellipse(50f, 82f, 34f, 9f) + ellipse(50f, 50f, 34f, 9f) - ellipse(50f, 50f, 31.5f, 7.4f) + ellipse(50f, 50f, 29.5f, 5.8f)
        val drum = (0..4).fold(shell) { path, i -> path - box(22.5f + i * 13, 61f, 25.5f + i * 13, 73f, 1.5f) }
        val hoop = Path().apply {
            moveTo(16f, 76f)
            cubicTo(16f, 88f, 84f, 88f, 84f, 76f)
        }
        val left = line(18f, 8f, 62f, 46f, 4.5f) + circle(62f, 46f, 3.2f)
        val right = line(82f, 8f, 38f, 46f, 4.5f) + circle(38f, 46f, 3.2f)
        val gap = line(82f, 8f, 38f, 46f, 10f) + circle(38f, 46f, 5.5f)
        return drum - stroked(hoop, 2f) - line(18f, 8f, 62f, 46f, 10f) - gap + (left - gap) + right
    }

    /** Three faders of a mixing desk. */
    private fun faders(): Path {
        val caps = listOf(27f to 64f, 50f to 32f, 73f to 50f)
        val lines = caps.fold(Path()) { path, (x, _) -> path + box(x - 2, 8f, x + 2, 92f, 2f) }
        return caps.fold(lines) { path, (x, y) -> path - box(x - 13, y - 9, x + 13, y + 9, 5f) + box(x - 10, y - 6, x + 10, y + 6, 3f) - box(x - 7, y - 1, x + 7, y + 1) }
    }

    private operator fun Path.plus(other: Path) = Path(this).also { it.op(other, Path.Op.UNION) }

    private operator fun Path.minus(other: Path) = Path(this).also { it.op(other, Path.Op.DIFFERENCE) }

    private fun box(x0: Float, y0: Float, x1: Float, y1: Float, radius: Float = 0f) = Path().apply { addRoundRect(RectF(x0, y0, x1, y1), radius, radius, Path.Direction.CW) }

    private fun circle(x: Float, y: Float, radius: Float) = ellipse(x, y, radius, radius)

    private fun ellipse(x: Float, y: Float, radiusX: Float, radiusY: Float) = Path().apply { addOval(RectF(x - radiusX, y - radiusY, x + radiusX, y + radiusY), Path.Direction.CW) }

    private fun line(x0: Float, y0: Float, x1: Float, y1: Float, width: Float) = stroked(Path().apply {
        moveTo(x0, y0)
        lineTo(x1, y1)
    }, width)

    private fun stroked(path: Path, width: Float) = Path().also {
        Paint().apply {
            style = Paint.Style.STROKE
            strokeWidth = width
            strokeCap = Paint.Cap.ROUND
        }.getFillPath(path, it)
    }

    /** Turns clockwise by `degrees` around a point. */
    private fun turned(path: Path, degrees: Float, x: Float = 50f, y: Float = 50f) = Path(path).apply { transform(Matrix().apply { setRotate(degrees, x, y) }) }
}
