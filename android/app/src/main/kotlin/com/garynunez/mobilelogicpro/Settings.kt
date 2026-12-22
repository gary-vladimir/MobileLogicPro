package com.garynunez.mobilelogicpro

import kotlinx.serialization.Serializable
import kotlinx.serialization.json.Json
import java.util.UUID

@Serializable
data class Effect(val on: Boolean = false, /** 0 to 1. */ val amount: Float) {
    /** The amount for the engine, where 0 turns the effect off. */
    val value get() = if (on) amount else 0f
}

/** The settings of one channel strip. */
@Serializable
data class Strip(
    /** Index in `Instrument.all`. */
    val instrument: Int = Instrument.VOICE,
    /** Index in the presets of the instrument. */
    val preset: Int = 0,
    /** Linear gain, 1 is unity. */
    val gain: Float = 1f,
    val muted: Boolean = false,
    /** false turns the input off: the app does not process it, does not record it and hides its controls. */
    val enabled: Boolean = true,
    val reverb: Float = 0.25f,
    /** false keeps the channel strip out of the loop. */
    val looped: Boolean = true,
    /** Share of the microphone sound of an acoustic guitar. */
    val body: Effect = Effect(amount = 1f),
    /** Gives the karaoke microphone the tone of the studio microphone and removes most of its hiss. */
    val enhance: Boolean = false,
    val pitchCorrection: Boolean = true,
    /** Share of the distance to the target note that the voice moves, 0 to 1. */
    val correctionStrength: Float = 1f,
    /** Seconds. */
    val retuneTime: Float = 0.03f,
    /** Scale notes from the sung note to the harmony voice. 0 is off. */
    val harmonySteps: Int = 0,
    /** The interval that harmony turns on with: the last one in use. */
    val harmonyInterval: Int = 2,
    val harmonyLevel: Float = 0.5f,
    val drive: Effect = Effect(amount = 0.4f),
    val chorus: Effect = Effect(amount = 0.5f),
    val tremolo: Effect = Effect(amount = 0.5f),
    val delay: Effect = Effect(amount = 0.4f),
    /** Index in `DelayPreset.all`. */
    val delayPreset: Int = 2,
) {
    val kind get() = Instrument.all[instrument]

    fun select(instrument: Int) = copy(instrument = instrument).selectPreset(0)

    /** An amplifier preset of the electric guitar also sets the drive. */
    fun selectPreset(index: Int): Strip {
        val amount = kind.presets[index].drive ?: return copy(preset = index)
        return copy(preset = index, drive = Effect(amount > 0, if (amount > 0) amount else drive.amount))
    }

    fun toggleHarmony() = if (harmonySteps == 0) copy(harmonySteps = harmonyInterval) else copy(harmonySteps = 0, harmonyInterval = harmonySteps)

    fun has(control: Control) = when (control) {
        Control.NOTHING -> false
        Control.MUTE -> true
        Control.CHORUS, Control.DELAY -> kind.hasEffects
        Control.BODY -> kind.hasBody
        Control.CORRECTION, Control.HARMONY -> kind.hasPitch
        Control.DRIVE -> kind.hasDrive
        Control.TREMOLO -> kind.hasTremolo
    }

    /** The controls of the instrument that a hold can switch. */
    val controls get() = Control.entries.filter(::has)

    /** The voice calls its delay Echo. */
    fun name(control: Control) = when (control) {
        Control.NOTHING -> tr("Nothing", "Nada")
        Control.MUTE -> tr("Mute", "Silenciar")
        Control.BODY -> tr("Body", "Cuerpo")
        Control.CORRECTION -> tr("Correction", "Corrección")
        Control.HARMONY -> tr("Harmony", "Armonía")
        Control.DRIVE -> tr("Drive", "Saturación")
        Control.CHORUS -> "Chorus"
        Control.TREMOLO -> tr("Tremolo", "Trémolo")
        Control.DELAY -> if (instrument == Instrument.VOICE) tr("Echo", "Eco") else "Delay"
    }

    /** The names of the controls of the instrument that are on, for example "Body", "Drive" and "Delay Jungle". */
    val active get() = buildList {
        val kind = kind
        if (kind.hasBody && body.on) add(name(Control.BODY))
        if (kind.hasEnhance && enhance) add(tr("Mic enhance", "Mejorar micrófono"))
        if (kind.hasPitch) {
            if (pitchCorrection) add(tr("Pitch correction", "Corrección de afinación"))
            if (harmonySteps != 0) add(name(Control.HARMONY))
        }
        if (kind.hasDrive && drive.on) add(name(Control.DRIVE))
        if (kind.hasEffects && chorus.on) add(name(Control.CHORUS))
        if (kind.hasTremolo && tremolo.on) add(name(Control.TREMOLO))
        if (kind.hasEffects && delay.on) add("${name(Control.DELAY)} ${trName(DelayPreset.all[delayPreset].name)}")
    }

    /** Switches a control. An effect keeps its amount. */
    fun toggle(control: Control) = when (control) {
        Control.NOTHING -> this
        Control.MUTE -> copy(muted = !muted)
        Control.BODY -> copy(body = body.copy(on = !body.on))
        Control.CORRECTION -> copy(pitchCorrection = !pitchCorrection)
        Control.HARMONY -> toggleHarmony()
        Control.DRIVE -> copy(drive = drive.copy(on = !drive.on))
        Control.CHORUS -> copy(chorus = chorus.copy(on = !chorus.on))
        Control.TREMOLO -> copy(tremolo = tremolo.copy(on = !tremolo.on))
        Control.DELAY -> copy(delay = delay.copy(on = !delay.on))
    }

    fun isOn(control: Control) = when (control) {
        Control.NOTHING -> false
        Control.MUTE -> muted
        Control.BODY -> body.on
        Control.CORRECTION -> pitchCorrection
        Control.HARMONY -> harmonySteps != 0
        Control.DRIVE -> drive.on
        Control.CHORUS -> chorus.on
        Control.TREMOLO -> tremolo.on
        Control.DELAY -> delay.on
    }

    /** A song does not change what is connected to an input: the instrument, its preset, its body setting, Mic enhance, its level, the mute switch, the off switch and the loop switch. */
    fun keepingSetup(other: Strip) = copy(
        instrument = other.instrument, preset = other.preset, body = other.body, enhance = other.enhance,
        gain = other.gain, muted = other.muted, enabled = other.enabled, looped = other.looped,
    )
}

