import Foundation

let sampleRate: Float = 48000

func sine(_ frequency: Float, seconds: Float = 0.5, amplitude: Float = 0.5) -> [Float] {
    (0..<Int(seconds * sampleRate)).map { amplitude * sinf(2 * .pi * frequency * Float($0) / sampleRate) }
}

/// Harmonic-rich tone that approximates a sung or plucked note.
func voiceLike(_ frequency: Float, seconds: Float = 1, amplitude: Float = 0.3) -> [Float] {
    (0..<Int(seconds * sampleRate)).map { n in
        let t = Float(n) / sampleRate
        var y: Float = 0
        for h in 1...6 { y += sinf(2 * .pi * frequency * Float(h) * t) / Float(h) }
        return amplitude * y
    }
}

/// RMS of the second half of the signal, after the filter transient.
func rms(_ x: [Float]) -> Float {
    let tail = x[(x.count / 2)...]
    return sqrtf(tail.reduce(0) { $0 + $1 * $1 } / Float(tail.count))
}

func dB(_ ratio: Float) -> Float { 20 * log10f(ratio) }

/// Amplitude of one frequency in the second half of the signal.
func amplitude(of frequency: Float, in x: [Float]) -> Float {
    let tail = Array(x[(x.count / 2)...])
    var re: Float = 0, im: Float = 0
    for (n, sample) in tail.enumerated() {
        let phase = 2 * Float.pi * frequency * Float(n) / sampleRate
        re += sample * cosf(phase)
        im += sample * sinf(phase)
    }
    return 2 * sqrtf(re * re + im * im) / Float(tail.count)
}

/// A plucked note: a tone with a sudden start that fades out.
func pluck(_ frequency: Float = 196, seconds: Float = 0.45, amplitude: Float = 0.3) -> [Float] {
    (0..<Int(seconds * sampleRate)).map { n in
        let t = Float(n) / sampleRate
        var y: Float = 0
        for h in 1...8 { y += cosf(2 * .pi * frequency * Float(h) * t) / Float(h) }
        return amplitude * y * expf(-t / 0.12) / 2.7
    }
}

/// Silence with one copy of `note` at each frame of `starts`.
func track(frames: Int, notes starts: [Int], note: [Float] = pluck()) -> [Float] {
    var result = [Float](repeating: 0, count: frames)
    for start in starts {
        for (index, sample) in note.enumerated() where start + index < frames { result[start + index] += sample }
    }
    return result
}

/// Noise with a fixed sequence, so a test gives the same result each time.
func noise(frames: Int, amplitude: Float) -> [Float] {
    var seed: UInt32 = 12345
    return (0..<frames).map { _ in
        seed = seed &* 1664525 &+ 1013904223
        return amplitude * (Float(seed >> 8) / Float(1 << 23) - 1)
    }
}
