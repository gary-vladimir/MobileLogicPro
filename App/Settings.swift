import Foundation

/// Every value the user can change. Stored in UserDefaults, so the app starts with the sound of the last session.
struct Settings: Codable, Equatable {
    struct Strip: Codable, Equatable {
        /// Linear gain, 1 is unity.
        var gain: Float = 1
        var muted = false
        var reverb: Float = 0.25
        var preset = 0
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