/** A control of a channel strip that a hold of a pedal button can switch. */
enum class Control { NOTHING, MUTE, BODY, CORRECTION, HARMONY, DRIVE, CHORUS, TREMOLO, DELAY }

/** What a hold of pedal button 3 or 4 does: it switches a control of one channel strip on or off. `strip` is the position of the channel strip on the screen, 0 to 3. */
@Serializable
data class Hold(val strip: Int = 0, val control: Control = Control.NOTHING)

/** One pad of a drum kit. `sound` is the id of a `DrumSound`, `level` a linear gain and `tune` semitones from -6 to 6. */
@Serializable
data class Pad(val sound: String, val level: Float = 1f, val tune: Float = 0f)

/** The sounds of the pads of a MIDI drum pad, in the order of `Drums.notes`. */
@Serializable
data class Kit(val name: String, val pads: List<Pad>)

/** Every value the user can change. Stored on the phone, so the app starts with the sound of the last session. */
@Serializable
data class Settings(
    /** The first channel strip takes input 1 and the second takes input 2, or the reverse when `swapped` is true. The third takes input 3 and the fourth takes input 4. The last two are muted, so an input that is new on the screen is silent until the user turns it on. */
    val strips: List<Strip> = listOf(Strip(), Strip(Instrument.ACOUSTIC_GUITAR), Strip(muted = true), Strip(Instrument.ACOUSTIC_GUITAR, muted = true)),
    val swapped: Boolean = false,
    val drumLevel: Float = 1f,
    /** Low by default: the snare and the toms have their own reverb in their files. */
    val drumReverb: Float = 0.08f,
    /** Multiplies the velocity of each hit, so a soft hit can reach the loud recordings. */
    val drumSensitivity: Float = 1f,
    val drumsLooped: Boolean = true,
    /** The kits with the changes of the user. A song selects a kit and does not change it. */
    val drumKits: List<Kit> = Drums.kits,
    val drumKit: Int = 0,
    /** 0 for C up to 11 for B. */
    val key: Int = 0,
    /** true corrects the voice to the nearest of all 12 notes. Harmony and the tuned drum sounds still use `key`. */
    val noKey: Boolean = false,
    /** Mask of the scale, see `Scale`. */
    val scale: Int = Scale.presets[0].mask,
    /** Beats per minute. */
    val tempo: Float = 120f,
    val stereo: Boolean = false,
    val loopLevel: Float = 1f,
    /** true moves the start and the end of a loop recording to the notes next to the presses. */
    val loopSnap: Boolean = true,
    /** 0 by default, so a new installation and a reset are silent until the user raises the volume. */
    val master: Float = 0f,
    val undoHold: Hold = Hold(0, Control.HARMONY),
    val clearHold: Hold = Hold(1, Control.DRIVE),
) {
    fun strip(index: Int, change: Strip.() -> Strip) = copy(strips = strips.mapIndexed { i, strip -> if (i == index) strip.change() else strip })

    val kit get() = drumKits.getOrElse(drumKit) { drumKits[0] }

    fun kit(change: Kit.() -> Kit) = copy(drumKits = drumKits.mapIndexed { i, kit -> if (i == drumKit) kit.change() else kit })

    fun pad(index: Int, change: Pad.() -> Pad) = kit { copy(pads = pads.mapIndexed { i, pad -> if (i == index) pad.change() else pad }) }

    /** The hold action of a pedal button. Buttons 1 and 2 have none: the moment of their press sets the start and the end of a loop, so they cannot wait to tell a press from a hold. */
    fun hold(button: LoopButton) = when (button) {
        LoopButton.UNDO -> undoHold
        LoopButton.CLEAR -> clearHold
        else -> Hold()
    }

    fun hold(button: LoopButton, hold: Hold) = if (button == LoopButton.UNDO) copy(undoHold = hold) else copy(clearHold = hold)

    /** Why a hold does nothing with an interface of `count` inputs. null when it works or has no control. */
    fun problem(hold: Hold, count: Int): String? {
        if (hold.control == Control.NOTHING) return null
        val input = input(hold.strip)
        val strip = strips[hold.strip]
        return when {
            hold.strip >= count -> tr("The interface has no input $input.", "La interfaz no tiene entrada $input.")
            !strip.enabled -> tr("Input $input is off.", "La entrada $input está apagada.")
            !strip.has(hold.control) -> tr("${strip.kind.name} on input $input has no ${strip.name(hold.control)}.", "${trName(strip.kind.name)} en la entrada $input no tiene ${strip.name(hold.control)}.")
            else -> null
        }
    }

    /** Number of the input that the channel strip at a position on the screen takes. */
    fun input(strip: Int) = if (swapped && strip < 2) 2 - strip else strip + 1

    /** Position on the screen of the channel strip that takes an input. */
    fun stripOfInput(input: Int) = if (swapped && input <= 2) 2 - input else input - 1

    val noteNames get() = noteNames(key, scale)

    /** For example "Eb minor". */
    val keyName get() = "${noteNames[key]} ${trName(Scale.name(scale)).lowercase()}"

    /** These settings after a song is applied. A song changes the key, the scale, the tempo, the effects, the drum kit and the drum reverb. The rest belongs to the hardware and the room, so it stays. */
    fun applying(song: Settings) = song.copy(
        strips = song.strips.mapIndexed { i, strip -> strip.keepingSetup(strips[i]) },
        swapped = swapped, drumLevel = drumLevel, drumSensitivity = drumSensitivity, drumsLooped = drumsLooped, drumKits = drumKits,
        stereo = stereo, loopLevel = loopLevel, loopSnap = loopSnap, master = master, undoHold = undoHold, clearHold = clearHold,
    )

    fun matches(song: Settings) = applying(song) == this
}

