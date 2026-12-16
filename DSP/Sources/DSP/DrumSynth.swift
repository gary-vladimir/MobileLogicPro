import Foundation

/// Sounds that the app makes itself, and the conversion of the sample rate.
extension DrumSound {
    /// A sine that falls from `start` Hz to `end` Hz.
    private static func sweep(start: Float, end: Float, time: Float, decay: Float, seconds: Float, sampleRate: Float) -> [Float] {
        var phase: Float = 0
        return (0..<Int(seconds * sampleRate)).map { i in
            let t = Float(i) / sampleRate
            phase += 2 * .pi * (end + (start - end) * expf(-t / time)) / sampleRate
            return sinf(phase) * expf(-t / decay)
        }
    }

    private static func normalized(_ sound: [Float], peak: Float) -> [Float] {
        let scale = peak / max(sound.map(abs).max() ?? 1, 1e-6)
        return sound.map { $0 * scale }
    }

    /// Frequency of the note `key` (0 is C, 11 is B) in the lowest octave of a bass, C1 to B1: 32.7 Hz to 61.7 Hz.
    public static func bassFrequency(key: Int) -> Float {
        32.703 * powf(2, Float(key % 12) / 12)
    }

    /// The long, tuned bass drum of the Roland TR-808, at `frequency`. The start is louder and higher, and a little saturation adds harmonics that small speakers can play.
    public static func eightOhEight(frequency: Float, sampleRate: Float) -> DrumSound {
        let body = sweep(start: frequency * 3, end: frequency, time: 0.02, decay: 0.7, seconds: 2, sampleRate: sampleRate)
        let sound = body.enumerated().map { i, x in tanhf(1.8 * x) * min(1, Float(2 * sampleRate - Float(i)) / (0.3 * sampleRate)) }
        return DrumSound(layers: [[normalized(sound, peak: 0.9)]])
    }

    /// A tuned sine that falls one octave in 1.5 seconds, under the end of a phrase.
    public static func subDrop(frequency: Float, sampleRate: Float) -> DrumSound {
        var phase: Float = 0
        let seconds: Float = 2.5
        let sound = (0..<Int(seconds * sampleRate)).map { i in
            let t = Float(i) / sampleRate
            phase += 2 * .pi * frequency * 2 * powf(0.5, min(t / 1.5, 1)) / sampleRate
            let envelope = min(t / 0.01, 1) * max(0, 1 - t / seconds)
            return tanhf(1.5 * sinf(phase)) * envelope
        }
        return DrumSound(layers: [[normalized(sound, peak: 0.85)]])
    }

    /// `tom` with a tuned sine under it, for a large cinematic hit.
    public static func boom(tom: DrumSound, frequency: Float, sampleRate: Float) -> DrumSound {
        let sub = sweep(start: frequency * 2, end: frequency, time: 0.05, decay: 0.9, seconds: 3, sampleRate: sampleRate)
        let loudest = tom.layers.flatMap { $0 }.map { $0.map(abs).max() ?? 0 }.max() ?? 1
        return DrumSound(layers: tom.layers.map { layer in
            layer.map { hit in
                let level = (hit.map(abs).max() ?? 0) / max(loudest, 1e-6)
                var out = hit + [Float](repeating: 0, count: max(sub.count - hit.count, 0))
                for i in sub.indices { out[i] += sub[i] * 0.7 * level }
                return out
            }
        })
    }

    /// The loudest hit of `cymbal` played backwards, cut to `seconds`, so it rises to its loudest point at the end. With `seconds` of one bar, a hit on beat 1 rises into the next bar.
    public static func reversed(_ cymbal: DrumSound, seconds: Float, sampleRate: Float) -> DrumSound {
        guard let hit = cymbal.layers.last?.first else { return DrumSound(layers: []) }
        let backwards = Array(hit.reversed().suffix(Int(seconds * sampleRate)))
        let fade = Float(max(backwards.count, 1))
        return DrumSound(layers: [[backwards.enumerated().map { i, x in x * min(1, Float(i) / (0.2 * fade)) }]])
    }

    /// Sounds made from sine waves and noise, for a pad without a recorded sound.
    public static func placeholder(note: UInt8, sampleRate: Float) -> DrumSound {
        var seed: UInt32 = UInt32(note) &* 2_654_435_761
        func noise() -> Float {
            seed = seed &* 1_664_525 &+ 1_013_904_223
            return Float(seed >> 8) / Float(1 << 23) - 1
        }
        func make(seconds: Float, _ sample: (Float) -> Float) -> [Float] {
            (0..<Int(seconds * sampleRate)).map { sample(Float($0) / sampleRate) }
        }
        func drum(start: Float, end: Float, decay: Float, seconds: Float) -> [Float] {
            sweep(start: start, end: end, time: 0.04, decay: decay, seconds: seconds, sampleRate: sampleRate)
        }
        func filteredNoise(highPass: Float, decay: Float, seconds: Float) -> [Float] {
            var filter = Biquad()
            filter.set(.highPass, frequency: highPass, sampleRate: sampleRate)
            return make(seconds: seconds) { t in filter.process(noise()) * expf(-t / decay) }
        }
        func mix(_ a: [Float], _ b: [Float], _ gainB: Float) -> [Float] {
            var out = a + [Float](repeating: 0, count: max(b.count - a.count, 0))
            for i in b.indices { out[i] += b[i] * gainB }
            return out
        }
        let sound: [Float]
        let peak: Float
        switch note {
        case 36: sound = drum(start: 160, end: 50, decay: 0.25, seconds: 0.8); peak = 1
        case 38: sound = mix(drum(start: 300, end: 185, decay: 0.07, seconds: 0.4), filteredNoise(highPass: 1500, decay: 0.12, seconds: 0.6), 0.6); peak = 0.9
        case 42, 44: sound = filteredNoise(highPass: 7000, decay: 0.03, seconds: 0.2); peak = 0.5
        case 43: sound = drum(start: 130, end: 85, decay: 0.35, seconds: 1.2); peak = 0.9
        case 45: sound = drum(start: 170, end: 110, decay: 0.3, seconds: 1.0); peak = 0.9
        case 48: sound = drum(start: 220, end: 150, decay: 0.25, seconds: 0.9); peak = 0.9
        case 46: sound = filteredNoise(highPass: 7000, decay: 0.3, seconds: 1.2); peak = 0.5
        case 49, 57: sound = filteredNoise(highPass: 4000, decay: 0.6, seconds: 2.5); peak = 0.6
        default: sound = filteredNoise(highPass: 6000, decay: 0.4, seconds: 1.5); peak = 0.5
        }
        return DrumSound(layers: [[normalized(sound, peak: peak)]])
    }

    /// Converts a sound from `from` Hz to `to` Hz by linear interpolation.
    public static func resample(_ sound: [Float], from: Float, to: Float) -> [Float] {
        guard from != to, sound.count > 1 else { return sound }
        let step = from / to
        let count = Int(Float(sound.count - 1) / step) + 1
        return (0..<count).map { i in
            let x = Float(i) * step
            let j = min(Int(x), sound.count - 2)
            let t = x - Float(j)
            return sound[j] * (1 - t) + sound[j + 1] * t
        }
    }
}
