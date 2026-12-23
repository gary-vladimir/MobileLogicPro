package com.garynunez.mobilelogicpro

import android.content.res.AssetManager

/** The Swift audio engine, `native/Sources/Native/JNI.swift`. Call it on the main thread, except the functions that name another thread. */
object Native {
    init { System.loadLibrary("Native") }

    /** One line for each instrument: the name, six digits (1 for yes) and the presets with their drive. */
    external fun instruments(): String
    /** One line for each delay preset: the name, the level and the tempo. */
    external fun delayPresets(): String
    /** One line for each scale: the name and the mask. */
    external fun scales(): String
    external fun noteNames(key: Int, scale: Int): String

    /** On the worker thread. Makes a drum kit, see `Audio.sounds`. The result goes to `useKit` or to `prepare`, one time. */
    external fun makeKit(assets: AssetManager, sounds: String, key: Int, tempo: Float): Long
    external fun useKit(kit: Long)

    /** On the worker thread, while no other function runs. Makes a new engine. Call it before `run`. */
    external fun prepare(inputs: Int, kit: Long)
    /** On its own thread. It returns after `stop` with 0, or with an error. */
    external fun run(
        file: Int, clock: Int, control: Int,
        inputInterface: Int, inputAlternate: Int, inputEndpoint: Int, inputPacket: Int, inputChannels: Int, inputBytes: Int,
        outputInterface: Int, outputAlternate: Int, outputEndpoint: Int, outputPacket: Int, outputChannels: Int, outputBytes: Int,
    ): Int
    external fun stop()

    external fun setStrip(
        strip: Int, instrument: Int, preset: Int, gain: Float, muted: Boolean, enabled: Boolean, reverb: Float, looped: Boolean,
        body: Float, enhance: Boolean, drive: Float, chorus: Float, tremolo: Float, delay: Float, delayPreset: Int, tempo: Float,
        correction: Boolean, strength: Float, retuneTime: Float, harmonySteps: Int, harmonyLevel: Float, key: Int, scale: Int, noKey: Boolean,
    )
    external fun setMix(
        volume: Float, stereo: Boolean, swapped: Boolean, loopLevel: Float, loopSnap: Boolean,
        drumLevel: Float, drumReverb: Float, drumSensitivity: Float, drumsLooped: Boolean,
    )
    external fun setPadLevel(pad: Int, level: Float)

    /** One press of a loop button, 0 to 3. */
    external fun press(button: Int)
    /** Plays a pad from the screen. `pad` is an index in `Drums.notes`. */
    external fun tap(pad: Int, velocity: Int)
    /** On one MIDI thread at a time. A hit of the drum pad. */
    external fun hit(note: Int, velocity: Int)

    /** Fills the values of `Live`. */
    external fun read(target: DoubleArray)

    external fun record(on: Boolean)
    /** On the recording thread. Copies the next `capacity` frames of the 7 tracks: the left and the right side of the mix, 4 inputs and the drums. Track `n` starts at `n * capacity`. Only the last part has fewer frames. Returns the frames, 0 when there are not enough yet, and -1 after the end. */
    external fun readRecording(target: ShortArray, capacity: Int): Int
}

/** What the engine measures at one moment, for the screen. */
class Live(private val values: DoubleArray = DoubleArray(SIZE)) {
    /** Share of the available time that the processing needs, where 1 means that the sound has gaps. */
    val load get() = values[0].toFloat()
    val gaps get() = values[1].toInt()
    val lost get() = values[2].toInt()
    val limiterGain get() = values[3].toFloat()
    val limitedFrames get() = values[4]
    val loopState get() = LoopState.entries[values[5].toInt()]
    val loopLength get() = values[6].toInt()
    val loopPosition get() = values[7].toInt()
    val layers get() = values[8].toInt()
    val activeLayers get() = values[9].toInt()
    val startMove get() = values[10].toInt()
    val endMove get() = values[11].toInt()
    val taken get() = values[12].toInt()
    val loopCapacity get() = values[13].toInt()
    val canOverdub get() = values[14] != 0.0
    val lastSize get() = values[15].toInt()
    fun level(strip: Int) = values[16 + strip].toFloat()
    /** Number of input samples at full level since the start. */
    fun clips(strip: Int) = values[20 + strip].toInt()
    /** The sung note with its fraction. 0 means no pitch. */
    fun note(strip: Int) = values[24 + strip].toFloat()
    fun target(strip: Int) = values[28 + strip].toInt()
    fun hits(pad: Int) = values[32 + pad].toInt()
    fun velocity(pad: Int) = values[32 + Drums.notes.size + pad].toFloat()

    /** Frames that a recording lost since the start of audio. */
    val recordingLost get() = values[32 + 2 * Drums.notes.size].toInt()

    companion object {
        val SIZE = 33 + 2 * Drums.notes.size
        fun read() = Live(DoubleArray(SIZE).also(Native::read))
    }
}

/** In the order of `Looper.State` in the DSP package. */
enum class LoopState { EMPTY, RECORDING, PLAYING, OVERDUBBING, STOPPED, ARMED }

/** The four buttons of the pedal, in their order on the pedal. */
enum class LoopButton { LOOP, STOP, UNDO, CLEAR }
