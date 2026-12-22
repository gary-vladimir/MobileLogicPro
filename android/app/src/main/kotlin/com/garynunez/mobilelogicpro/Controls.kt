package com.garynunez.mobilelogicpro

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ColumnScope
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.LocalTextStyle
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.hapticfeedback.HapticFeedbackType
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.platform.LocalHapticFeedback
import androidx.compose.ui.semantics.ProgressBarRangeInfo
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.progressBarRangeInfo
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.semantics.setProgress
import androidx.compose.ui.text.TextStyle
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import java.util.Locale
import kotlin.math.log10
import kotlin.math.roundToInt

/** Colors of the screen, the same as on the iPhone: orange, teal, purple and yellow for the channel strips, green for audio that runs, red for recording and overload. */
object Theme {
    val ground = Color(0xFF0A0A0C)
    val bar = Color(0xFF111114)
    val card = Color(0xFF151518)
    val line = Color.White.copy(0.08f)
    val fill = Color.White.copy(0.10f)
    val secondary = Color(0xFFA1A1A8)
    val red = Color(0xFFFF453A)
    val orange = Color(0xFFFF9F0A)
    val yellow = Color(0xFFFFD60A)
    val green = Color(0xFF30D158)
    val teal = Color(0xFF40C8E0)
    val cyan = Color(0xFF64D2FF)
    val indigo = Color(0xFF5E5CE6)
    val purple = Color(0xFFBF5AF2)
    val pink = Color(0xFFFF375F)
    /** One color for each channel strip, in their order on the screen. */
    val tints = listOf(orange, teal, purple, yellow)
}

/** The decimal sign is a point in every language, as on the interface. */
fun format(pattern: String, vararg values: Any): String = String.format(Locale.US, pattern, *values)

fun decibels(gain: Float) = if (gain > 0.001f) format("%+.1f dB", 20 * log10(gain)) else tr("Off", "Apagado")

fun percent(value: Float) = "${(value * 100).roundToInt()} %"

@Composable
fun Card(spacing: Dp = 14.dp, content: @Composable ColumnScope.() -> Unit) {
    val shape = RoundedCornerShape(20.dp)
    Column(Modifier.fillMaxWidth().background(Theme.card, shape).border(1.dp, Theme.line, shape).padding(16.dp), Arrangement.spacedBy(spacing), content = content)
}

@Composable
fun Heading(text: String, modifier: Modifier = Modifier) = Text(text, modifier, fontSize = 17.sp, fontWeight = FontWeight.SemiBold)

/** Small heading in capitals for a group of controls. */
@Composable
fun SectionLabel(text: String) = Text(text.uppercase(), color = Theme.secondary, fontSize = 11.sp, fontWeight = FontWeight.SemiBold, letterSpacing = 0.8.sp)

@Composable
fun Caption(text: String, color: Color = Theme.secondary) = Text(text, color = color, fontSize = 12.sp, lineHeight = 16.sp)

/** Numbers that keep their width while they change. */
val digits @Composable get() = LocalTextStyle.current.merge(TextStyle(fontFeatureSettings = "tnum"))

/** A row of cells with the same width. */
@Composable
fun Grid(columns: Int, count: Int, spacing: Dp = 8.dp, cell: @Composable (Int, Modifier) -> Unit) {
    Column(verticalArrangement = Arrangement.spacedBy(spacing)) {
        for (start in 0 until count step columns) Row(Modifier.fillMaxWidth(), Arrangement.spacedBy(spacing)) {
            for (i in start until start + columns) if (i < count) cell(i, Modifier.weight(1f)) else Spacer(Modifier.weight(1f))
        }
    }
}

@Composable
fun SliderRow(title: String, label: String, value: Float, range: ClosedFloatingPointRange<Float> = 0f..1f, tint: Color = Color.White, step: Float = 0f, done: () -> Unit = {}, change: (Float) -> Unit) {
    Column {
        Row {
            Text(title, Modifier.weight(1f), fontSize = 15.sp)
            Text(label, color = Theme.secondary, fontSize = 15.sp, style = digits)
        }
        Slider(title, value, range, tint, step, done, change)
    }
}

