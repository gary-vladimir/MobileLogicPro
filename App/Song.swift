import DSP
import Foundation

/// A named copy of the settings, so one tap sets the key, the tempo and the effects of a song. `Settings.applying` lists what a song does not change.
struct Song: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var settings: Settings

    private static let storageKey = "songs"

    /// The song list of a new installation. The guitar effects are on the second channel strip.
    static var builtIn: [Song] {
        // The original recording is in B major at 152 BPM.
        var takeItAll = Settings()
        takeItAll.key = 11
        takeItAll.tempo = 152
        takeItAll.second.delay = Settings.Effect(on: true, amount: 0.5)
        takeItAll.second.delayPreset = delayPreset("Take It All")
        // The original recording is in D# minor at 122 BPM, with the guitars tuned one semitone down.
        var jungle = Settings()
        jungle.key = 3
        jungle.scale = Scale.minor.rawValue
        jungle.tempo = 122
        jungle.second.drive = Settings.Effect(on: true, amount: 0.7)
        jungle.second.delay = Settings.Effect(on: true, amount: 0.5)
        jungle.second.delayPreset = delayPreset("Jungle")
        return [Song(name: "Take It All", settings: takeItAll), Song(name: "Welcome to the Jungle", settings: jungle)]
    }

    private static func delayPreset(_ name: String) -> Int {
        DelayPreset.all.firstIndex { $0.name == name } ?? 0
    }

    static func load() -> [Song] {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let list = (try? JSONSerialization.jsonObject(with: data)) as? [Any] else { return builtIn }
        return list.compactMap { decode(json: $0, defaults: Song(name: "", settings: Settings())) }
    }

    static func save(_ songs: [Song]) {
        UserDefaults.standard.set(try? JSONEncoder().encode(songs), forKey: storageKey)
    }
}
