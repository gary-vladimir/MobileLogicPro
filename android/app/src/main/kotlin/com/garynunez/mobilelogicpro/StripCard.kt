package com.garynunez.mobilelogicpro

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay
import kotlin.math.abs
import kotlin.math.log10
import kotlin.math.roundToInt

/** One channel strip: the input number, a menu for the instrument, an off button, a mute button, a level meter, and the presets and effects of the instrument. An input that is off shows only the first row. */
@Composable
fun StripCard(audio: Audio, index: Int) {
    val strip = audio.settings.strips[index]
    val kind = strip.kind
    val tint = Theme.tints[index]
    fun change(change: Strip.() -> Strip) {
        audio.settings = audio.settings.strip(index, change)
    }
    Card {
        val input = audio.settings.input(index)
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
            Box(Modifier.size(36.dp).background(tint, CircleShape), Alignment.Center) { Text("$input", color = Color.Black, fontSize = 18.sp, fontWeight = FontWeight.Bold) }
            Column(Modifier.weight(1f)) {
                SectionLabel(tr("Input $input", "Entrada $input"))
                MenuText(trName(kind.name), tint, 16, Instrument.all.mapIndexed { i, instrument -> trName(instrument.name) to { change { select(i) } } }, strip.instrument)
            }
            Capsule(if (strip.enabled) tr("Off", "Apagar") else tr("Turn on", "Encender"), if (strip.enabled) null else tint) { change { copy(enabled = !enabled) } }
            if (strip.enabled) Capsule(if (strip.muted) tr("Muted", "Mudo") else tr("Mute", "Mudo"), if (strip.muted) Theme.red else null) { change { copy(muted = !muted) } }
        }
        if (!strip.enabled) return@Card
        // What is on stays in view at the top of the channel strip: a hold of a pedal button can switch a control that is far down the screen.
        if (strip.active.isNotEmpty()) Text(strip.active.joinToString(), color = tint, fontSize = 13.sp, fontWeight = FontWeight.SemiBold)
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
            Meter(Modifier.weight(1f)) { audio.live.level(index) }
            ClipLight(audio, index)
        }
        if (kind.presets.size > 1) Segments(kind.presets.map { trName(it.name) }, strip.preset) { change { selectPreset(it) } }
        SliderRow(tr("Level", "Nivel"), decibels(strip.gain), strip.gain, 0f..2f, tint) { change { copy(gain = it) } }
        SliderRow("Reverb", percent(strip.reverb), strip.reverb, tint = tint) { change { copy(reverb = it) } }
        if (kind.hasBody) {
            SectionLabel(tr("Microphone sound", "Sonido del micrófono"))
            val name = strip.name(Control.BODY)
            Chip(name, strip.body.on, tint, Modifier.fillMaxWidth()) { change { toggle(Control.BODY) } }
            if (strip.body.on) SliderRow(name, percent(strip.body.amount), strip.body.amount, tint = tint) { change { copy(body = body.copy(amount = it)) } }
        }
        if (kind.hasEnhance) {
            SectionLabel(tr("Microphone", "Micrófono"))
            Chip(tr("Mic enhance", "Mejorar micrófono"), strip.enhance, tint, Modifier.fillMaxWidth()) { change { copy(enhance = !enhance) } }
            Caption(tr("For the karaoke microphone: less hiss and the tone of the Samson C01.", "Para el micrófono de karaoke: menos ruido y el tono del Samson C01."))
        }
        if (kind.hasPitch) PitchControls(audio, index, strip, tint, ::change)
        if (kind.hasEffects) EffectControls(audio, strip, tint, ::change)
    }
}

/** Peak meter with 32 segments from -60 dB to 0 dB. The segments are green, yellow above -12 dB and red above -3 dB. */
@Composable
private fun Meter(modifier: Modifier, level: () -> Float) {
    val count = 32
    Canvas(modifier.height(10.dp)) {
        val lit = ((20 * log10(maxOf(level(), 0.001f)) + 60) / 60).coerceIn(0f, 1f).times(count).roundToInt()
        val gap = 2.dp.toPx()
        val width = (size.width - gap * (count - 1)) / count
        repeat(count) {
            val top = -60 + 60f * (it + 1) / count
            val color = if (top > -3) Theme.red else if (top > -12) Theme.yellow else Theme.green
            drawRoundRect(if (it < lit) color else Color.White.copy(0.1f), Offset(it * (width + gap), 0f), Size(width, size.height), CornerRadius(1.5.dp.toPx()))
        }
    }
}

/** CLIP turns red for 2 seconds when the input of the interface reaches full level. The meter does not show this: it shows the level after the channel strip. */
@Composable
private fun ClipLight(audio: Audio, index: Int) {
    val clips by remember { derivedStateOf { audio.live.clips(index) } }
    var on by remember { mutableStateOf(false) }
    LaunchedEffect(clips) {
        on = clips > 0
        delay(2000)
        on = false
    }
    StatusLight("CLIP", on)
}

