package com.garynunez.mobilelogicpro

import androidx.compose.animation.core.Animatable
import androidx.compose.animation.core.LinearEasing
import androidx.compose.animation.core.tween
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.runtime.snapshotFlow
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.draw.drawBehind
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.graphics.graphicsLayer
import androidx.compose.ui.semantics.clearAndSetSemantics
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.onClick
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.math.cos
import kotlin.math.sin

/** The tiles on the screen, as indices in `Drums.notes`, in the places of the pads of the drum: crash 49, crash 57 and ride 51 at the top, the toms 48, 45 and 43 in the middle, snare 38, hi-hat 46 (pedal up) and kick 36 at the bottom. Under them: the kick pedal, the hi-hat pad with the pedal down (42) and the hi-hat pedal (44). */
private val layout = listOf(6, 8, 7, 5, 4, 3, 1, 10, 0, 0, 2, 9)

/** Position in `layout` of the kick pedal, which plays the kick pad. */
private const val KICK_PEDAL = 9

/** The drum kit of a MIDI drum pad: the kits, the pads and the pedals, the editor of the selected pad and the levels of the kit. */
@Composable
fun DrumsCard(audio: Audio) {
    val settings = audio.settings
    val kit = settings.kit
    var selected by remember { mutableIntStateOf(1) }
    /** The category that the editor shows. null shows the category of the sound of the pad. */
    var category by remember { mutableStateOf<DrumSound.Category?>(null) }
    var guide by remember { mutableStateOf(false) }
    var asking by remember { mutableStateOf(false) }
    fun select(pad: Int) {
        if (pad == selected) return
        selected = pad
        category = null
    }
    // A hit of the drum opens its pad in the editor.
    LaunchedEffect(audio.starts) {
        var last: List<Int>? = null
        snapshotFlow { Drums.notes.indices.map(audio.live::hits) }.collect { counts ->
            last?.let { old -> counts.indices.lastOrNull { counts[it] > old[it] }?.let(::select) }
            last = counts
        }
    }
    Card(16.dp) {
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
            Column(Modifier.weight(1f)) {
                SectionLabel(tr("Input ${audio.drumInput}: MIDI drum pad", "Entrada ${audio.drumInput}: batería MIDI"))
                Heading(tr("Drums", "Batería"))
            }
            val devices = audio.drumPad.devices
            Row(Modifier.height(30.dp).background(Theme.fill, CircleShape).padding(horizontal = 12.dp), Arrangement.spacedBy(6.dp), Alignment.CenterVertically) {
                Box(Modifier.size(8.dp).background(if (devices.isEmpty()) Theme.secondary else Theme.green, CircleShape))
                Text(devices.joinToString().ifEmpty { tr("No drum pad", "Sin batería") }, color = if (devices.isEmpty()) Theme.secondary else Color.White, fontSize = 13.sp, fontWeight = FontWeight.SemiBold, maxLines = 1)
            }
            val label = tr("Drum guide", "Guía de batería")
            Box(Modifier.size(36.dp).clip(CircleShape).background(Theme.fill).clickable(onClickLabel = label) { guide = true }, Alignment.Center) { Text("?", fontSize = 15.sp, fontWeight = FontWeight.Bold) }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            settings.drumKits.forEachIndexed { i, item ->
                val on = i == settings.drumKit
                FilledButton(item.name, Modifier.weight(1f), if (on) Color.White else null, if (on) Color.Black else Color.White, radius = 12.dp, size = 13, selected = on) {
                    audio.settings = audio.settings.copy(drumKit = i)
                    category = null
                }
            }
        }
        Caption(Drums.about(kit))
        Grid(3, layout.size) { position, modifier ->
            val pad = layout[position]
            PadTile(audio, pad, position == KICK_PEDAL, pad == selected, modifier) {
                select(pad)
                audio.play(pad)
            }
        }
        Caption(if (audio.running) {
            tr("Tap a pad to hear it. Hit a pad of the drum to edit it. The bottom row has the kick pedal, the hi-hat pad with the pedal down and the hi-hat pedal. The kick pedal plays the kick pad.",
                "Toca un pad en la pantalla para oírlo. Golpea un pad de la batería para editarlo. La fila de abajo tiene el pedal del bombo, el pad del hi-hat con el pedal abajo y el pedal del hi-hat. El pedal del bombo toca el pad del bombo.")
        } else tr("Start audio to hear the pads.", "Inicia el audio para oír los pads."))
        PadEditor(audio, selected, category) { category = it }
        Spacer(Modifier.fillMaxWidth().height(1.dp).background(Theme.line))
        SliderRow(tr("Drum level", "Nivel de batería"), decibels(settings.drumLevel), settings.drumLevel, 0f..2f) { audio.settings = audio.settings.copy(drumLevel = it) }
        SliderRow(tr("Drum reverb", "Reverb de batería"), percent(settings.drumReverb), settings.drumReverb) { audio.settings = audio.settings.copy(drumReverb = it) }
        SliderRow(tr("Sensitivity", "Sensibilidad"), format("× %.1f", settings.drumSensitivity), settings.drumSensitivity, 0.5f..2f) { audio.settings = audio.settings.copy(drumSensitivity = it) }
        Caption(tr("Above × 1.0 a softer hit plays the loud recordings.", "Arriba de × 1.0, un golpe más suave toca las grabaciones fuertes."))
        FilledButton(tr("Reset ${kit.name}", "Restablecer ${kit.name}"), Modifier.fillMaxWidth(), Color.Transparent, Theme.secondary, size = 13) { asking = true }
    }
    if (guide) DrumGuide { guide = false }
    if (asking) AlertDialog(
        { asking = false },
        title = { Text(tr("Reset ${kit.name}?", "¿Restablecer ${kit.name}?")) },
        text = { Text(tr("Resets the sounds, levels and tuning.", "Restablece los sonidos, niveles y afinación.")) },
        confirmButton = {
            TextButton({
                asking = false
                audio.settings = settings.kit { Drums.kits[settings.drumKit] }
            }) { Text(tr("Reset", "Restablecer"), color = Theme.red) }
        },
        dismissButton = { TextButton({ asking = false }) { Text(tr("Cancel", "Cancelar")) } },
    )
}

