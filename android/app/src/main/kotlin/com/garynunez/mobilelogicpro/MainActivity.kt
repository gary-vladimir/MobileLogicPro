package com.garynunez.mobilelogicpro

import android.Manifest
import android.media.AudioManager
import android.os.Bundle
import android.view.WindowManager
import androidx.activity.ComponentActivity
import androidx.activity.compose.rememberLauncherForActivityResult
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawingPadding
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Slider
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableFloatStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Modifier
import androidx.compose.ui.unit.dp
import kotlinx.coroutines.delay
import kotlin.math.roundToInt

class MainActivity : ComponentActivity() {
    private lateinit var audio: Audio
    private lateinit var usbTest: UsbTest

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        audio = Audio(getSystemService(AudioManager::class.java))
        usbTest = UsbTest(this)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        enableEdgeToEdge()
        setContent {
            MaterialTheme(darkColorScheme()) {
                Surface(Modifier.fillMaxSize()) { Screen(audio, usbTest) }
            }
        }
    }

    // Android silences the input of an app that is not on the screen.
    override fun onStop() {
        super.onStop()
        audio.stop()
    }
}

@Composable
private fun Screen(audio: Audio, usbTest: UsbTest) {
    val permission = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (granted) audio.start() else audio.message = "The app needs the microphone permission to hear the interface."
    }
    var level by remember { mutableFloatStateOf(0f) }
    var status by remember { mutableStateOf("") }
    LaunchedEffect(audio.running) {
        while (audio.running) {
            audio.check()
            level = Native.level()
            status = "${audio.device}\n" +
                "latency ${Native.latency().roundToInt()} ms, block ${Native.burst()}, ${if (Native.exclusive()) "exclusive" else "shared"}\n" +
                "load ${(Native.load() * 100).roundToInt()} %, gaps ${Native.gaps()}"
            delay(50)
        }
        level = 0f
        status = ""
    }

    Column(Modifier.safeDrawingPadding().padding(24.dp), Arrangement.spacedBy(16.dp)) {
        Text(if (audio.running) "LIVE" else "OFF", style = MaterialTheme.typography.displaySmall)
        Button(
            onClick = { if (audio.running) audio.stop() else permission.launch(Manifest.permission.RECORD_AUDIO) },
            enabled = !usbTest.running,
            modifier = Modifier.fillMaxWidth().height(64.dp),
        ) { Text(if (audio.running) "Stop audio" else "Start audio") }
        Text("Input 1")
        LinearProgressIndicator(progress = { level.coerceIn(0f, 1f) }, modifier = Modifier.fillMaxWidth())
        Text("Volume ${(audio.volume * 100).roundToInt()} %")
        Slider(audio.volume, audio::changeVolume)
        Text(status)
        TextButton(onClick = { usbTest.start(clicks = false) }, enabled = !audio.running && !usbTest.running) { Text("USB test, silent") }
        TextButton(onClick = { usbTest.start(clicks = true) }, enabled = !audio.running && !usbTest.running) { Text("USB delay test, clicks: cable from output 1 to input 1") }
        Text(usbTest.result, style = MaterialTheme.typography.bodySmall)
        audio.message?.let { Text(it, color = MaterialTheme.colorScheme.error) }
    }

    audio.unconfirmed?.let { name ->
        AlertDialog(
            onDismissRequest = { audio.unconfirmed = null },
            title = { Text("Unknown audio device") },
            text = { Text("The app found $name, not a Behringer UMC202HD or UMC404HD. Turn the speaker down before you continue.") },
            confirmButton = { TextButton(onClick = { audio.start(confirmed = true) }) { Text("Use this device") } },
            dismissButton = { TextButton(onClick = { audio.unconfirmed = null }) { Text("Cancel") } },
        )
    }
}
