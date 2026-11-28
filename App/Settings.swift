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
        /// Linear gain, 1 is unity.
        var gain: Float = 1
        var muted = false
        var reverb: Float = 0.25
        var preset = 0
        var drive = Effect(amount: 0.4)
        var chorus = Effect(amount: 0.5)
        var tremolo = Effect(amount: 0.5)
        var delay = Effect(amount: 0.4)
        /// Index in `DelayPreset.all`.
        var delayPreset = 2
    }

    var voice = Strip()
    var guitar = Strip()
    var pitchCorrection = true
    /// 0 for C up to 11 for B.
    var key = 0
    /// Raw value of `DSP.Scale`.
    var scale = 0
    /// Seconds.
    var retuneTime: Float = 0.03
    /// Scale notes from the sung note to the harmony voice. 0 is off.
    var harmonySteps = 0
    var harmonyLevel: Float = 0.5
    /// Beats per minute.
    var tempo: Float = 120
    var stereo = false
    var master: Float = 0.8

    private static let storageKey = "settings"

    /// The output volume belongs to the room, not to a song, so the comparison ignores it.
    func matches(_ other: Settings) -> Bool {
        var copy = other
        copy.master = master
        return copy == self
    }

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
