package com.garynunez.mobilelogicpro

import androidx.compose.foundation.Canvas
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.size
import androidx.compose.material3.Switch
import androidx.compose.material3.SwitchDefaults
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextAlign
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlin.math.abs

/** The loop: its state, its position, one button for each of the four pedal buttons, its level and the inputs that it records. */
@Composable
fun LoopCard(audio: Audio) {
    val settings = audio.settings
    Card {
        LoopState(audio)
        SliderRow(tr("Loop level", "Nivel del loop"), decibels(settings.loopLevel), settings.loopLevel) { audio.settings = audio.settings.copy(loopLevel = it) }
        Row(verticalAlignment = Alignment.CenterVertically) {
            Text(tr("Snap to notes", "Ajustar a las notas"), Modifier.weight(1f), fontSize = 15.sp)
            Switch(settings.loopSnap, { audio.settings = audio.settings.copy(loopSnap = it) }, colors = SwitchDefaults.colors(checkedTrackColor = Theme.green, checkedThumbColor = Color.White))
        }
        SectionLabel(tr("Inputs in the loop", "Entradas en el loop"))
        // Two switches in a row: the inputs of the interface, then the drums.
        val strips = (0 until audio.strips).filter { settings.strips[it].enabled }
        Grid(2, strips.size + 1) { i, modifier ->
            if (i < strips.size) {
                val strip = settings.strips[strips[i]]
                Chip(trName(strip.kind.name), strip.looped, Theme.tints[strips[i]], modifier) { audio.settings = settings.strip(strips[i]) { copy(looped = !looped) } }
            } else {
                Chip(tr("Drums", "Batería"), settings.drumsLooped, Theme.pink, modifier) { audio.settings = settings.copy(drumsLooped = !settings.drumsLooped) }
            }
        }
    }
}

/** The part that changes while the loop runs. */
@Composable
private fun LoopState(audio: Audio) {
    val live = audio.live
    val state = live.loopState
    val recording = state == LoopState.RECORDING || state == LoopState.OVERDUBBING || state == LoopState.ARMED
    val color = if (recording) Theme.red else if (state == LoopState.PLAYING) Theme.green else Theme.secondary
    fun seconds(frames: Int) = frames / 48000.0
    Column(verticalArrangement = Arrangement.spacedBy(14.dp)) {
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
            Heading("Loop")
            // The light of the pedal.
            val connected = audio.pedal.connected
            val label = if (connected) tr("Pedal connected", "Pedal conectado") else tr("Pedal not connected", "Pedal no conectado")
            Canvas(Modifier.size(10.dp).semantics { contentDescription = label }) { drawCircle(if (connected) Theme.green else Theme.secondary.copy(0.4f)) }
            Text(
                when (state) {
                    LoopState.EMPTY -> tr("Empty", "Vacío")
                    LoopState.RECORDING -> format(tr("Recording %.1f s", "Grabando %.1f s"), seconds(live.loopPosition))
                    LoopState.PLAYING -> format(tr("Playing %.1f / %.1f s, layers: %d", "Reproduciendo %.1f / %.1f s, capas: %d"), seconds(live.loopPosition), seconds(live.loopLength), live.activeLayers)
                    LoopState.OVERDUBBING -> format(tr("Overdub %.1f s, layers: %d", "Sobregrabando %.1f s, capas: %d"), seconds(live.taken), live.activeLayers)
                    LoopState.STOPPED -> format(tr("Stopped %.1f s, layers: %d", "Detenido %.1f s, capas: %d"), seconds(live.loopLength), live.activeLayers)
                    LoopState.ARMED -> tr("Waiting for the first note", "Esperando la primera nota")
                },
                Modifier.weight(1f), color = color, fontSize = 15.sp, fontWeight = FontWeight.SemiBold, textAlign = TextAlign.End, style = digits,
            )
        }
        // During the first recording the bar shows the used part of the loop memory. After that it shows the position in the loop.
        Canvas(Modifier.fillMaxWidth().height(6.dp)) {
            val total = if (state == LoopState.RECORDING) live.loopCapacity else live.loopLength
            val corner = CornerRadius(size.height / 2)
            drawRoundRect(Color.White.copy(0.1f), cornerRadius = corner)
            if (total > 0) drawRoundRect(color, size = Size(size.width * live.loopPosition / total, size.height), cornerRadius = corner)
        }
        (layerNote(live) ?: snapNote(live))?.let { Caption(it) }
        Row(horizontalArrangement = Arrangement.spacedBy(8.dp)) {
            val dark = Theme.red.copy(0.35f)
            val loopTitle = when (state) {
                LoopState.EMPTY -> tr("Record", "Grabar")
                LoopState.ARMED -> tr("Record now", "Grabar ya")
                LoopState.PLAYING -> tr("Overdub", "Sobregrabar")
                else -> tr("Play", "Reproducir")
            }
            // Button 1 is red while it records, and dark red while its next press starts a recording.
            LoopKey(audio, LoopButton.LOOP, loopTitle, if (recording) Theme.red else if (state == LoopState.EMPTY || state == LoopState.PLAYING) dark else null, state != LoopState.PLAYING || live.canOverdub, Modifier.weight(1f))
            LoopKey(audio, LoopButton.STOP, if (state == LoopState.STOPPED) tr("Play", "Reproducir") else if (state == LoopState.ARMED) tr("Cancel", "Cancelar") else tr("Stop", "Detener"), null, state != LoopState.EMPTY, Modifier.weight(1f))
            LoopKey(audio, LoopButton.UNDO, if (live.activeLayers < live.layers) tr("Redo", "Rehacer") else tr("Undo", "Deshacer"), null, recording || live.layers > 1, Modifier.weight(1f))
            LoopKey(audio, LoopButton.CLEAR, tr("Clear", "Borrar"), null, state != LoopState.EMPTY, Modifier.weight(1f))
        }
    }
}