/** A drag moves the value from where it is. A tap does nothing, so a finger that scrolls the screen does not change the sound. */
@Composable
fun Slider(title: String, value: Float, range: ClosedFloatingPointRange<Float>, tint: Color, step: Float = 0f, done: () -> Unit = {}, change: (Float) -> Unit) {
    val current by rememberUpdatedState(value)
    val onChange by rememberUpdatedState(change)
    val onDone by rememberUpdatedState(done)
    val width = range.endInclusive - range.start
    fun set(new: Float) {
        val stepped = if (step > 0) (new / step).roundToInt() * step else new
        onChange(stepped.coerceIn(range))
    }
    Canvas(
        Modifier.fillMaxWidth().height(40.dp)
            .semantics {
                contentDescription = title
                progressBarRangeInfo = ProgressBarRangeInfo(value, range)
                setProgress {
                    set(it)
                    onDone()
                    true
                }
            }
            .pointerInput(range) {
                var raw = 0f
                detectHorizontalDragGestures(onDragStart = { raw = current }, onDragEnd = { onDone() }, onDragCancel = { onDone() }) { event, distance ->
                    event.consume()
                    raw = (raw + distance / (size.width - 24.dp.toPx()) * width).coerceIn(range)
                    set(raw)
                }
            },
    ) {
        val radius = 12.dp.toPx()
        val bar = 4.dp.toPx()
        val y = size.height / 2
        val x = radius + (value - range.start) / width * (size.width - 2 * radius)
        val corner = CornerRadius(bar / 2)
        drawRoundRect(Color.White.copy(0.18f), Offset(0f, y - bar / 2), Size(size.width, bar), corner)
        drawRoundRect(tint, Offset(0f, y - bar / 2), Size(x, bar), corner)
        drawCircle(Color.White, radius, Offset(x, y))
    }
}

/** A button with a filled background. `color` null gives the normal grey. */
@Composable
fun FilledButton(title: String, modifier: Modifier = Modifier, color: Color? = null, text: Color = Color.White, height: Dp = 40.dp, radius: Dp = 10.dp, size: Int = 15, enabled: Boolean = true, selected: Boolean? = null, onClick: () -> Unit) {
    val haptic = LocalHapticFeedback.current
    Box(
        modifier.alpha(if (enabled) 1f else 0.4f).heightIn(height).clip(RoundedCornerShape(radius)).background(color ?: Theme.fill)
            .clickable(enabled) {
                haptic.performHapticFeedback(HapticFeedbackType.TextHandleMove)
                onClick()
            }
            .semantics { if (selected != null) this.selected = selected }
            .padding(horizontal = 6.dp),
        Alignment.Center,
    ) { Text(title, color = text, fontSize = size.sp, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.Center, maxLines = 2, lineHeight = (size + 2).sp, overflow = TextOverflow.Ellipsis) }
}

@Composable
fun Capsule(title: String, color: Color? = null, onClick: () -> Unit) =
    FilledButton(title, Modifier, color, if (color == null) Color.White else Color.Black, 44.dp, 22.dp, 13, onClick = onClick)

/** Switch with the name of an effect. It has the color of the channel strip while the effect is on. */
@Composable
fun Chip(title: String, on: Boolean, tint: Color, modifier: Modifier = Modifier, onClick: () -> Unit) =
    FilledButton(title, modifier, if (on) tint else null, if (on) Color.Black else Color.White, 44.dp, 12.dp, selected = on, onClick = onClick)

/** One of a few choices. */
@Composable
fun Segments(titles: List<String>, selected: Int, onSelect: (Int) -> Unit) {
    Row(Modifier.fillMaxWidth().background(Theme.fill, RoundedCornerShape(10.dp)).padding(3.dp)) {
        titles.forEachIndexed { i, title ->
            FilledButton(title, Modifier.weight(1f), if (i == selected) Color.White.copy(0.28f) else Color.Transparent, height = 36.dp, radius = 8.dp, size = 13, selected = i == selected) { onSelect(i) }
        }
    }
}

/** A text that opens a menu. */
@Composable
fun MenuText(title: String, color: Color, size: Int = 15, options: List<Pair<String, () -> Unit>>, selected: Int = -1) {
    var open by remember { mutableStateOf(false) }
    Box {
        Text("$title ▾", Modifier.clickable { open = true }.padding(vertical = 6.dp), color = color, fontSize = size.sp, fontWeight = FontWeight.SemiBold)
        DropdownMenu(open, { open = false }) {
            options.forEachIndexed { i, (name, action) ->
                DropdownMenuItem({ Text(if (i == selected) "$name ✓" else name) }, {
                    open = false
                    action()
                })
            }
        }
    }
}

/** A small label that turns red while `on` is true. */
@Composable
fun StatusLight(title: String, on: Boolean) {
    val shape = RoundedCornerShape(6.dp)
    Text(
        title,
        Modifier.background(if (on) Theme.red else Color.Transparent, shape).border(1.dp, if (on) Theme.red else Color.White.copy(0.25f), shape).padding(horizontal = 7.dp, vertical = 4.dp),
        color = if (on) Color.White else Theme.secondary, fontSize = 11.sp, fontWeight = FontWeight.Bold,
    )
}