/** One pad: the colour of its category, the sound, the note, and its changes of level and tuning. It lights up at each hit, brighter for a harder hit. `pedal` is true for the kick pedal, which has the note of the kick pad. */
@Composable
private fun PadTile(audio: Audio, index: Int, pedal: Boolean, selected: Boolean, modifier: Modifier, play: () -> Unit) {
    val note = Drums.notes[index]
    val pad = audio.settings.kit.pads[index]
    val sound = Drums.sound(pad.sound)
    val color = sound?.category?.color ?: Theme.secondary
    val hits by remember { derivedStateOf { audio.live.hits(index) } }
    val glow = remember { Animatable(0f) }
    LaunchedEffect(hits) {
        if (hits == 0) return@LaunchedEffect
        glow.snapTo(maxOf(audio.live.velocity(index), 0.35f))
        glow.animateTo(0f, tween(450, easing = LinearEasing))
    }
    val shape = RoundedCornerShape(14.dp)
    val name = sound?.name ?: tr("Empty", "Vacío")
    val label = "${if (pedal) tr("Kick pedal", "Pedal del bombo") else padName(note)}, $name"
    Column(
        modifier.graphicsLayer {
            scaleX = 1 - 0.05f * glow.value
            scaleY = scaleX
        }.clip(shape).drawBehind { drawRect(color.copy(0.14f + 0.55f * glow.value)) }
            .border(if (selected) 2.5.dp else 1.dp, if (selected) color else color.copy(0.22f), shape)
            .clickable(onClick = play)
            .clearAndSetSemantics {
                contentDescription = label
                this.selected = selected
                onClick {
                    play()
                    true
                }
            }
            .height(92.dp).padding(10.dp),
    ) {
        Row(verticalAlignment = Alignment.CenterVertically) {
            sound?.let { CategoryIcon(it.category, color, Modifier.size(14.dp)) }
            Spacer(Modifier.weight(1f))
            Text(if (pedal || note == 44) "Pedal" else if (note == 46) tr("Open 46", "Abierto 46") else if (note == 42) tr("Closed 42", "Cerrado 42") else "$note", color = Theme.secondary, fontSize = 11.sp, maxLines = 1, style = digits)
        }
        Spacer(Modifier.weight(1f))
        Text(name, fontSize = 14.sp, lineHeight = 16.sp, fontWeight = FontWeight.SemiBold, maxLines = 2, overflow = TextOverflow.Ellipsis)
        // The level and the tuning when they are not the defaults.
        val changes = listOfNotNull(if (pad.level != 1f) decibels(pad.level) else null, if (pad.tune != 0f) format("%+.1f st", pad.tune) else null)
        Text(changes.joinToString(" · "), color = Theme.secondary, fontSize = 10.sp, lineHeight = 12.sp, maxLines = 1, style = digits)
    }
}

/** "Pad 38", or the name of a hi-hat note that no pad has alone. */
private fun padName(note: Int) = when (note) {
    42 -> tr("Hi-hat pad, pedal down", "Pad del hi-hat, pedal abajo")
    44 -> tr("Hi-hat pedal", "Pedal del hi-hat")
    46 -> tr("Hi-hat pad, pedal up", "Pad del hi-hat, pedal arriba")
    else -> "Pad $note"
}