/** The number above the name is the number of the pedal button that does the same. */
@Composable
private fun LoopKey(audio: Audio, button: LoopButton, title: String, color: Color?, enabled: Boolean, modifier: Modifier) =
    FilledButton("${button.ordinal + 1}\n$title", modifier, color, height = 56.dp, radius = 12.dp, size = 13, enabled = enabled && audio.running) { audio.press(button) }

/** The length that the last layer got. null when it is the length of the loop. */
private fun layerNote(live: Live): String? {
    val size = live.lastSize
    val length = live.loopLength
    if (live.activeLayers <= 1 || size <= 0 || size == length) return null
    val part = when (length) {
        4 * size -> tr("a quarter of the loop", "un cuarto del loop")
        2 * size -> tr("half of the loop", "la mitad del loop")
        else -> tr("${size / length} times the loop", "${size / length} veces el loop")
    }
    return tr("Layer ${live.activeLayers}: $part.", "Capa ${live.activeLayers}: $part.")
}

/** One line about the start and the end of the loop, in seconds from the presses. null when the loop starts and ends at the presses. */
private fun snapNote(live: Live): String? {
    val state = live.loopState
    if (state == LoopState.EMPTY || state == LoopState.ARMED) return null
    val start = live.startMove / 48.0
    val end = live.endMove / 48.0
    val parts = buildList {
        if (start > 5) add(tr("Start at the first note", "Empieza en la primera nota"))
        else if (start < -5) add(format(tr("Start %.0f ms before the press", "Empieza %.0f ms antes de pisar"), -start))
        if (state != LoopState.RECORDING && abs(end) > 5) {
            add(format(if (end < 0) tr("End %.0f ms before the press", "Termina %.0f ms antes de pisar") else tr("End %.0f ms after the press", "Termina %.0f ms después de pisar"), abs(end)))
        }
    }
    return if (parts.isEmpty()) null else parts.joinToString(". ") + "."
}
