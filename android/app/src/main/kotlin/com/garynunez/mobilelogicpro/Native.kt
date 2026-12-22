package com.garynunez.mobilelogicpro

/** The Swift audio engine, `native/Sources/Native/JNI.swift`. Call it on the main thread, except `run`. */
object Native {
    init { System.loadLibrary("Native") }

    /** Makes a new engine. Call it before `run`. */
    external fun prepare()
    /** Call it on its own thread. It returns after `stop` with 0, or with an error. */
    external fun run(file: Int, clock: Int): Int
    external fun stop()
    external fun setVolume(volume: Float)
    /** One line for each instrument: the name, five digits (1 for yes) and the presets with their drive. `Instrument` reads it. */
    external fun instruments(): String
    external fun setStrip(strip: Int, instrument: Int, preset: Int, gain: Float, muted: Boolean, enabled: Boolean, reverb: Float, body: Float, enhance: Boolean, drive: Float, chorus: Float, tremolo: Float)
    /** The peak level of a channel strip, 0 to 3. */
    external fun level(strip: Int): Float
    external fun load(): Float
    external fun gaps(): Int
    external fun lost(): Int
}
