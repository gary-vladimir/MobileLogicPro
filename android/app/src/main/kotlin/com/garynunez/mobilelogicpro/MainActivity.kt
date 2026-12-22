package com.garynunez.mobilelogicpro

import android.Manifest
import android.os.Bundle
import android.text.format.DateUtils
import androidx.activity.ComponentActivity
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.Canvas
import androidx.compose.foundation.background
import androidx.compose.foundation.clickable
import androidx.compose.foundation.combinedClickable
import androidx.compose.foundation.horizontalScroll
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.derivedStateOf
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableLongStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.alpha
import androidx.compose.ui.draw.clip
import androidx.compose.ui.geometry.CornerRadius
import androidx.compose.ui.geometry.Offset
import androidx.compose.ui.geometry.Size
import androidx.compose.ui.graphics.Brush
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.Path
import androidx.compose.ui.graphics.StrokeCap
import androidx.compose.ui.graphics.drawscope.DrawScope
import androidx.compose.ui.graphics.drawscope.Stroke
import androidx.compose.ui.platform.LocalView
import androidx.compose.ui.semantics.contentDescription
import androidx.compose.ui.semantics.semantics
import androidx.compose.ui.text.buildAnnotatedString
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.text.withStyle
import androidx.compose.ui.text.SpanStyle
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import kotlinx.coroutines.delay

class MainActivity : ComponentActivity() {
    private val audio get() = (application as App).audio

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge()
        setContent {
            MaterialTheme(darkColorScheme(primary = Color.White, onPrimary = Color.Black, surfaceContainer = Color(0xFF26262A), surfaceContainerHigh = Color(0xFF26262A))) {
                Surface(Modifier.fillMaxSize(), color = Theme.ground, contentColor = Color.White) { Content(audio) }
            }
        }
    }

    override fun onStop() {
        super.onStop()
        audio.save()
    }
}

/** The scroll area holds the loop, one channel strip for each input of the interface, the song settings and the songs. The reset button and the power button stay at the top, and Record, Volume and the limiter light stay at the bottom, so they are in reach at every scroll position. */
@Composable
private fun Content(audio: Audio) {
    // The pedal needs Bluetooth, so the app asks for it at its start.
    val bluetooth = rememberLauncherForActivityResult(ActivityResultContracts.RequestMultiplePermissions()) { audio.pedal.start() }
    LaunchedEffect(Unit) { bluetooth.launch(arrayOf(Manifest.permission.BLUETOOTH_SCAN, Manifest.permission.BLUETOOTH_CONNECT)) }
    val view = LocalView.current
    LaunchedEffect(audio.running) { view.keepScreenOn = audio.running }

    Column(Modifier.background(Theme.bar).safeDrawingPadding()) {
        TopBar(audio)
        Column(Modifier.weight(1f).background(Theme.ground).verticalScroll(rememberScrollState()).padding(16.dp, 14.dp), Arrangement.spacedBy(14.dp)) {
            audio.message?.let { Text(it, Modifier.fillMaxWidth().background(Theme.red.copy(0.12f), RoundedCornerShape(12.dp)).padding(12.dp), color = Theme.red, fontSize = 13.sp) }
            LoopCard(audio)
            // Pitch correction and harmony of a voice use the key, so Key and tempo is under the first voice.
            val voice = (0 until audio.strips).firstOrNull { audio.settings.strips[it].instrument == Instrument.VOICE }
            for (index in 0 until audio.strips) {
                StripCard(audio, index)
                if (index == voice) KeyTempoCard(audio)
                // The swap exchanges input 1 and input 2, so its button is between their channel strips.
                if (index == 0) Box(Modifier.fillMaxWidth(), Alignment.Center) {
                    FilledButton("⇅ ${tr("Swap inputs", "Intercambiar entradas")}", Modifier.width(220.dp), radius = 20.dp) { audio.settings = audio.settings.copy(swapped = !audio.settings.swapped) }
                }
            }
            DrumsCard(audio)
            if (voice == null) KeyTempoCard(audio)
            Card {
                Heading(tr("Output", "Salida"))
                Segments(listOf("Mono", tr("Stereo", "Estéreo")), if (audio.settings.stereo) 1 else 0) { audio.settings = audio.settings.copy(stereo = it == 1) }
            }
            PedalCard(audio)
            SongBar(audio)
        }
        TransportBar(audio)
    }
    audio.unconfirmedDevice?.let { device ->
        AlertDialog(
            { audio.unconfirmedDevice = null },
            title = { Text(tr("Unknown audio device", "Dispositivo de audio desconocido")) },
            text = { Text(tr("The app found $device, not a Behringer UMC202HD or UMC404HD. Turn the speaker down before you continue.", "La app encontró $device, no una Behringer UMC202HD o UMC404HD. Baja el volumen de la bocina antes de continuar.")) },
            confirmButton = { TextButton(audio::confirmDevice) { Text(tr("Use this device", "Usar este dispositivo")) } },
            dismissButton = { TextButton({ audio.unconfirmedDevice = null }) { Text(tr("Cancel", "Cancelar")) } },
        )
    }
}