/** A named copy of the settings, so one tap sets the key, the tempo and the effects of a song. `Settings.applying` lists what a song does not change. */
@Serializable
data class Song(val id: String = UUID.randomUUID().toString(), val name: String, val settings: Settings) {
    companion object {
        private fun delayPreset(name: String) = DelayPreset.all.indexOfFirst { it.name == name }.coerceAtLeast(0)

        /** The song list of a new installation. The guitar effects are on the second channel strip. */
        val builtIn get() = listOf(
            // The original recording is in B major at 152 BPM.
            Song(name = "Take It All", settings = Settings(key = 11, tempo = 152f).strip(1) { copy(delay = Effect(true, 0.5f), delayPreset = delayPreset("Take It All")) }),
            // The original recording is in Eb minor at 122 BPM, with the guitars tuned one semitone down.
            Song(name = "Welcome to the Jungle", settings = Settings(key = 3, scale = Scale.presets.first { it.name == "Minor" }.mask, tempo = 122f).strip(1) {
                copy(drive = Effect(true, 0.7f), delay = Effect(true, 0.5f), delayPreset = delayPreset("Jungle"))
            }),
        )
    }
}

/** A value that the stored text does not have, because an older version of the app saved it, gets its default. */
val storageFormat = Json { ignoreUnknownKeys = true; encodeDefaults = true; coerceInputValues = true }
