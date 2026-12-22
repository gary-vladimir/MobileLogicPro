package com.garynunez.mobilelogicpro

/** Kind of sound source on an input. The list comes from the DSP package, `Preset.swift`. */
class Instrument(
    val name: String, val presets: List<Preset>,
    val hasBody: Boolean, val hasEnhance: Boolean, val hasDrive: Boolean, val hasEffects: Boolean, val hasTremolo: Boolean, val hasPitch: Boolean,
) {
    /** `drive` is the amount of drive that fits the preset. null means that the preset does not change the drive. */
    class Preset(val name: String, val drive: Float?)

    companion object {
        const val VOICE = 0
        const val ACOUSTIC_GUITAR = 1

        /** In the order of their numbers in the settings. */
        val all = Native.instruments().lines().map { line ->
            val fields = line.split(";")
            val has = fields[1].map { it == '1' }
            val presets = fields.drop(2).map { Preset(it.substringBefore("="), it.substringAfter("=").toFloatOrNull()) }
            Instrument(fields[0], presets, has[0], has[1], has[2], has[3], has[4], has[5])
        }
    }
}

/** `mix` is the recommended level of the repeats. `tempo` is the tempo of the song for a preset made for one song. */
class DelayPreset(val name: String, val mix: Float, val tempo: Float?) {
    companion object {
        val all = Native.delayPresets().lines().map { line -> line.split(";").let { DelayPreset(it[0], it[1].toFloat(), it[2].toFloatOrNull()) } }
    }
}

/** Bit `i` of `mask` is set when the note `i` semitones above the key belongs to the scale. */
class Scale(val name: String, val mask: Int) {
    companion object {
        val presets = Native.scales().lines().map { line -> line.split(";").let { Scale(it[0], it[1].toInt()) } }
        fun name(mask: Int) = presets.firstOrNull { it.mask == mask }?.name ?: "Custom"
    }
}

private val noteNames = mutableMapOf<Pair<Int, Int>, List<String>>()

/** Names of the 12 notes from C, with sharps or flats as the key and the scale need. */
fun noteNames(key: Int, scale: Int) = noteNames.getOrPut(key to scale) { Native.noteNames(key, scale).split(";") }