/** The state of the audio, the interface in use, the reset button, the language button and the power button. The state is the largest text: it is what the player checks at a glance. */
@Composable
private fun TopBar(audio: Audio) {
    val microphone = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (granted) audio.start()
        else audio.message = tr("Microphone access is off. Turn it on in Settings > Apps > MobileLogicPro > Permissions.", "El acceso al micrófono está apagado. Actívalo en Ajustes > Apps > MobileLogicPro > Permisos.")
    }
    var asking by remember { mutableStateOf(false) }
    // The load changes all the time, so the text reads it two times in a second.
    var numbers by remember { mutableStateOf(audio.live) }
    LaunchedEffect(audio.starts) {
        while (true) {
            numbers = audio.live
            delay(500)
        }
    }
    Row(Modifier.fillMaxWidth().padding(16.dp, 10.dp), Arrangement.spacedBy(8.dp), Alignment.CenterVertically) {
        // The five bars of the app icon.
        Canvas(Modifier.size(32.dp, 30.dp)) {
            val width = 4.dp.toPx()
            listOf(0.4f, 0.74f, 1f, 0.63f, 0.34f).forEachIndexed { i, height ->
                drawRoundRect(Brush.horizontalGradient(listOf(Theme.orange, Theme.teal)), Offset(i * 1.75f * width, size.height * (1 - height) / 2), Size(width, size.height * height), CornerRadius(width / 2))
            }
        }
        Column(Modifier.weight(1f)) {
            Text("● ${if (audio.running) tr("LIVE", "EN VIVO") else tr("OFF", "APAGADO")}", color = if (audio.running) Theme.green else Theme.secondary, fontSize = 17.sp, fontWeight = FontWeight.Bold)
            if (audio.running) {
                Text(audio.route, color = Theme.secondary, fontSize = 12.sp, lineHeight = 15.sp, maxLines = 1, overflow = TextOverflow.Ellipsis)
                // Gaps show only after the first one, in red: a gap is a click or a short silence in the sound.
                Text(buildAnnotatedString {
                    append("10 ms, ${tr("load", "carga")} ${percent(numbers.load)}")
                    withStyle(SpanStyle(color = Theme.red)) {
                        if (numbers.gaps > 0) append(", ${tr("gaps", "cortes")} ${numbers.gaps}")
                        if (numbers.lost > 0) append(", ${tr("lost", "perdidos")} ${numbers.lost}")
                    }
                }, color = Theme.secondary, fontSize = 12.sp, lineHeight = 15.sp, maxLines = 2, style = digits)
            } else {
                Text(if (audio.starting) tr("Starting", "Iniciando") else tr("Press the power button to start", "Presiona el botón de encendido para empezar"), color = Theme.secondary, fontSize = 12.sp, lineHeight = 15.sp, minLines = 2, maxLines = 2)
            }
        }
        RoundButton(tr("Reset all settings", "Restablecer todos los ajustes"), 44, Theme.fill, { asking = true }) {
            val r = size.width * 0.18f
            val stroke = 2.2.dp.toPx()
            drawArc(Color.White, -60f, -290f, false, Offset(center.x - r, center.y - r), Size(2 * r, 2 * r), style = Stroke(stroke, cap = StrokeCap.Round))
            val x = center.x + r * 0.5f
            val y = center.y - r * 0.87f
            drawPath(Path().apply {
                moveTo(x - r * 0.75f, y)
                lineTo(x + r * 0.15f, y - r * 0.6f)
                lineTo(x + r * 0.15f, y + r * 0.6f)
                close()
            }, Color.White)
        }
        // The language button is between the two others, so a finger that goes for Reset does not stop the audio.
        val language = if (Language.spanish) "Idioma: español. Cambiar a inglés" else "Language: English. Change to Spanish"
        Box(Modifier.size(38.dp, 44.dp).clip(RoundedCornerShape(15.dp)).clickable(onClick = audio::changeLanguage).semantics { contentDescription = language }, Alignment.Center) {
            Box(Modifier.size(38.dp, 30.dp).background(Theme.fill, CircleShape), Alignment.Center) { Text(if (Language.spanish) "ES" else "EN", fontSize = 12.sp, fontWeight = FontWeight.Bold) }
        }
        val ink = if (audio.running) Color.Black else Color.White
        RoundButton(if (audio.running) tr("Stop audio", "Detener el audio") else tr("Start audio", "Iniciar el audio"), 48, if (audio.running) Theme.green else Color.White.copy(0.15f), {
            if (audio.running) audio.stop() else microphone.launch(Manifest.permission.RECORD_AUDIO)
        }) {
            val r = size.width * 0.19f
            val stroke = 2.6.dp.toPx()
            drawArc(ink, -55f, 290f, false, Offset(center.x - r, center.y - r), Size(2 * r, 2 * r), style = Stroke(stroke, cap = StrokeCap.Round))
            drawLine(ink, Offset(center.x, center.y - r * 1.2f), Offset(center.x, center.y - r * 0.1f), stroke, StrokeCap.Round)
        }
    }
    if (asking) AlertDialog(
        { asking = false },
        title = { Text(tr("Reset all settings?", "¿Restablecer todos los ajustes?")) },
        text = { Text(tr("Every setting returns to its value in a new installation. The songs and the language stay.", "Cada ajuste vuelve a su valor de una instalación nueva. Las canciones y el idioma se quedan.")) },
        confirmButton = {
            TextButton({
                asking = false
                audio.settings = Settings()
            }) { Text(tr("Reset", "Restablecer"), color = Theme.red) }
        },
        dismissButton = { TextButton({ asking = false }) { Text(tr("Cancel", "Cancelar")) } },
    )
}

