package com.garynunez.mobilelogicpro

/** Kind of sound source on an input. The list comes from the DSP package, `Preset.swift`. */
class Instrument(val name: String, val presets: List<Preset>, val hasBody: Boolean, val hasEnhance: Boolean, val hasDrive: Boolean, val hasEffects: Boolean, val hasTremolo: Boolean) {
    /** `drive` is the amount of drive that fits the preset. null means that the preset does not change the drive. */
    class Preset(val name: String, val drive: Float?)

    companion object {
        /** In the order of their numbers in the settings. */
        val all = Native.instruments().lines().map { line ->
            val fields = line.split(";")
            val has = fields[1].map { it == '1' }
            val presets = fields.drop(2).map { Preset(it.substringBefore("="), it.substringAfter("=").toFloatOrNull()) }
            Instrument(fields[0], presets, has[0], has[1], has[2], has[3], has[4])
        }
        const val VOICE = 0
        const val ACOUSTIC_GUITAR = 1
    }
}