/** Pitch correction and harmony of one voice: one switch for each, and the controls of each one that is on. */
@Composable
private fun PitchControls(audio: Audio, index: Int, strip: Strip, tint: Color, change: (Strip.() -> Strip) -> Unit) {
    SectionLabel(tr("Pitch", "Afinación"))
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        for (control in listOf(Control.CORRECTION, Control.HARMONY)) Chip(strip.name(control), strip.isOn(control), tint, Modifier.weight(1f)) { change { toggle(control) } }
    }
    if (strip.pitchCorrection) {
        SliderRow(tr("Strength", "Intensidad"), percent(strip.correctionStrength), strip.correctionStrength, tint = tint) { change { copy(correctionStrength = it) } }
        SliderRow(tr("Retune speed", "Velocidad de corrección"), "${(strip.retuneTime * 1000).roundToInt()} ms", strip.retuneTime, 0f..0.2f, tint) { change { copy(retuneTime = it) } }
    }
    if (strip.harmonySteps != 0) {
        val steps = listOf(2, -2, 4)
        Segments(listOf(tr("3rd up", "3ª arriba"), tr("3rd down", "3ª abajo"), tr("5th up", "5ª arriba")), steps.indexOf(strip.harmonySteps)) { change { copy(harmonySteps = steps[it], harmonyInterval = steps[it]) } }
        SliderRow(tr("Harmony level", "Nivel de la armonía"), percent(strip.harmonyLevel), strip.harmonyLevel, tint = tint) { change { copy(harmonyLevel = it) } }
    }
    if (strip.pitchCorrection || strip.harmonySteps != 0) PitchReadout(audio, index)
}

/** Shows the target note and how far the sung note is from it, from -100 to +100 cents. */
@Composable
private fun PitchReadout(audio: Audio, index: Int) {
    val note = audio.live.note(index)
    val target = audio.live.target(index)
    val cents = if (note > 0) (note - target) * 100 else 0f
    Row(verticalAlignment = Alignment.CenterVertically) {
        Text(if (note > 0) "${audio.settings.noteNames[target.mod(12)]}${target / 12 - 1}" else "--", Modifier.width(56.dp), fontSize = 20.sp, fontWeight = FontWeight.Bold)
        Canvas(Modifier.weight(1f).height(20.dp)) {
            val y = size.height / 2
            val radius = 7.dp.toPx()
            drawRoundRect(Color.White.copy(0.14f), Offset(0f, y - 2.dp.toPx()), Size(size.width, 4.dp.toPx()), CornerRadius(2.dp.toPx()))
            drawRect(Color.White.copy(0.45f), Offset(size.width / 2 - 1.dp.toPx(), y - 8.dp.toPx()), Size(2.dp.toPx(), 16.dp.toPx()))
            if (note > 0) drawCircle(if (abs(cents) < 10) Theme.green else Theme.orange, radius, Offset(size.width / 2 + cents.coerceIn(-100f, 100f) / 100 * (size.width / 2 - radius), y))
        }
        Text(if (note > 0) format("%+.0f", cents) else "", Modifier.width(48.dp), color = Theme.secondary, fontSize = 15.sp, textAlign = TextAlign.End, style = digits)
    }
}

/** The effects of the instrument: one switch for each effect, and one amount slider for each effect that is on. */
@Composable
private fun EffectControls(audio: Audio, strip: Strip, tint: Color, change: (Strip.() -> Strip) -> Unit) {
    val effects = listOf(Control.DRIVE, Control.CHORUS, Control.TREMOLO, Control.DELAY).filter(strip::has)
    SectionLabel(tr("Effects", "Efectos"))
    Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
        for (control in effects) FilledButton(strip.name(control), Modifier.weight(1f), if (strip.isOn(control)) tint else null, if (strip.isOn(control)) Color.Black else Color.White, 44.dp, 12.dp, if (effects.size > 3) 13 else 15, selected = strip.isOn(control)) { change { toggle(control) } }
    }
    fun amount(control: Control) = when (control) {
        Control.DRIVE -> strip.drive.amount
        Control.CHORUS -> strip.chorus.amount
        Control.TREMOLO -> strip.tremolo.amount
        else -> strip.delay.amount
    }
    for (control in effects.filter(strip::isOn)) SliderRow(strip.name(control), percent(amount(control)), amount(control), tint = tint) {
        change {
            when (control) {
                Control.DRIVE -> copy(drive = drive.copy(amount = it))
                Control.CHORUS -> copy(chorus = chorus.copy(amount = it))
                Control.TREMOLO -> copy(tremolo = tremolo.copy(amount = it))
                else -> copy(delay = delay.copy(amount = it))
            }
        }
    }
    if (strip.delay.on) Row(verticalAlignment = Alignment.CenterVertically) {
        val name = strip.name(Control.DELAY)
        Text(tr("$name preset", "Preajuste de $name"), Modifier.weight(1f), fontSize = 15.sp)
        // A new preset also sets its recommended level. A preset made for one song also sets the tempo of the song.
        MenuText(trName(DelayPreset.all[strip.delayPreset].name), tint, 15, DelayPreset.all.mapIndexed { i, preset ->
            trName(preset.name) to {
                change { copy(delayPreset = i, delay = delay.copy(amount = preset.mix)) }
                if (preset.tempo != null) audio.settings = audio.settings.copy(tempo = preset.tempo)
            }
        }, strip.delayPreset)
    }
}