@Composable
private fun RoundButton(label: String, size: Int, color: Color, onClick: () -> Unit, draw: DrawScope.() -> Unit) {
    Canvas(Modifier.size(size.dp).clip(CircleShape).background(color).clickable(onClick = onClick).semantics { contentDescription = label }, draw)
}

/** Record, Volume and the limiter light. */
@Composable
private fun TransportBar(audio: Audio) {
    val since = audio.recorder.since
    val saving = audio.recorder.saving
    var now by remember { mutableLongStateOf(0L) }
    LaunchedEffect(since) {
        while (since != null) {
            now = System.currentTimeMillis()
            delay(200)
        }
    }
    Row(Modifier.fillMaxWidth().padding(16.dp, 8.dp), Arrangement.spacedBy(12.dp), Alignment.CenterVertically) {
        val enabled = audio.running && !saving
        Row(
            Modifier.size(118.dp, 48.dp).alpha(if (enabled) 1f else 0.4f).clip(CircleShape).background(if (since != null) Theme.red else Color.White.copy(0.15f)).clickable(enabled, onClick = audio::toggleRecording),
            Arrangement.spacedBy(8.dp, Alignment.CenterHorizontally), Alignment.CenterVertically,
        ) {
            if (!saving) Box(Modifier.size(14.dp).background(if (since != null) Color.White else Theme.red, if (since != null) RoundedCornerShape(3.dp) else CircleShape))
            Text(if (since != null) DateUtils.formatElapsedTime(maxOf(0, now - since) / 1000) else if (saving) tr("Saving", "Guardando") else tr("Record", "Grabar"), fontSize = 16.sp, fontWeight = FontWeight.SemiBold, style = digits)
        }
        Column(Modifier.weight(1f)) {
            Row {
                Text(tr("Volume", "Volumen"), Modifier.weight(1f), color = Theme.secondary, fontSize = 12.sp)
                Text(decibels(audio.settings.master), color = Theme.secondary, fontSize = 12.sp, style = digits)
            }
            Slider(tr("Volume", "Volumen"), audio.settings.master, 0f..1f, Color.White) { audio.settings = audio.settings.copy(master = it) }
        }
        // The light is red while the limiter lowers the gain.
        val limited by remember { derivedStateOf { audio.running && audio.live.limiterGain < 0.98f } }
        StatusLight(tr("LIMIT", "LÍMITE"), limited)
    }
}

