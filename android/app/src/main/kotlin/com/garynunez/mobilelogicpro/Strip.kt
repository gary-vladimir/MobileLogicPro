package com.garynunez.mobilelogicpro

import android.content.SharedPreferences
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import kotlin.reflect.KProperty

/** The settings of one channel strip. Each change goes to the engine and to the storage of the phone, so the app starts with the sound of the last session. `index` is 0 for input 1. */
class Strip(private val index: Int, private val storage: SharedPreferences) {
    /** Index in `Instrument.all`. */
    private var instrument by Saved("instrument", if (index == 0) Instrument.VOICE else Instrument.ACOUSTIC_GUITAR)
    /** Index in the presets of the instrument. */
    var preset by Saved("preset", 0)
        private set
    /** Linear gain, 1 is unity. */
    var gain by Saved("gain", 1f)
    var muted by Saved("muted", false)
    /** false turns the input off: the engine does not process it. */
    var enabled by Saved("enabled", true)
    var reverb by Saved("reverb", 0.25f)
    /** Gives a karaoke microphone the tone of a studio microphone and removes most of its hiss. */
    var enhance by Saved("enhance", false)
    /** Share of the microphone sound of an acoustic guitar. */
    val body = Effect("body", 1f)
    val drive = Effect("drive", 0.4f)
    val chorus = Effect("chorus", 0.5f)
    val tremolo = Effect("tremolo", 0.5f)

    val kind get() = Instrument.all[instrument]

    fun select(kind: Instrument) {
        instrument = Instrument.all.indexOf(kind)
        selectPreset(0)
    }

    /** An amplifier preset of the electric guitar also sets the drive. */
    fun selectPreset(index: Int) {
        preset = index
        val amount = kind.presets[index].drive ?: return
        drive.on = amount > 0
        if (amount > 0) drive.amount = amount
    }

    /** Sends all settings to the engine. */
    fun apply() = Native.setStrip(index, instrument, preset, gain, muted, enabled, reverb, body.value, enhance, drive.value, chorus.value, tremolo.value)

    inner class Effect(name: String, amount: Float) {
        var on by Saved("$name.on", false)
        /** 0 to 1. */
        var amount by Saved("$name.amount", amount)
        /** The amount for the engine, where 0 turns the effect off. */
        val value get() = if (on) amount else 0f
    }

    private inner class Saved<T : Any>(name: String, default: T) {
        private val key = "strip$index.$name"
        @Suppress("UNCHECKED_CAST")
        private var state by mutableStateOf(storage.all[key] as T? ?: default)

        operator fun getValue(owner: Any, property: KProperty<*>) = state

        operator fun setValue(owner: Any, property: KProperty<*>, value: T) {
            state = value
            val editor = storage.edit()
            when (value) {
                is Boolean -> editor.putBoolean(key, value)
                is Float -> editor.putFloat(key, value)
                is Int -> editor.putInt(key, value)
            }
            editor.apply()
            apply()
        }
    }
}
