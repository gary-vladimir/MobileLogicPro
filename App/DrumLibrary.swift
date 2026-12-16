import AVFoundation
import DSP
import SwiftUI

/// A sound that a pad can play.
struct DrumSoundInfo: Identifiable, Equatable {
    enum Category: String, CaseIterable {
        case kick = "Kick", snare = "Snare", hat = "Hi-hat", tom = "Tom", cymbal = "Cymbal", percussion = "Percussion", latin = "Latin", electronic = "Electronic"

        var color: Color {
            switch self {
            case .kick: .red
            case .snare: .orange
            case .hat: .yellow
            case .tom: .green
            case .cymbal: .cyan
            case .percussion: .purple
            case .latin: .pink
            case .electronic: .indigo
            }
        }

        var symbol: String {
            switch self {
            case .kick: "circle.circle.fill"
            case .snare: "circle.grid.cross.fill"
            case .hat: "line.3.horizontal"
            case .tom: "circle.circle"
            case .cymbal: "sun.max.fill"
            case .percussion: "hands.clap.fill"
            case .latin: "music.note"
            case .electronic: "waveform"
            }
        }
    }

    /// How the app gets the sound.
    enum Source: Equatable {
        /// Files `<id>_<layer>_<round robin>.wav` in the app.
        case file
        /// Made at the frequency of the key of the song.
        case eightOhEight, subDrop
        /// A tom file with a sine at the frequency of the key of the song.
        case boom(tom: String)
        /// A cymbal file played backwards, one bar of the tempo long.
        case reversed(cymbal: String)
    }

    let id: String
    let name: String
    let category: Category
    var source = Source.file

    /// The sound follows the key of the song.
    var followsKey: Bool {
        switch source {
        case .eightOhEight, .subDrop, .boom: true
        default: false
        }
    }

    var followsTempo: Bool {
        if case .reversed = source { return true }
        return false
    }

    static let all: [DrumSoundInfo] = [
        .init(id: "kick", name: "Kick", category: .kick),
        .init(id: "kick_tight", name: "Tight kick", category: .kick),
        .init(id: "cajon_bass", name: "Cajón bass", category: .kick),
        .init(id: "snare", name: "Worship snare", category: .snare),
        .init(id: "snare_dry", name: "Dry snare", category: .snare),
        .init(id: "crossstick", name: "Cross-stick", category: .snare),
        .init(id: "clap_snare", name: "Clap snare", category: .snare),
        .init(id: "cajon_slap", name: "Cajón slap", category: .snare),
        .init(id: "hat", name: "Closed hi-hat", category: .hat),
        .init(id: "hat_half", name: "Half-open hi-hat", category: .hat),
        .init(id: "hat_open", name: "Open hi-hat", category: .hat),
        .init(id: "hat_pedal", name: "Pedal hi-hat", category: .hat),
        .init(id: "tom_high", name: "High tom", category: .tom),
        .init(id: "tom_mid", name: "Mid tom", category: .tom),
        .init(id: "tom_low", name: "Low tom", category: .tom),
        .init(id: "tom_floor", name: "Floor tom", category: .tom),
        .init(id: "crash", name: "Crash", category: .cymbal),
        .init(id: "crash2", name: "Crash 2", category: .cymbal),
        .init(id: "ride", name: "Ride", category: .cymbal),
        .init(id: "ride_bell", name: "Ride bell", category: .cymbal),
        .init(id: "splash", name: "Splash", category: .cymbal),
        .init(id: "china", name: "China", category: .cymbal),
        .init(id: "tambourine", name: "Tambourine", category: .percussion),
        .init(id: "shaker", name: "Shaker", category: .percussion),
        .init(id: "clap", name: "Claps", category: .percussion),
        .init(id: "snap", name: "Snaps", category: .percussion),
        .init(id: "conga_high", name: "Quinto", category: .latin),
        .init(id: "conga_low", name: "Conga", category: .latin),
        .init(id: "tumba", name: "Tumba", category: .latin),
        .init(id: "bongo_high", name: "Bongo high", category: .latin),
        .init(id: "bongo_low", name: "Bongo low", category: .latin),
        .init(id: "cowbell", name: "Cowbell", category: .latin),
        .init(id: "guiro", name: "Güiro", category: .latin),
        .init(id: "claves", name: "Claves", category: .latin),
        .init(id: "808", name: "808", category: .electronic, source: .eightOhEight),
        .init(id: "sub_drop", name: "Sub drop", category: .electronic, source: .subDrop),
        .init(id: "boom", name: "Boom", category: .electronic, source: .boom(tom: "tom_floor")),
        .init(id: "reverse", name: "Reverse cymbal", category: .electronic, source: .reversed(cymbal: "crash")),
        .init(id: "impact", name: "Impact", category: .electronic),
    ]