/** One button for each song. A tap applies the song. A long press opens a menu to save the current settings to the song or to delete it. */
@Composable
private fun SongBar(audio: Audio) {
    var naming by remember { mutableStateOf(false) }
    Row(Modifier.horizontalScroll(rememberScrollState()), Arrangement.spacedBy(8.dp)) {
        for (song in audio.songs) {
            var menu by remember(song.id) { mutableStateOf(false) }
            // The song is green while the current settings are the settings of the song.
            val on = audio.settings.matches(song.settings)
            Box {
                SongChip(song.name, on, Modifier.combinedClickable(onLongClick = { menu = true }) { audio.select(song) })
                DropdownMenu(menu, { menu = false }) {
                    DropdownMenuItem({ Text(tr("Save current settings to this song", "Guardar los ajustes actuales en esta canción")) }, {
                        menu = false
                        audio.update(song)
                    })
                    DropdownMenuItem({ Text(tr("Delete", "Eliminar"), color = Theme.red) }, {
                        menu = false
                        audio.delete(song)
                    })
                }
            }
        }
        SongChip("+ ${tr("Song", "Canción")}", false, Modifier.clickable { naming = true })
    }
    if (naming) {
        var name by remember { mutableStateOf("") }
        AlertDialog(
            { naming = false },
            title = { Text(tr("New song", "Nueva canción")) },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(12.dp)) {
                    Text(tr("Saves the current settings under this name.", "Guarda los ajustes actuales con este nombre."))
                    OutlinedTextField(name, { name = it }, label = { Text(tr("Name", "Nombre")) }, singleLine = true)
                }
            },
            confirmButton = {
                TextButton({
                    naming = false
                    audio.addSong(name)
                }) { Text(tr("Save", "Guardar")) }
            },
            dismissButton = { TextButton({ naming = false }) { Text(tr("Cancel", "Cancelar")) } },
        )
    }
}

@Composable
private fun SongChip(title: String, on: Boolean, modifier: Modifier) {
    Box(Modifier.height(40.dp).clip(CircleShape).background(if (on) Theme.green else Theme.fill).then(modifier).padding(horizontal = 14.dp), Alignment.Center) {
        Text(title, color = if (on) Color.Black else Color.White, fontSize = 15.sp, fontWeight = if (on) FontWeight.Bold else FontWeight.SemiBold)
    }
}
