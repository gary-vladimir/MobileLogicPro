package com.garynunez.mobilelogicpro

import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.offset
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.selected
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp

/** Key, scale and tempo of the song. Pitch correction and harmony of every voice use the key and the scale. The delay presets that are set in beats use the tempo. */
@Composable
fun KeyTempoCard(audio: Audio) {
    val settings = audio.settings
    Card {
        Heading(tr("Key and tempo", "Tonalidad y tempo"))
        SectionLabel(tr("Key", "Tonalidad"))
        Grid(6, 12, 6.dp) { key, modifier ->
            KeyButton(noteNames(key, settings.scale)[key], !settings.noKey && settings.key == key, modifier) { audio.settings = settings.copy(key = key, noKey = false) }
        }
        KeyButton(tr("No key", "Sin tonalidad"), settings.noKey, Modifier.fillMaxWidth()) { audio.settings = settings.copy(noKey = true) }
        if (settings.noKey) {
            Caption(tr("Pitch correction uses the nearest of all 12 notes. Harmony and tuned drums use the last key: ${settings.keyName}.",
                "La corrección usa la más cercana de las 12 notas. La armonía y la batería afinada usan la última tonalidad: ${settings.keyName}."))
        } else {
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(tr("Scale", "Escala"), Modifier.weight(1f), fontSize = 15.sp)
                MenuText(trName(Scale.name(settings.scale)), Color.White, 15, Scale.presets.map { trName(it.name) to { audio.settings = audio.settings.copy(scale = it.mask) } }, Scale.presets.indexOfFirst { it.mask == settings.scale })
            }
            SectionLabel(tr("Notes of the scale", "Notas de la escala"))
            // A scale needs one note or more, so without notes it is the chromatic scale.
            NoteKeyboard(settings) { interval -> audio.settings = settings.copy(scale = (settings.scale xor (1 shl interval)).let { if (it == 0) 0xFFF else it }) }
        }
        Row(horizontalArrangement = Arrangement.spacedBy(10.dp), verticalAlignment = Alignment.CenterVertically) {
            Text("${settings.tempo.toInt()}", fontSize = 34.sp, fontWeight = FontWeight.Bold, style = digits)
            Text("BPM", Modifier.weight(1f), color = Theme.secondary, fontSize = 13.sp)
            for ((title, step) in listOf("−" to -1, "+" to 1)) FilledButton(title, Modifier.width(48.dp), height = 44.dp, radius = 12.dp, size = 20) {
                audio.settings = audio.settings.copy(tempo = (audio.settings.tempo + step).coerceIn(40f, 240f))
            }
            FilledButton(tr("Tap", "Marcar"), Modifier.width(80.dp), Color.White, Color.Black, 44.dp, 12.dp, 16, onClick = audio::tapTempo)
        }
    }
}

@Composable
private fun KeyButton(title: String, selected: Boolean, modifier: Modifier, onClick: () -> Unit) =
    FilledButton(title, modifier, if (selected) Color.White else null, if (selected) Color.Black else Color.White, selected = selected, onClick = onClick)

/** For each note from C: its white key, or for a black key the white key on its left. */
private val whiteKeys = listOf(0, 0, 1, 1, 2, 3, 3, 4, 4, 5, 5, 6)
private val blackKeys = setOf(1, 3, 6, 8, 10)

/** One octave of piano keys from C to B. A key is green while its note is in the scale, and the key of the song has a white border. A press adds the note to the scale or removes it from the scale. */
@Composable
private fun NoteKeyboard(settings: Settings, toggle: (Int) -> Unit) {
    BoxWithConstraints(Modifier.fillMaxWidth().height(86.dp)) {
        val gap = 6.dp
        val width = (maxWidth - gap * 6) / 7
        for (note in 0 until 12) {
            val black = note in blackKeys
            val interval = (note - settings.key).mod(12)
            val on = settings.scale and (1 shl interval) != 0
            val shape = RoundedCornerShape(10.dp)
            Box(
                Modifier.offset((width + gap) * whiteKeys[note] + if (black) (width + gap) / 2 else 0.dp, if (black) 0.dp else 46.dp)
                    .size(width, 40.dp).clip(shape).background(if (on) Theme.green else Theme.fill)
                    .then(if (interval == 0) Modifier.border(3.dp, Color.White, shape) else Modifier)
                    .clickable { toggle(interval) }.semantics { selected = on },
                Alignment.Center,
            ) { Text(settings.noteNames[note], color = if (on) Color.Black else Color.White, fontSize = 15.sp, fontWeight = FontWeight.Bold) }
        }
    }
}
