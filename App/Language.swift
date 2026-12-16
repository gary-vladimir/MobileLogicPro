import Foundation
import Observation

/// The language of the app: English, or Spanish. It is stored apart from the settings, so a song and Reset all settings keep it.
@Observable final class Language {
    static let shared = Language()

    var spanish = UserDefaults.standard.bool(forKey: "spanish") {
        didSet { UserDefaults.standard.set(spanish, forKey: "spanish") }
    }

    var locale: Locale { Locale(identifier: spanish ? "es" : "en") }
}

/// The text in the language of the app. A view that calls it draws again when the language changes.
func tr(_ english: String, _ spanish: String) -> String {
    Language.shared.spanish ? spanish : english
}

/// The Spanish name of a name that the DSP package gives: an instrument, a preset, a scale or a delay preset.
func tr(name: String) -> String {
    guard Language.shared.spanish else { return name }
    return [
        "Voice": "Voz", "Acoustic guitar": "Guitarra acústica", "Electric guitar": "Guitarra eléctrica", "Track": "Pista",
        "Natural": "Natural", "Warm": "Cálido", "Bright": "Brillante", "Flat": "Plano", "Clean": "Limpio", "Lead": "Solista",
        "Major": "Mayor", "Minor": "Menor", "Chromatic": "Cromática", "Harmonic minor": "Menor armónica",
        "Major pentatonic": "Pentatónica mayor", "Minor pentatonic": "Pentatónica menor", "Custom": "Personalizada",
        "Quarter": "Negra", "Dotted 8th": "Corchea con puntillo", "Ambient": "Ambiental",
    ][name] ?? name
}
