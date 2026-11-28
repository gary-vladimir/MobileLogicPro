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

    static func load() -> Settings {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let settings = try? JSONDecoder().decode(Settings.self, from: data) else { return Settings() }
        return settings
    }

    func save() {
        UserDefaults.standard.set(try? JSONEncoder().encode(self), forKey: Self.storageKey)
    }
}
