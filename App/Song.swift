import DSP
import Foundation

/// A named copy of the settings, so one tap prepares the app for a song.
struct Song: Codable, Identifiable, Equatable {
    var id = UUID()
    var name: String
    var settings: Settings

    private static let storageKey = "songs"

    /// The song list of a new installation.
    static var takeItAll: Song {
        var settings = Settings()
        // The original recording is in B major at 152 BPM.
        settings.key = 11
        settings.tempo = 152
        settings.guitar.delay = Settings.Effect(on: true, amount: 0.5)
        settings.guitar.delayPreset = DelayPreset.all.firstIndex { $0.name == "Take It All" } ?? 0
        return Song(name: "Take It All", settings: settings)
    }

    static func load() -> [Song] {
        guard let data = UserDefaults.standard.data(forKey: storageKey),
              let list = (try? JSONSerialization.jsonObject(with: data)) as? [Any] else { return [takeItAll] }
        return list.compactMap { decode(json: $0, defaults: Song(name: "", settings: Settings())) }
    }

    static func save(_ songs: [Song]) {
        UserDefaults.standard.set(try? JSONEncoder().encode(songs), forKey: storageKey)
    }
}
