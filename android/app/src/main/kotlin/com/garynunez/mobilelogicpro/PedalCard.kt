package com.garynunez.mobilelogicpro

import androidx.compose.foundation.layout.Row
import androidx.compose.material3.Text
import androidx.compose.runtime.Composable
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.unit.sp

/** The hold actions of pedal button 3 and button 4. A menu lists the controls of each channel strip that is on. */
@Composable
fun PedalCard(audio: Audio) {
    val settings = audio.settings
    Card {
        Row(verticalAlignment = Alignment.CenterVertically) {
            Heading("Pedal", Modifier.weight(1f))
            val connected = audio.pedal.connected
            Text(if (connected) tr("Connected", "Conectado") else tr("Not connected", "No conectado"), color = if (connected) Theme.green else Theme.secondary, fontSize = 15.sp, fontWeight = FontWeight.SemiBold)
        }
        for (button in listOf(LoopButton.UNDO, LoopButton.CLEAR)) {
            val hold = settings.hold(button)
            val problem = settings.problem(hold, audio.strips)
            fun label(hold: Hold) = if (hold.control == Control.NOTHING) tr("Nothing", "Nada") else {
                "${settings.strips[hold.strip].name(hold.control)}, ${tr("input", "entrada")} ${settings.input(hold.strip)}"
            }
            val holds = listOf(Hold()) + (0 until audio.strips).filter { settings.strips[it].enabled }.flatMap { strip -> settings.strips[strip].controls.map { Hold(strip, it) } }
            Row(verticalAlignment = Alignment.CenterVertically) {
                Text(tr("Hold button ${button.ordinal + 1}", "Mantener el botón ${button.ordinal + 1}"), Modifier.weight(1f), fontSize = 15.sp)
                val color = if (problem != null) Theme.red else if (hold.control == Control.NOTHING) Theme.secondary else Theme.tints[hold.strip]
                MenuText(label(hold), color, 15, holds.map { label(it) to { audio.settings = audio.settings.hold(button, it) } }, holds.indexOf(hold))
            }
            if (problem != null) Caption("$problem ${tr("The hold does nothing.", "Mantenerlo no hace nada.")}", Theme.red)
        }
        Caption(tr("Hold a button for 2 seconds to switch its control on or off. A press shorter than 0.5 seconds does Undo or Clear.", "Mantén un botón pisado 2 segundos para encender o apagar su control. Una pisada de menos de 0.5 segundos hace Deshacer o Borrar."))
    }
}
