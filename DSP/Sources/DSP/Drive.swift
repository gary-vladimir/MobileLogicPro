import Foundation

/// Overdrive effect: soft clipping, like an amplifier that is turned up too far. A low-pass filter after the clipping removes harsh high frequencies.
public struct Drive {
    private var coefficient: Float = 1
    private var lowPass: Float = 0

    public init() {}

    public mutating func set(sampleRate: Float) { coefficient = 1 - expf(-2 * .pi * 5000 / sampleRate) }

    /// `amount` is 0 to 1. It sets the gain before the clipping, from 6 dB to 34 dB.
    @inline(__always)
    public mutating func process(_ x: Float, amount: Float) -> Float {
        let gain = 2 + 48 * amount
        // The division by the square root of the gain keeps the loudness about constant.
        lowPass += (tanhf(x * gain) / gain.squareRoot() - lowPass) * coefficient
        return lowPass
    }
}
