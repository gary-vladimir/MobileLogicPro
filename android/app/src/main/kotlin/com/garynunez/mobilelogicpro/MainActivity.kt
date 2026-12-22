package com.garynunez.mobilelogicpro

import android.Manifest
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
import androidx.compose.material3.Button
import androidx.compose.material3.LinearProgressIndicator
import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.Slider
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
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

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        audio = Audio(this)
        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        enableEdgeToEdge()
        setContent {
            MaterialTheme(darkColorScheme()) {
                Surface(Modifier.fillMaxSize()) { Screen(audio) }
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
private fun Screen(audio: Audio) {
    val permission = rememberLauncherForActivityResult(ActivityResultContracts.RequestPermission()) { granted ->
        if (granted) audio.start() else audio.message = "The app needs the microphone permission to hear the interface."
    }
    val levels = remember { List(2) { mutableFloatStateOf(0f) } }
    var status by remember { mutableStateOf("") }
    LaunchedEffect(audio.running) {
        while (audio.running) {
            levels.forEachIndexed { strip, level -> level.floatValue = Native.level(strip) }
            status = "load ${(Native.load() * 100).roundToInt()} %, gaps ${Native.gaps()}, lost ${Native.lost()}"
            delay(50)
        }
        levels.forEach { it.floatValue = 0f }
        status = ""
    }

    Column(Modifier.safeDrawingPadding().padding(24.dp), Arrangement.spacedBy(16.dp)) {
        Text(if (audio.running) "LIVE" else "OFF", style = MaterialTheme.typography.displaySmall)
        Button(
            onClick = { if (audio.running) audio.stop() else permission.launch(Manifest.permission.RECORD_AUDIO) },
            modifier = Modifier.fillMaxWidth().height(64.dp),
        ) { Text(if (audio.running) "Stop audio" else "Start audio") }
        listOf("Input 1: voice", "Input 2: acoustic guitar").forEachIndexed { strip, title ->
            Text(title)
            LinearProgressIndicator(progress = { levels[strip].floatValue.coerceIn(0f, 1f) }, modifier = Modifier.fillMaxWidth())
        }
        Text("Volume ${(audio.volume * 100).roundToInt()} %")
        Slider(audio.volume, audio::changeVolume)
        Text(status)
        audio.message?.let { Text(it, color = MaterialTheme.colorScheme.error) }
    }
}
