import DSP
import Foundation

/// Every value the user can change. Stored in UserDefaults, so the app starts with the sound of the last session.
struct Settings: Codable, Equatable {
    struct Effect: Codable, Equatable {
        var on = false
        /// 0 to 1.
        var amount: Float
        /// The amount for the DSP code, where 0 turns the effect off.
        var value: Float { on ? amount : 0 }
    }

    struct Strip: Codable, Equatable {
        /// Raw value of `DSP.Instrument`.
        var instrument = 0
        /// Index in the presets of the instrument.
        var preset = 0
        /// Linear gain, 1 is unity.
        var gain: Float = 1
        var muted = false
        /// false turns the input off: the app does not process it, does not record it and hides its controls.
        var enabled = true
        var reverb: Float = 0.25
        /// false keeps the channel strip out of the loop.
        var looped = true
        /// Share of the microphone sound of an acoustic guitar. At 0 the strip uses the cable signal alone.
        var body = Effect(amount: 1)
        /// Gives the karaoke microphone the tone of the studio microphone and removes most of its hiss.
        var enhance = false
        var pitchCorrection = true
        /// Share of the distance to the target note that the voice moves, 0 to 1.
        var correctionStrength: Float = 1
        /// Seconds.
        var retuneTime: Float = 0.03
        /// Scale notes from the sung note to the harmony voice. 0 is off.
        var harmonySteps = 0
        /// The interval that harmony turns on with: the last one in use.
        var harmonyInterval = 2
        var harmonyLevel: Float = 0.5
        var drive = Effect(amount: 0.4)
        var chorus = Effect(amount: 0.5)
        var tremolo = Effect(amount: 0.5)
        var delay = Effect(amount: 0.4)
        /// Index in `DelayPreset.all`.
        var delayPreset = 2

        var kind: Instrument { Instrument(rawValue: instrument) ?? .voice }

        mutating func select(_ instrument: Instrument) {
            self.instrument = instrument.rawValue
            select(preset: 0)
        }

        /// An amplifier preset of the electric guitar also sets the drive.
        mutating func select(preset index: Int) {
            preset = index
            guard let amount = kind.presets[index].drive else { return }
            drive.on = amount > 0
            if amount > 0 { drive.amount = amount }
        }

        mutating func toggleHarmony() {
            if harmonySteps == 0 {
                harmonySteps = harmonyInterval
            } else {
                harmonyInterval = harmonySteps
                harmonySteps = 0
            }
        }

        func has(_ control: Hold.Control) -> Bool {
            switch control {
            case .nothing: false
            case .mute: true
            case .chorus, .delay: kind.hasEffects
            case .body: kind.hasBody
            case .correction, .harmony: kind.hasPitch
            case .drive: kind.hasDrive
            case .tremolo: kind.hasTremolo
            }
        }

        /// The controls of the instrument that a hold can switch.
        var controls: [Hold.Control] { Hold.Control.allCases.filter(has) }

        /// The voice calls its delay Echo.
        func name(of control: Hold.Control) -> String {
            switch control {
            case .nothing: tr("Nothing", "Nada")
            case .mute: tr("Mute", "Silenciar")
            case .body: tr("Body", "Cuerpo")
            case .correction: tr("Correction", "Corrección")
            case .harmony: tr("Harmony", "Armonía")
            case .drive: tr("Drive", "Saturación")
            case .chorus: "Chorus"
            case .tremolo: tr("Tremolo", "Trémolo")
            case .delay: kind == .voice ? tr("Echo", "Eco") : "Delay"
            }
        }

        /// The names of the controls of the instrument that are on, for example "Body", "Drive" and "Delay Jungle". The channel strip shows them under its name, and the picture of a recording lists them.
        var active: [String] {
            let instrument = kind
            var names: [String] = []
            if instrument.hasBody, body.on { names.append(name(of: .body)) }
            if instrument.hasEnhance, enhance { names.append(tr("Mic enhance", "Mejorar micrófono")) }
            if instrument.hasPitch {
                if pitchCorrection { names.append(tr("Pitch correction", "Corrección de afinación")) }
                if harmonySteps != 0 { names.append(name(of: .harmony)) }
            }
            if instrument.hasDrive, drive.on { names.append(name(of: .drive)) }
            if instrument.hasEffects, chorus.on { names.append(name(of: .chorus)) }
            if instrument.hasTremolo, tremolo.on { names.append(name(of: .tremolo)) }
            if instrument.hasEffects, delay.on, DelayPreset.all.indices.contains(delayPreset) {
                names.append("\(name(of: .delay)) \(tr(name: DelayPreset.all[delayPreset].name))")
            }
            return names
        }

