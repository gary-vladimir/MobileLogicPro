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
        var pitchCorrection = true
        /// Seconds.
        var retuneTime: Float = 0.03
        /// Scale notes from the sung note to the harmony voice. 0 is off.
        var harmonySteps = 0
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

        /// A song does not change what is connected to an input: the instrument, its preset, its body setting, its level, the mute switch, the off switch and the loop switch.
        fileprivate mutating func keepSetup(of other: Strip) {
            instrument = other.instrument
            preset = other.preset
            body = other.body
            gain = other.gain
            muted = other.muted
            enabled = other.enabled
            looped = other.looped
        }
    }

    /// The first channel strip takes input 1 and the second takes input 2, or the reverse when `swapped` is true. The third takes input 3 and the fourth takes input 4. An interface with two inputs uses the first two.
    var first = Strip()
    var second = Strip(instrument: Instrument.acousticGuitar.rawValue)
    /// Muted by default, so an input that is new on the screen is silent until the user turns it on.
    var third = Strip(muted: true)
    var fourth = Strip(instrument: Instrument.acousticGuitar.rawValue, muted: true)
    var swapped = false
    /// 0 for C up to 11 for B.
    var key = 0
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

    /// These settings after a song is applied. A song changes the key, the scale, the tempo and the effects. The rest belongs to the hardware and the room, so it stays.
    func applying(_ song: Settings) -> Settings {
        var result = song
        result.first.keepSetup(of: first)
        result.second.keepSetup(of: second)
        result.third.keepSetup(of: third)
        result.fourth.keepSetup(of: fourth)
        result.swapped = swapped
        result.stereo = stereo
        result.loopLevel = loopLevel
        result.loopSnap = loopSnap
        result.master = master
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
