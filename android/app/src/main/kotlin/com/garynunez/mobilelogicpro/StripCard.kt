package com.garynunez.mobilelogicpro

import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.padding
import androidx.compose.material3.Card
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.FilterChip
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Slider
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import kotlin.math.log10
import kotlin.math.roundToInt

/** The controls of one channel strip. An input that is off shows only the first row. */
@Composable
fun StripCard(input: Int, strip: Strip, level: () -> Float) {
    val kind = strip.kind
    Card(Modifier.fillMaxWidth()) {
        Column(Modifier.padding(16.dp), Arrangement.spacedBy(8.dp)) {
            Row(Modifier.fillMaxWidth(), Arrangement.spacedBy(8.dp), Alignment.CenterVertically) {
                Column(Modifier.weight(1f)) {
                    Text("Input $input", style = MaterialTheme.typography.labelMedium)
                    InstrumentMenu(strip)
                }
                if (strip.enabled) FilterChip(strip.muted, { strip.muted = !strip.muted }, { Text(if (strip.muted) "Muted" else "Mute") })
                FilterChip(strip.enabled, { strip.enabled = !strip.enabled }, { Text(if (strip.enabled) "On" else "Off") })
            }
            if (strip.enabled) {
                LinearProgressIndicator(progress = { level().coerceIn(0f, 1f) }, modifier = Modifier.fillMaxWidth())
                if (kind.presets.size > 1) {
                    ChipRow {
                        kind.presets.forEachIndexed { index, preset ->
                            FilterChip(strip.preset == index, { strip.selectPreset(index) }, { Text(preset.name) })
                        }
                    }
                }
                SliderRow("Level", decibels(strip.gain), strip.gain, 0f..2f) { strip.gain = it }
                SliderRow("Reverb", percent(strip.reverb), strip.reverb) { strip.reverb = it }
                val effects = buildList {
                    if (kind.hasBody) add("Body" to strip.body)
                    if (kind.hasDrive) add("Drive" to strip.drive)
                    if (kind.hasEffects) add("Chorus" to strip.chorus)
                    if (kind.hasTremolo) add("Tremolo" to strip.tremolo)
                }
                ChipRow {
                    if (kind.hasEnhance) FilterChip(strip.enhance, { strip.enhance = !strip.enhance }, { Text("Mic enhance") })
                    effects.forEach { (name, effect) -> FilterChip(effect.on, { effect.on = !effect.on }, { Text(name) }) }
                }
                effects.filter { it.second.on }.forEach { (name, effect) ->
                    SliderRow(name, percent(effect.amount), effect.amount) { effect.amount = it }
                }
            }
        }
    }
}

@Composable
private fun InstrumentMenu(strip: Strip) {
    var open by remember { mutableStateOf(false) }
    Box {
        TextButton({ open = true }, contentPadding = PaddingValues(0.dp)) { Text("${strip.kind.name} ▾", style = MaterialTheme.typography.titleMedium) }
        DropdownMenu(open, { open = false }) {
            Instrument.all.forEach { kind ->
                DropdownMenuItem({ Text(kind.name) }, {
                    strip.select(kind)
                    open = false
                })
            }
        }
    }
}

/** Chips that continue on the next line when the row is full. */
@Composable
private fun ChipRow(content: @Composable () -> Unit) = FlowRow(horizontalArrangement = Arrangement.spacedBy(8.dp)) { content() }

@Composable
fun SliderRow(title: String, label: String, value: Float, range: ClosedFloatingPointRange<Float> = 0f..1f, change: (Float) -> Unit) {
    Column {
        Row {
            Text(title, Modifier.weight(1f))
            Text(label)
        }
        Slider(value, change, valueRange = range)
    }
}

fun percent(value: Float) = "${(value * 100).roundToInt()} %"

private fun decibels(gain: Float) = if (gain > 0.001f) "%+.1f dB".format(20 * log10(gain)) else "Off"