        /// Switches a control on or off and returns its new state. An effect keeps its amount.
        mutating func toggle(_ control: Hold.Control) -> Bool {
            switch control {
            case .nothing: return false
            case .mute: muted.toggle(); return muted
            case .body: body.on.toggle(); return body.on
            case .correction: pitchCorrection.toggle(); return pitchCorrection
            case .harmony: toggleHarmony(); return harmonySteps != 0
            case .drive: drive.on.toggle(); return drive.on
            case .chorus: chorus.on.toggle(); return chorus.on
            case .tremolo: tremolo.on.toggle(); return tremolo.on
            case .delay: delay.on.toggle(); return delay.on
            }
        }

        /// A song does not change what is connected to an input: the instrument, its preset, its body setting, Mic enhance, its level, the mute switch, the off switch and the loop switch.
        fileprivate mutating func keepSetup(of other: Strip) {
            instrument = other.instrument
            preset = other.preset
            body = other.body
            enhance = other.enhance
            gain = other.gain
            muted = other.muted
            enabled = other.enabled
            looped = other.looped
        }
    }

    /// One pad of a drum kit.
    struct Pad: Codable, Equatable {
        /// `DrumSoundInfo.id` of the sound.
        var sound: String
        /// Linear gain, 1 is unity.
        var level: Float = 1
        /// Semitones, from -6 to 6.
        var tune: Float = 0
    }

    /// The sounds of the pads of a MIDI drum pad, in the order of `Drums.notes`.
    struct Kit: Codable, Equatable {
        var name: String
        var about: String
        var pads: [Pad]

        init(name: String, about: String, pads: [Pad]) {
            self.name = name
            self.about = about
            self.pads = pads
        }

        /// A kit stored before the hi-hat pedal has fewer pads: the pedal gets the pedal hi-hat, and the open hi-hat gets the sound of the hi-hat pad, or the open hi-hat when that is the closed hi-hat.
        init(from decoder: Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            name = try container.decode(String.self, forKey: .name)
            about = try container.decode(String.self, forKey: .about)
            pads = try container.decode([Pad].self, forKey: .pads)
            if pads.count == 9 { pads.append(Pad(sound: "hat_pedal")) }
            if pads.count == 10 { pads.append(pads[2].sound == "hat" ? Pad(sound: "hat_open") : pads[2]) }
        }
    }

    /// What a hold of pedal button 3 or 4 does: it switches a control of one channel strip on or off.
    struct Hold: Codable, Equatable {
        /// `nothing` and not an optional, because a stored nil would load as the default.
        enum Control: String, Codable, CaseIterable {
            case nothing, mute, body, correction, harmony, drive, chorus, tremolo, delay
        }

        /// Position of the channel strip on the screen, 0 to 3.
        var strip = 0
        var control = Control.nothing
    }

    /// The first channel strip takes input 1 and the second takes input 2, or the reverse when `swapped` is true. The third takes input 3 and the fourth takes input 4. An interface with two inputs uses the first two.
    var first = Strip()
    var second = Strip(instrument: Instrument.acousticGuitar.rawValue)
    /// Muted by default, so an input that is new on the screen is silent until the user turns it on.
    var third = Strip(muted: true)
    var fourth = Strip(instrument: Instrument.acousticGuitar.rawValue, muted: true)
    var swapped = false
    /// Linear gain of the drums of a MIDI drum pad.
    var drumLevel: Float = 1
    /// Low by default: the snare and the toms have their own reverb in their files.
    var drumReverb: Float = 0.08
    /// Multiplies the velocity of each hit, so a soft hit can reach the loud recordings.
    var drumSensitivity: Float = 1
    /// false keeps the drums out of the loop.
    var drumsLooped = true
    /// The kits with the changes of the user. A song selects a kit and does not change it.
    var drumKits = Kit.presets
    /// Index in `drumKits`.
    var drumKit = 0
    /// 0 for C up to 11 for B.
    var key = 0
    /// true corrects the voice to the nearest of all 12 notes. Harmony and the tuned drum sounds still use `key`.
    var noKey = false
    /// Index in `Scale.presets`.
    var scale = 0
    /// Mask of a scale that is not in `Scale.presets`. 0 when the scale is the one that `scale` selects.
    var notes = 0
    /// Beats per minute.
    var tempo: Float = 120
    var stereo = false
    /// Linear gain of the loop in the mix.
    var loopLevel: Float = 1
    /// true moves the start and the end of a loop recording to the notes next to the presses.
    var loopSnap = true
    /// 0 by default, so a new installation and a reset are silent until the user raises the volume.
    var master: Float = 0
    /// The defaults fit the default instruments: a voice on the first channel strip and a guitar on the second.
    var undoHold = Hold(strip: 0, control: .harmony)
    var clearHold = Hold(strip: 1, control: .drive)

    private static let storageKey = "settings"

    static let stripCount = 4

    /// The channel strip at a position on the screen, 0 to 3.
    subscript(strip index: Int) -> Strip {
        get { [first, second, third, fourth][index] }
        set {
            switch index {
            case 0: first = newValue
            case 1: second = newValue
            case 2: third = newValue
            default: fourth = newValue
            }
        }
    }

