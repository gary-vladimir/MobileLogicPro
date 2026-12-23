package com.garynunez.mobilelogicpro

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.hardware.usb.UsbManager
import android.os.SystemClock
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableIntStateOf
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import androidx.core.content.edit
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.Job
import kotlinx.coroutines.MainScope
import kotlinx.coroutines.delay
import kotlinx.coroutines.launch
import kotlinx.coroutines.withContext
import kotlinx.serialization.encodeToString
import java.util.Date
import kotlin.concurrent.thread
import kotlin.math.roundToInt

/** Owns the settings, the engine, the pedal, the drum pad and the recorder. It lives as long as the app, so the sound continues when the screen is off. */
class Audio(private val context: Context) {
    private val scope = MainScope()
    /** One thread at a time makes the kits and the engine. */
    private val worker = Dispatchers.Default.limitedParallelism(1)
    private val storage = context.getSharedPreferences("app", Context.MODE_PRIVATE)
    private val manager = context.getSystemService(UsbManager::class.java)

    private var storedSettings by mutableStateOf(load("settings") ?: Settings())
    var settings: Settings
        get() = storedSettings
        set(value) {
            storedSettings = value
            apply()
            saveSoon()
        }

    private var storedSongs by mutableStateOf(load<List<Song>>("songs") ?: Song.builtIn)
    var songs: List<Song>
        get() = storedSongs
        private set(value) {
            storedSongs = value
            saveSoon()
        }

    var running by mutableStateOf(false)
        private set
    var starting by mutableStateOf(false)
        private set
    /** Channel strips on the screen: one for each input of the interface at the last start, and 2 or more. */
    var strips by mutableIntStateOf(storage.getInt("strips", 2))
        private set
    /** Number of the drums among the inputs: the number after the last input of the interface. */
    val drumInput get() = strips + 1
    /** The name of the interface and its number of inputs. */
    var route by mutableStateOf("")
        private set
    /** Inputs of the interface in use. */
    private var inputs = 0
    var message by mutableStateOf<String?>(null)
    /** Name of a USB interface that the app does not know. Audio starts with it only after the user confirms. */
    var unconfirmedDevice by mutableStateOf<String?>(null)
    private var confirmedDevice: String? = null
    /** What the engine measures. The screen reads it about 30 times in a second. */
    var live by mutableStateOf(Live())
        private set
    /** Counts the starts of audio, because the counts in `live` begin again at each start. */
    var starts by mutableIntStateOf(0)
        private set

    val pedal = Pedal(context, ::press, ::hold) { settings.hold(it).control != Control.NOTHING }
    val drumPad = DrumPad(context)
    val recorder = Recorder(context) { message = it }
    private var checksAtStart = Checks()
    private var audioThread: Thread? = null
    private var saving: Job? = null
    /** What the kit that the engine plays, or is about to play, is made of. */
    private var loadedKit: String? = null
    private var kitLoading = false
    /** The pad to play when the kit that loads is ready. */
    private var auditionPad: Int? = null
    private var taps = listOf<Long>()