    static func with(id: String) -> DrumSoundInfo? { all.first { $0.id == id } }
}

extension Settings.Kit {
    private static func kit(_ name: String, _ about: String, _ sounds: [String]) -> Settings.Kit {
        Settings.Kit(name: name, about: about, pads: sounds.map { Settings.Pad(sound: $0) })
    }

    /// The pads in the order of `Drums.notes`: 36 kick, 38 snare, 42 hi-hat, 43, 45 and 48 toms, 49 crash, 51 ride, 57 crash 2, 44 hi-hat pedal, 46 hi-hat pad while the pedal is up.
    static let presets: [Settings.Kit] = [
        kit("Domingo", "Acoustic worship kit for Sunday songs and ballads.",
            ["kick", "snare", "hat", "tom_low", "tom_mid", "crossstick", "crash", "ride", "tambourine", "hat_pedal", "hat_open"]),
        kit("Híbrido", "808, claps and booms for modern worship. The 808, the boom and the sub drop follow the key, and the reverse cymbal lasts one bar.",
            ["808", "clap_snare", "hat", "boom", "snap", "sub_drop", "crash", "reverse", "tambourine", "hat_pedal", "hat_open"]),
        kit("Alabanza", "Latin percussion for fast songs of praise.",
            ["kick_tight", "snare_dry", "cowbell", "conga_low", "conga_high", "bongo_high", "crash", "guiro", "shaker", "hat_pedal", "cowbell"]),
        kit("Acústico", "Cajón and hand percussion for acoustic sets.",
            ["cajon_bass", "cajon_slap", "shaker", "tumba", "conga_low", "crossstick", "splash", "ride_bell", "tambourine", "shaker", "shaker"]),
    ]
}

/// Loads the drum sounds from the files of the app and makes the kits. It keeps each sound that it loads, so a second use is fast.
actor DrumLibrary {
    private var cache: [String: DrumSound] = [:]
    private var cacheRate: Float = 0

    /// The kit of `settings` at `sampleRate`. Tuned sounds use the key of the song, and the reverse cymbal the tempo.
    func kit(_ settings: Settings.Kit, key: Int, tempo: Float, sampleRate: Float) -> DrumKit {
        if sampleRate != cacheRate {
            cache = [:]
            cacheRate = sampleRate
        }
        let pads = settings.pads.map { pad -> DrumSound? in
            guard let info = DrumSoundInfo.with(id: pad.sound) else { return nil }
            return sound(info, key: key, tempo: tempo, sampleRate: sampleRate)?.tuned(pad.tune)
        }
        return DrumKit(pads: pads)
    }

    private func sound(_ info: DrumSoundInfo, key: Int, tempo: Float, sampleRate: Float) -> DrumSound? {
        let frequency = DrumSound.bassFrequency(key: key)
        switch info.source {
        case .file: return file(info.id, sampleRate: sampleRate)
        case .eightOhEight: return DrumSound.eightOhEight(frequency: frequency, sampleRate: sampleRate)
        case .subDrop: return DrumSound.subDrop(frequency: frequency, sampleRate: sampleRate)
        case .boom(let tom): return file(tom, sampleRate: sampleRate).map { DrumSound.boom(tom: $0, frequency: frequency, sampleRate: sampleRate) }
        case .reversed(let cymbal): return file(cymbal, sampleRate: sampleRate).map { DrumSound.reversed($0, seconds: 240 / max(tempo, 40), sampleRate: sampleRate) }
        }
    }

    /// Reads the files `<id>_<layer>_<round robin>.wav` until a layer or a round robin is missing.
    private func file(_ id: String, sampleRate: Float) -> DrumSound? {
        if let sound = cache[id] { return sound }
        var layers: [[[Float]]] = []
        for layer in 1... {
            var hits: [[Float]] = []
            for turn in 1... {
                guard let url = Bundle.main.url(forResource: "\(id)_\(layer)_\(turn)", withExtension: "wav"),
                      let file = try? AVAudioFile(forReading: url),
                      let buffer = AVAudioPCMBuffer(pcmFormat: file.processingFormat, frameCapacity: AVAudioFrameCount(file.length)),
                      (try? file.read(into: buffer)) != nil, let channels = buffer.floatChannelData else { break }
                // The files are mono.
                let samples = Array(UnsafeBufferPointer(start: channels[0], count: Int(buffer.frameLength)))
                hits.append(DrumSound.resample(samples, from: Float(file.processingFormat.sampleRate), to: sampleRate))
            }
            if hits.isEmpty { break }
            layers.append(hits)
        }
        guard !layers.isEmpty else { return nil }
        let sound = DrumSound(layers: layers)
        cache[id] = sound
        return sound
    }
}