    /// The hold action of a pedal button. Buttons 1 and 2 have none: the moment of their press sets the start and the end of a loop, so they cannot wait to tell a press from a hold.
    subscript(hold button: Looper.Button) -> Hold {
        get { button == .undo ? undoHold : button == .clear ? clearHold : Hold() }
        set {
            if button == .undo { undoHold = newValue }
            if button == .clear { clearHold = newValue }
        }
    }

    /// Why a hold does nothing with an interface of `strips` inputs. nil when it works or has no control.
    func problem(with hold: Hold, strips: Int) -> String? {
        guard hold.control != .nothing else { return nil }
        let input = input(ofStrip: hold.strip)
        let strip = self[strip: hold.strip]
        if hold.strip >= strips { return tr("The interface has no input \(input).", "La interfaz no tiene entrada \(input).") }
        if !strip.enabled { return tr("Input \(input) is off.", "La entrada \(input) está apagada.") }
        if !strip.has(hold.control) {
            return tr("\(strip.kind.name) on input \(input) has no \(strip.name(of: hold.control)).", "\(tr(name: strip.kind.name)) en la entrada \(input) no tiene \(strip.name(of: hold.control)).")
        }
        return nil
    }

    /// Number of the input that the channel strip at a position on the screen takes.
    func input(ofStrip index: Int) -> Int { swapped && index < 2 ? 2 - index : index + 1 }

    /// Position on the screen of the channel strip that takes an input.
    func strip(ofInput input: Int) -> Int { swapped && input <= 2 ? 2 - input : input - 1 }

    /// The scale of the song.
    var selectedScale: Scale {
        get {
            if notes != 0 { return Scale(mask: UInt16(truncatingIfNeeded: notes)) }
            return Scale.presets.indices.contains(scale) ? Scale.presets[scale].scale : .major
        }
        set {
            if let index = Scale.presets.firstIndex(where: { $0.scale == newValue }) {
                scale = index
                notes = 0
            } else {
                notes = Int(newValue.mask)
            }
        }
    }

    /// Names of the 12 notes from C, with sharps or flats as the key and the scale need.
    var noteNames: [String] { Tuning.noteNames(key: key, scale: selectedScale) }

    /// For example "Eb minor".
    var keyName: String { "\(noteNames[key]) \(tr(name: selectedScale.name).lowercased())" }

    /// These settings after a song is applied. A song changes the key, the scale, the tempo, the effects, the drum kit and the drum reverb. The rest belongs to the hardware and the room, so it stays.
    func applying(_ song: Settings) -> Settings {
        var result = song
        result.first.keepSetup(of: first)
        result.second.keepSetup(of: second)
        result.third.keepSetup(of: third)
        result.fourth.keepSetup(of: fourth)
        result.swapped = swapped
        result.drumLevel = drumLevel
        result.drumSensitivity = drumSensitivity
        result.drumsLooped = drumsLooped
        result.drumKits = drumKits
        result.stereo = stereo
        result.loopLevel = loopLevel
        result.loopSnap = loopSnap
        result.master = master
        result.undoHold = undoHold
        result.clearHold = clearHold
        return result
    }

    func matches(_ song: Settings) -> Bool { applying(song) == self }

    static func load() -> Settings {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let json = try? JSONSerialization.jsonObject(with: data),
              let settings = decode(json: json, defaults: Settings()) else { return Settings() }
        return settings
    }

    func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(self), forKey: Self.storageKey)
    }
}

extension Decodable where Self: Encodable {
    /// Decodes a JSON object. A value that the object does not have, because an older version of the app saved it, comes from `defaults`. So an app update keeps the saved settings and songs.
    static func decode(json: Any, defaults: Self) -> Self? {
        guard let base = try? JSONSerialization.jsonObject(with: JSONEncoder().encode(defaults)) else { return nil }
        let merged = merge(json, into: base)
        guard JSONSerialization.isValidJSONObject(merged),
              let data = try? JSONSerialization.data(withJSONObject: merged) else { return nil }
        return try? JSONDecoder().decode(Self.self, from: data)
    }
}

private func merge(_ stored: Any, into defaults: Any) -> Any {
    guard let stored = stored as? [String: Any], var result = defaults as? [String: Any] else { return stored }
    for (key, value) in stored { result[key] = result[key].map { merge(value, into: $0) } ?? value }
    return result
}

extension Settings {
    /// The kit that plays. A song of an older version can name a kit that does not exist: then the first kit plays.
    var kit: Kit {
        get { drumKits.indices.contains(drumKit) ? drumKits[drumKit] : drumKits[0] }
        set { if drumKits.indices.contains(drumKit) { drumKits[drumKit] = newValue } }
    }
}
