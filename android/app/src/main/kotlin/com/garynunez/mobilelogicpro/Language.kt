package com.garynunez.mobilelogicpro

import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.setValue
import java.util.Locale

/** The language of the app: English, or Spanish. `Audio` stores it apart from the settings, so a song and Reset all settings keep it. */
object Language {
    var spanish by mutableStateOf(false)
    val locale: Locale get() = Locale.forLanguageTag(if (spanish) "es-MX" else "en-US")
}

/** The text in the language of the app. A screen that calls it draws again when the language changes. */
fun tr(english: String, spanish: String) = if (Language.spanish) spanish else english

private val spanishNames = mapOf(
    "Voice" to "Voz", "Acoustic guitar" to "Guitarra acústica", "Electric guitar" to "Guitarra eléctrica", "Track" to "Pista",
    "Natural" to "Natural", "Warm" to "Cálido", "Bright" to "Brillante", "Flat" to "Plano", "Clean" to "Limpio", "Lead" to "Solista",
    "Major" to "Mayor", "Minor" to "Menor", "Chromatic" to "Cromática", "Harmonic minor" to "Menor armónica",
    "Major pentatonic" to "Pentatónica mayor", "Minor pentatonic" to "Pentatónica menor", "Custom" to "Personalizada",
    "Quarter" to "Negra", "Dotted 8th" to "Corchea con puntillo", "Ambient" to "Ambiental",
)

/** The Spanish name of a name that the DSP package gives: an instrument, a preset, a scale or a delay preset. */
fun trName(name: String) = if (Language.spanish) spanishNames[name] ?: name else name
