package com.garynunez.mobilelogicpro

import androidx.compose.ui.graphics.Color

/** A sound that a pad can play. `native/Sources/Native/DrumLibrary.swift` loads it or makes it. */
class DrumSound(val id: String, private val english: String, private val spanish: String, val category: Category) {
    enum class Category(private val english: String, private val spanish: String, val color: Color) {
        KICK("Kick", "Bombo", Theme.red),
        SNARE("Snare", "Tarola", Theme.orange),
        HAT("Hi-hat", "Hi-hat", Theme.yellow),
        TOM("Tom", "Tom", Theme.green),
        CYMBAL("Cymbal", "Platillo", Theme.cyan),
        PERCUSSION("Percussion", "Percusión", Theme.purple),
        LATIN("Latin", "Latina", Theme.pink),
        ELECTRONIC("Electronic", "Electrónica", Theme.indigo);

        val title get() = tr(english, spanish)
    }

    val name get() = tr(english, spanish)

    /** The app makes the sound at the frequency of the key of the song. */
    val followsKey get() = id == "808" || id == "sub_drop" || id == "boom"

    /** The sound is one bar of the tempo long. */
    val followsTempo get() = id == "reverse"
}

object Drums {
    /** General MIDI notes of the 9 pads (kick, snare, closed hi-hat, three toms, crash, ride, second crash), then the hi-hat pedal and the open hi-hat. The same order as in the DSP package. */
    val notes = listOf(36, 38, 42, 43, 45, 48, 49, 51, 57, 44, 46)

    val sounds = listOf(
        DrumSound("kick", "Kick", "Bombo", DrumSound.Category.KICK),
        DrumSound("kick_tight", "Tight kick", "Bombo seco", DrumSound.Category.KICK),
        DrumSound("cajon_bass", "Cajón bass", "Cajón grave", DrumSound.Category.KICK),
        DrumSound("snare", "Worship snare", "Tarola de alabanza", DrumSound.Category.SNARE),
        DrumSound("snare_dry", "Dry snare", "Tarola seca", DrumSound.Category.SNARE),
        DrumSound("crossstick", "Cross-stick", "Aro", DrumSound.Category.SNARE),
        DrumSound("clap_snare", "Clap snare", "Tarola con aplauso", DrumSound.Category.SNARE),
        DrumSound("cajon_slap", "Cajón slap", "Cajón agudo", DrumSound.Category.SNARE),
        DrumSound("hat", "Closed hi-hat", "Hi-hat cerrado", DrumSound.Category.HAT),
        DrumSound("hat_half", "Half-open hi-hat", "Hi-hat medio abierto", DrumSound.Category.HAT),
        DrumSound("hat_open", "Open hi-hat", "Hi-hat abierto", DrumSound.Category.HAT),
        DrumSound("hat_pedal", "Pedal hi-hat", "Hi-hat de pedal", DrumSound.Category.HAT),
        DrumSound("tom_high", "High tom", "Tom agudo", DrumSound.Category.TOM),
        DrumSound("tom_mid", "Mid tom", "Tom medio", DrumSound.Category.TOM),
        DrumSound("tom_low", "Low tom", "Tom grave", DrumSound.Category.TOM),
        DrumSound("tom_floor", "Floor tom", "Tom de piso", DrumSound.Category.TOM),
        DrumSound("crash", "Crash", "Crash", DrumSound.Category.CYMBAL),
        DrumSound("crash2", "Crash 2", "Crash 2", DrumSound.Category.CYMBAL),
        DrumSound("ride", "Ride", "Ride", DrumSound.Category.CYMBAL),
        DrumSound("ride_bell", "Ride bell", "Campana del ride", DrumSound.Category.CYMBAL),
        DrumSound("splash", "Splash", "Splash", DrumSound.Category.CYMBAL),
        DrumSound("china", "China", "China", DrumSound.Category.CYMBAL),
        DrumSound("tambourine", "Tambourine", "Pandero", DrumSound.Category.PERCUSSION),
        DrumSound("shaker", "Shaker", "Shaker", DrumSound.Category.PERCUSSION),
        DrumSound("clap", "Claps", "Aplausos", DrumSound.Category.PERCUSSION),
        DrumSound("snap", "Snaps", "Chasquidos", DrumSound.Category.PERCUSSION),
        DrumSound("conga_high", "Quinto", "Quinto", DrumSound.Category.LATIN),
        DrumSound("conga_low", "Conga", "Conga", DrumSound.Category.LATIN),
        DrumSound("tumba", "Tumba", "Tumba", DrumSound.Category.LATIN),
        DrumSound("bongo_high", "Bongo high", "Bongó agudo", DrumSound.Category.LATIN),
        DrumSound("bongo_low", "Bongo low", "Bongó grave", DrumSound.Category.LATIN),
        DrumSound("cowbell", "Cowbell", "Cencerro", DrumSound.Category.LATIN),
        DrumSound("guiro", "Güiro", "Güiro", DrumSound.Category.LATIN),
        DrumSound("claves", "Claves", "Claves", DrumSound.Category.LATIN),
        DrumSound("808", "808", "808", DrumSound.Category.ELECTRONIC),
        DrumSound("sub_drop", "Sub drop", "Sub drop", DrumSound.Category.ELECTRONIC),
        DrumSound("boom", "Boom", "Boom", DrumSound.Category.ELECTRONIC),
        DrumSound("reverse", "Reverse cymbal", "Platillo en reversa", DrumSound.Category.ELECTRONIC),
        DrumSound("impact", "Impact", "Impacto", DrumSound.Category.ELECTRONIC),
    )

    fun sound(id: String) = sounds.firstOrNull { it.id == id }

    /** The pads in the order of `notes`. */
    val kits = listOf(
        kit("Domingo", "kick", "snare", "hat", "tom_low", "tom_mid", "crossstick", "crash", "ride", "tambourine", "hat_pedal", "hat_open"),
        kit("Híbrido", "808", "clap_snare", "hat", "boom", "snap", "sub_drop", "crash", "reverse", "tambourine", "hat_pedal", "hat_open"),
        kit("Alabanza", "kick_tight", "snare_dry", "cowbell", "conga_low", "conga_high", "bongo_high", "crash", "guiro", "shaker", "hat_pedal", "cowbell"),
        kit("Acústico", "cajon_bass", "cajon_slap", "shaker", "tumba", "conga_low", "crossstick", "splash", "ride_bell", "tambourine", "shaker", "shaker"),
    )

    private fun kit(name: String, vararg sounds: String) = Kit(name, sounds.map { Pad(it) })

    fun about(kit: Kit) = when (kit.name) {
        "Domingo" -> tr("Acoustic worship kit for Sunday songs and ballads.", "Batería acústica de alabanza para los cantos del domingo y las baladas.")
        "Híbrido" -> tr("808, claps and booms for modern worship. The 808, the boom and the sub drop follow the key, and the reverse cymbal lasts one bar.", "808, aplausos y booms para la alabanza moderna. El 808, el boom y el sub drop siguen la tonalidad, y el platillo en reversa dura un compás.")
        "Alabanza" -> tr("Latin percussion for fast songs of praise.", "Percusión latina para los cantos rápidos de alabanza.")
        "Acústico" -> tr("Cajón and hand percussion for acoustic sets.", "Cajón y percusión de mano para sets acústicos.")
        else -> ""
    }
}
