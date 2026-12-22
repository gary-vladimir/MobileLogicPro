package com.garynunez.mobilelogicpro

/** The Swift audio engine, `native/Sources/Native/JNI.swift`. Call it on the main thread only. */
object Native {
    init { System.loadLibrary("Native") }

    /** Returns 0, -1 when Android opened another device, or an AAudio error. */
    external fun start(inputDevice: Int, outputDevice: Int): Int
    external fun stop()
    external fun setVolume(volume: Float)
    external fun lost(): Boolean
    external fun level(): Float
    external fun load(): Float
    external fun gaps(): Int
    external fun burst(): Int
    external fun exclusive(): Boolean
    external fun latency(): Float

    /** Measures the interface without the sound driver of the phone. Call it on its own thread. Returns one line of text. */
    external fun usbTest(file: Int, clock: Int, depth: Int, seconds: Int, clicks: Boolean): String
}
