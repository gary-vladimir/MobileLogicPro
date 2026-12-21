import Foundation

/// Second-order filter. Coefficients follow the Audio EQ Cookbook by Robert Bristow-Johnson.
public struct Biquad {
    /// `bandPass` has a gain of 0 dB at its center frequency.
    public enum Kind { case highPass, lowPass, bandPass, lowShelf, peak, highShelf }

    var b0: Float = 1, b1: Float = 0, b2: Float = 0, a1: Float = 0, a2: Float = 0
    var z1: Float = 0, z2: Float = 0

    public init() {}

    public mutating func set(_ kind: Kind, frequency: Float, gainDB: Float = 0, q: Float = 0.707, sampleRate: Float) {
        let a = powf(10, gainDB / 40)
        let w = 2 * Float.pi * frequency / sampleRate
        let cosW = cosf(w), sinW = sinf(w)
        let alpha = sinW / (2 * q)
        let n0: Float, n1: Float, n2: Float, d0: Float, d1: Float, d2: Float
        switch kind {
        case .highPass:
            n0 = (1 + cosW) / 2; n1 = -(1 + cosW); n2 = (1 + cosW) / 2
            d0 = 1 + alpha; d1 = -2 * cosW; d2 = 1 - alpha
        case .lowPass:
            n0 = (1 - cosW) / 2; n1 = 1 - cosW; n2 = (1 - cosW) / 2
            d0 = 1 + alpha; d1 = -2 * cosW; d2 = 1 - alpha
        case .bandPass:
            n0 = alpha; n1 = 0; n2 = -alpha
            d0 = 1 + alpha; d1 = -2 * cosW; d2 = 1 - alpha
        case .peak:
            n0 = 1 + alpha * a; n1 = -2 * cosW; n2 = 1 - alpha * a
            d0 = 1 + alpha / a; d1 = -2 * cosW; d2 = 1 - alpha / a
        case .lowShelf:
            let s = 2 * sqrtf(a) * alpha
            n0 = a * ((a + 1) - (a - 1) * cosW + s); n1 = 2 * a * ((a - 1) - (a + 1) * cosW); n2 = a * ((a + 1) - (a - 1) * cosW - s)
            d0 = (a + 1) + (a - 1) * cosW + s; d1 = -2 * ((a - 1) + (a + 1) * cosW); d2 = (a + 1) + (a - 1) * cosW - s
        case .highShelf:
            let s = 2 * sqrtf(a) * alpha
            n0 = a * ((a + 1) + (a - 1) * cosW + s); n1 = -2 * a * ((a - 1) + (a + 1) * cosW); n2 = a * ((a + 1) + (a - 1) * cosW - s)
            d0 = (a + 1) - (a - 1) * cosW + s; d1 = 2 * ((a - 1) - (a + 1) * cosW); d2 = (a + 1) - (a - 1) * cosW - s
        }
        b0 = n0 / d0; b1 = n1 / d0; b2 = n2 / d0; a1 = d1 / d0; a2 = d2 / d0
    }

    /// Moves the coefficients a share `step` toward the coefficients of `target`. A filter that changes its coefficients at once makes a click when a loud signal goes through it. Every filter between two stable filters is stable.
    @inline(__always)
    mutating func glide(to target: Biquad, step: Float) {
        b0 += (target.b0 - b0) * step
        b1 += (target.b1 - b1) * step
        b2 += (target.b2 - b2) * step
        a1 += (target.a1 - a1) * step
        a2 += (target.a2 - a2) * step
    }

    @inline(__always)
    public mutating func process(_ x: Float) -> Float {
        let y = b0 * x + z1
        z1 = b1 * x - a1 * y + z2
        z2 = b2 * x - a2 * y
        return y
    }
}
