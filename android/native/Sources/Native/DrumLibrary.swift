import CAndroid
import DSP

/// Loads the drum sounds from the files in the app and makes the kits. It keeps each sound that it loads, so a second use is fast. Only one thread uses it.
final class DrumLibrary {
    private var cache: [String: DrumSound] = [:]
    private let sampleRate: Float = 48000

    /// `sounds` has one text for each pad: the sound and the tuning in semitones, for example "snare:-1.5". Tuned sounds use the key of the song, and the reverse cymbal the tempo.
    func kit(_ sounds: [Substring], key: Int, tempo: Float, assets: OpaquePointer) -> DrumKit {
        DrumKit(pads: sounds.map { pad in
            let parts = pad.split(separator: ":")
            guard parts.count == 2, let tune = Float(parts[1]) else { return nil }
            return sound(String(parts[0]), key: key, tempo: tempo, assets: assets)?.tuned(tune)
        })
    }

    private func sound(_ id: String, key: Int, tempo: Float, assets: OpaquePointer) -> DrumSound? {
        let frequency = DrumSound.bassFrequency(key: key)
        switch id {
        case "808": return .eightOhEight(frequency: frequency, sampleRate: sampleRate)
        case "sub_drop": return .subDrop(frequency: frequency, sampleRate: sampleRate)
        case "boom": return file("tom_floor", assets).map { .boom(tom: $0, frequency: frequency, sampleRate: sampleRate) }
        case "reverse": return file("crash", assets).map { .reversed($0, seconds: 240 / max(tempo, 40), sampleRate: sampleRate) }
        default: return file(id, assets)
        }
    }

    /// Reads the files `<id>_<layer>_<round robin>.wav` until a layer or a round robin is missing.
    private func file(_ id: String, _ assets: OpaquePointer) -> DrumSound? {
        if let sound = cache[id] { return sound }
        var layers: [[[Float]]] = []
        for layer in 1... {
            var hits: [[Float]] = []
            for turn in 1... {
                guard let samples = read("\(id)_\(layer)_\(turn).wav", assets) else { break }
                hits.append(samples)
            }
            if hits.isEmpty { break }
            layers.append(hits)
        }
        guard !layers.isEmpty else { return nil }
        let sound = DrumSound(layers: layers)
        cache[id] = sound
        return sound
    }

    /// The samples of a WAV file. The files are mono, with 16 bits.
    private func read(_ name: String, _ assets: OpaquePointer) -> [Float]? {
        guard let asset = AAssetManager_open(assets, name, Int32(AASSET_MODE_BUFFER)) else { return nil }
        defer { AAsset_close(asset) }
        let size = Int(AAsset_getLength(asset))
        guard let data = AAsset_getBuffer(asset) else { return nil }
        // After the first 12 bytes come the chunks: a name of 4 bytes, the size and the contents.
        var position = 12
        var rate: Float = sampleRate
        while position + 8 <= size {
            let length = Int(data.loadUnaligned(fromByteOffset: position + 4, as: UInt32.self))
            let name = data.loadUnaligned(fromByteOffset: position, as: UInt32.self)
            let contents = position + 8
            if name == 0x2074_6D66, contents + 8 <= size { // "fmt "
                rate = Float(data.loadUnaligned(fromByteOffset: contents + 4, as: UInt32.self))
            } else if name == 0x6174_6164 { // "data"
                let count = min(length, size - contents) / 2
                let samples = (0..<count).map { Float(data.loadUnaligned(fromByteOffset: contents + 2 * $0, as: Int16.self)) / 32768 }
                return DrumSound.resample(samples, from: rate, to: sampleRate)
            }
            position = contents + length + length % 2
        }
        return nil
    }
}