    init {
        Language.spanish = storage.getBoolean("spanish", false)
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(context: Context, intent: Intent) {
                if (intent.getBooleanExtra(UsbManager.EXTRA_PERMISSION_GRANTED, false)) start()
                else message = tr("The app needs access to the interface. Press the power button again.", "La app necesita acceso a la interfaz. Presiona otra vez el botón de encendido.")
            }
        }
        context.registerReceiver(receiver, IntentFilter(PERMISSION), Context.RECEIVER_NOT_EXPORTED)
        scope.launch {
            while (true) {
                if (running) live = Live.read()
                showLights()
                delay(33)
            }
        }
    }

    fun changeLanguage() {
        Language.spanish = !Language.spanish
        storage.edit { putBoolean("spanish", Language.spanish) }
    }

    private inline fun <reified T> load(key: String): T? =
        storage.getString(key, null)?.let { runCatching { storageFormat.decodeFromString<T>(it) }.getOrNull() }

    /** A slider changes a setting many times in a second, so the storage gets the last value of each half second. */
    private fun saveSoon() {
        if (saving?.isActive == true) return
        saving = scope.launch {
            delay(500)
            save()
        }
    }

    fun save() {
        storage.edit {
            putString("settings", storageFormat.encodeToString(settings))
            putString("songs", storageFormat.encodeToString(songs))
        }
    }

    fun start() {
        if (running || starting) return
        message = null
        val device = manager.deviceList.values.firstOrNull(UsbAudio::isInterface)
        if (device == null) {
            message = tr("Audio did not start. Connect the interface.", "El audio no inició. Conecta la interfaz.")
            return
        }
        val name = device.productName ?: device.deviceName
        // The app sends the inputs to the output live, so an unknown device can make loud feedback.
        if (!name.contains("UMC") && name != confirmedDevice) {
            unconfirmedDevice = name
            return
        }
        if (!manager.hasPermission(device)) {
            val intent = Intent(PERMISSION).setPackage(context.packageName)
            manager.requestPermission(device, PendingIntent.getBroadcast(context, 0, intent, PendingIntent.FLAG_MUTABLE))
            return
        }
        val connection = manager.openDevice(device)
        if (connection == null) {
            message = tr("$name does not open. Disconnect it and connect it again.", "$name no abre. Desconéctala y conéctala otra vez.")
            return
        }
        val usb = UsbAudio.parse(connection.rawDescriptors)
        if (usb == null || usb.input.channels > Settings().strips.size) {
            connection.close()
            message = tr("$name does not work with the app. The app needs a USB Audio 2.0 interface with 1 to 4 inputs.", "$name no funciona con la app. La app necesita una interfaz USB Audio 2.0 con 1 a 4 entradas.")
            return
        }
        starting = true
        scope.launch {
            // The engine that stopped can still be on its way out.
            withContext(Dispatchers.IO) {
                audioThread?.join()
                recorder.writer?.join()
            }
            val kit = kitSounds()
            val now = settings
            withContext(worker) { Native.prepare(usb.input.channels, Native.makeKit(context.assets, kit, now.key, now.tempo)) }
            loadedKit = kitSignature()
            kitLoading = false
            auditionPad = null
            inputs = usb.input.channels
            strips = maxOf(2, inputs)
            storage.edit { putInt("strips", strips) }
            route = "$name ($inputs ch)"
            running = true
            starting = false
            starts += 1
            apply()
            AudioService.start(context)
            audioThread = thread {
                val i = usb.input
                val o = usb.output
                val result = Native.run(
                    connection.fileDescriptor, usb.clock, usb.control,
                    i.number, i.alternate, i.endpoint, i.maxPacket, i.channels, i.sampleBytes,
                    o.number, o.alternate, o.endpoint, o.maxPacket, o.channels, o.sampleBytes,
                )
                connection.close()
                if (result != 0) scope.launch {
                    stop()
                    message = tr("$name stopped (error $result). Connect it again, then press the power button.", "$name se detuvo (error $result). Conéctala otra vez y presiona el botón de encendido.")
                }
            }
        }
    }

    fun confirmDevice() {
        confirmedDevice = unconfirmedDevice
        unconfirmedDevice = null
        start()
    }

    fun stop() {
        if (!running) return
        stopRecording()
        Native.stop()
        running = false
        live = Live()
        AudioService.stop(context)
    }

    /** One press of a loop button. The four buttons on the screen and the four buttons of the pedal call it. */
    fun press(button: LoopButton) {
        if (running) Native.press(button.ordinal)
    }

    /** A hold of a pedal button switches the control of its hold action, also while audio is off. Nothing happens when the control does not work with the interface and the channel strips. */
    private fun hold(button: LoopButton) {
        val hold = settings.hold(button)
        if (hold.control == Control.NOTHING || settings.problem(hold, strips) != null) return
        settings = settings.strip(hold.strip) { toggle(hold.control) }
        pedal.flash(settings.strips[hold.strip].isOn(hold.control))
    }

    private fun showLights() {
        val length = live.loopLength
        // A colour reaches the lights about 60 ms after this moment, so the lights show where the loop is then.
        val part = if (length > 0) (4L * ((live.loopPosition + 2880) % length) / length).toInt() else 0
        // A light that blinks changes four times in a second.
        pedal.show(if (running) live.loopState else null, part, SystemClock.uptimeMillis() / 250 % 2 == 0L)
    }

    fun select(song: Song) {
        settings = settings.applying(song.settings)
    }

    /** Saves the current settings as a new song. */
    fun addSong(name: String) {
        if (name.isNotBlank()) songs = songs + Song(name = name.trim(), settings = settings)
    }

    /** Replaces the settings of a song with the current settings. */
    fun update(song: Song) {
        songs = songs.map { if (it.id == song.id) it.copy(settings = settings) else it }
    }

    fun delete(song: Song) {
        songs = songs.filter { it.id != song.id }
    }

    /** Sets the tempo from the time between the last taps. A pause of more than 2 seconds starts a new count. */
    fun tapTempo() {
        val now = SystemClock.uptimeMillis()
        if (taps.isNotEmpty() && now - taps.last() > 2000) taps = emptyList()
        taps = (taps + now).takeLast(5)
        if (taps.size < 2) return
        val beat = (now - taps.first()) / (taps.size - 1f)
        settings = settings.copy(tempo = (60000 / beat).roundToInt().coerceIn(40, 240).toFloat())
    }

    /** Plays a pad of the drum kit, as a hit of the drum pad does. */
    fun play(pad: Int) {
        if (running) Native.tap(pad, 96)
    }

    /** Plays a pad after a change of its sound, when the new kit is ready. */
    fun audition(pad: Int) {
        if (kitLoading) auditionPad = pad else play(pad)
    }

    /** Sends all settings to the engine. */
    private fun apply() {
        if (!running) return
        val s = settings
        s.strips.forEachIndexed { index, strip ->
            Native.setStrip(
                index, strip.instrument, strip.preset, strip.gain, strip.muted, strip.enabled, strip.reverb, strip.looped,
                strip.body.value, strip.enhance, strip.drive.value, strip.chorus.value, strip.tremolo.value, strip.delay.value, strip.delayPreset, s.tempo,
                strip.pitchCorrection, strip.correctionStrength, strip.retuneTime, strip.harmonySteps, strip.harmonyLevel, s.key, s.scale, s.noKey,
            )
        }
        Native.setMix(s.master, s.stereo, s.swapped, s.loopLevel, s.loopSnap, s.drumLevel, s.drumReverb, s.drumSensitivity, s.drumsLooped)
        s.kit.pads.forEachIndexed { pad, setting -> Native.setPadLevel(pad, setting.level) }
        updateKit()
    }

    /** One text for each pad: the sound and the tuning in semitones, for example "snare:-1.5". */
    private fun kitSounds() = settings.kit.pads.joinToString(";") { "${it.sound}:${it.tune}" }

    /** What a drum kit is made of. The key and the tempo count only when a sound of the kit follows them. */
    private fun kitSignature(): String {
        val sounds = settings.kit.pads.mapNotNull { Drums.sound(it.sound) }
        val key = if (sounds.any { it.followsKey }) settings.key else null
        val tempo = if (sounds.any { it.followsTempo }) settings.tempo else null
        return "${kitSounds()} $key $tempo"
    }

    /** Makes the kit of the settings when it changed, and gives it to the engine. */
    private fun updateKit() {
        val signature = kitSignature()
        if (signature == loadedKit) return
        loadedKit = signature
        kitLoading = true
        val sounds = kitSounds()
        val now = settings
        val start = starts
        scope.launch {
            // A slider makes many kits in a second. Only the last one counts.
            delay(50)
            if (loadedKit != signature || starts != start) return@launch
            val kit = withContext(worker) { Native.makeKit(context.assets, sounds, now.key, now.tempo) }
            Native.useKit(kit)
            if (loadedKit != signature || starts != start) return@launch
            kitLoading = false
            auditionPad?.let(::play)
            auditionPad = null
        }
    }

    /** Counts of the sound problems since the start of audio: the gaps, the frames that the limiter lowered, for each channel strip the input samples at full level, and the frames that the recording lost. */
    private class Checks(val gaps: Int = 0, val limitedFrames: Double = 0.0, val clips: List<Int> = List(4) { 0 }, val hits: Int = 0, val recordingLost: Int = 0)

    private fun checks() = Live.read().let { now -> Checks(now.gaps, now.limitedFrames, List(4, now::clips), Drums.notes.indices.sumOf(now::hits), now.recordingLost) }

    fun toggleRecording() {
        if (recorder.since != null) return stopRecording()
        if (!running || recorder.saving) return
        checksAtStart = checks()
        val inputs = (1..inputs).filter { settings.strips[settings.stripOfInput(it)].enabled }
        recorder.start(inputs)
    }

    /** Stops the recording and saves its videos: the mix, then each input, then the drums. */
    private fun stopRecording() {
        val date = recorder.since ?: return
        val now = checks()
        val start = checksAtStart
        val clipped = (0 until strips).filter { now.clips[it] > start.clips[it] }.map { settings.input(it) }.sorted()
        val seconds = (now.limitedFrames - start.limitedFrames) / 48000
        val gaps = now.gaps - start.gaps
        val limited = "%.1f".format(Language.locale, seconds)
        val names = clipped.joinToString().ifEmpty { tr("none", "ninguna") }
        var checks = tr("Clipped inputs: $names. Gaps: $gaps. Limiter: $limited s.", "Entradas saturadas: $names. Cortes: $gaps. Limitador: $limited s.")
        val lost = now.recordingLost - start.recordingLost
        if (lost > 0) "%.1f".format(Language.locale, lost / 48000.0).let { checks += tr(" Lost: $it s.", " Perdido: $it s.") }
        val clean = clipped.isEmpty() && gaps == 0 && seconds < 0.05 && lost == 0
        val song = songs.firstOrNull { settings.matches(it.settings) }?.name
        val cards = Cards(song, Date(date), settings, strips, if (now.hits > start.hits) drumInput else null, checks, clean)
        recorder.stop(cards)
    }

    private companion object {
        const val PERMISSION = "com.garynunez.mobilelogicpro.USB"
    }
}