/** The sound, the level and the tuning of one pad. */
@Composable
private fun PadEditor(audio: Audio, index: Int, category: DrumSound.Category?, show: (DrumSound.Category) -> Unit) {
    val pad = audio.settings.kit.pads[index]
    val sound = Drums.sound(pad.sound)
    val shown = category ?: sound?.category ?: DrumSound.Category.KICK
    val color = sound?.category?.color ?: Theme.secondary
    fun change(change: Pad.() -> Pad) {
        audio.settings = audio.settings.pad(index, change)
    }
    Column(Modifier.background(Color.White.copy(0.04f), RoundedCornerShape(16.dp)).padding(14.dp), Arrangement.spacedBy(14.dp)) {
        Row(horizontalArrangement = Arrangement.spacedBy(12.dp), verticalAlignment = Alignment.CenterVertically) {
            Box(Modifier.size(36.dp).background(color, CircleShape), Alignment.Center) { CategoryIcon(sound?.category ?: shown, Color.Black, Modifier.size(18.dp)) }
            Column(Modifier.weight(1f)) {
                SectionLabel(padName(Drums.notes[index]))
                Heading(sound?.name ?: tr("Empty", "Vacío"))
            }
            FilledButton(tr("Play", "Tocar"), Modifier.width(72.dp), Color.White, Color.Black, 36.dp, 18.dp, 13, audio.running) { audio.play(index) }
        }
        // What the sound follows, for the sounds that the app makes from the key or the tempo of the song.
        val key = audio.settings.noteNames[audio.settings.key]
        val tempo = audio.settings.tempo.toInt()
        if (sound?.followsKey == true) Caption(tr("Tuned to the key of the song: $key", "Afinado en la tonalidad de la canción: $key"))
        if (sound?.followsTempo == true) Caption(tr("One bar long at the tempo of the song: $tempo BPM", "Dura un compás al tempo de la canción: $tempo BPM"))
        // All categories in view at once, so no sound hides behind a scroll.
        val categories = DrumSound.Category.entries
        Grid(4, categories.size, 6.dp) { i, modifier ->
            val item = categories[i]
            val on = item == shown
            Column(
                modifier.clip(RoundedCornerShape(10.dp)).background(if (on) item.color else Theme.fill).clickable { show(item) }.height(50.dp),
                Arrangement.spacedBy(3.dp, Alignment.CenterVertically), Alignment.CenterHorizontally,
            ) {
                CategoryIcon(item, if (on) Color.Black else item.color, Modifier.size(15.dp))
                Text(item.title, color = if (on) Color.Black else item.color, fontSize = 11.sp, fontWeight = FontWeight.SemiBold, maxLines = 1)
            }
        }
        val sounds = Drums.sounds.filter { it.category == shown }
        Grid(3, sounds.size) { i, modifier ->
            val on = sounds[i].id == pad.sound
            FilledButton(sounds[i].name, modifier, if (on) shown.color else null, if (on) Color.Black else Color.White, size = 13, selected = on) {
                change { copy(sound = sounds[i].id) }
                audio.audition(index)
            }
        }
        SliderRow(tr("Level", "Nivel"), decibels(pad.level), pad.level, 0f..2f, color) { change { copy(level = it) } }
        SliderRow(tr("Tune", "Afinación"), format(tr("%+.1f semitones", "%+.1f semitonos"), pad.tune), pad.tune, -6f..6f, color, 0.5f, { audio.audition(index) }) { change { copy(tune = it) } }
    }
}

/** A small drawing for a category of drum sounds. */
@Composable
private fun CategoryIcon(category: DrumSound.Category, color: Color, modifier: Modifier) {
    Canvas(modifier) {
        val r = size.minDimension / 2
        val stroke = Stroke(r * 0.24f, cap = StrokeCap.Round)
        fun line(x0: Float, y0: Float, x1: Float, y1: Float, width: Float = 0.26f) = drawLine(color, Offset(center.x + x0 * r, center.y + y0 * r), Offset(center.x + x1 * r, center.y + y1 * r), width * r, StrokeCap.Round)
        fun ring(radius: Float) = drawCircle(color, radius * r, style = stroke)
        when (category) {
            DrumSound.Category.KICK -> {
                ring(0.88f)
                drawCircle(color, 0.5f * r)
            }
            DrumSound.Category.SNARE -> {
                ring(0.88f)
                line(-0.5f, 0f, 0.5f, 0f)
                line(0f, -0.5f, 0f, 0.5f)
            }
            DrumSound.Category.HAT -> for (y in listOf(-0.6f, 0f, 0.6f)) line(-0.85f, y, 0.85f, y)
            DrumSound.Category.TOM -> {
                ring(0.88f)
                ring(0.4f)
            }
            DrumSound.Category.CYMBAL -> {
                drawCircle(color, 0.42f * r)
                repeat(8) {
                    val x = cos(it * Math.PI / 4).toFloat()
                    val y = sin(it * Math.PI / 4).toFloat()
                    line(0.68f * x, 0.68f * y, 0.9f * x, 0.9f * y)
                }
            }
            DrumSound.Category.PERCUSSION -> repeat(3) { line(-0.6f + it * 0.6f, 0.8f, -0.8f + it * 0.8f, -0.8f + 0.25f * (it % 2)) }
            DrumSound.Category.LATIN -> {
                drawCircle(color, 0.34f * r, Offset(center.x - 0.3f * r, center.y + 0.6f * r))
                line(0f, 0.6f, 0f, -0.8f, 0.2f)
                line(0f, -0.8f, 0.6f, -0.35f)
            }
            DrumSound.Category.ELECTRONIC -> listOf(0.3f, 0.65f, 0.95f, 0.5f, 0.25f).forEachIndexed { i, h -> line(-0.84f + i * 0.42f, -h * 0.85f, -0.84f + i * 0.42f, h * 0.85f, 0.2f) }
        }
    }
}
