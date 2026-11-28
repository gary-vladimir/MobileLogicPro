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
