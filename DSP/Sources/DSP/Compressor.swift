import Foundation

/// Reduces the level of loud passages. Signals above the threshold rise only `1 / ratio` dB per input dB.
public struct Compressor {
    var thresholdDB: Float = 0
    var slope: Float = 0
    var makeup: Float = 1
    var attack: Float = 0
    var release: Float = 0
    var envelope: Float = 0

    public init() {}

    public mutating func set(thresholdDB: Float, ratio: Float, makeupDB: Float, sampleRate: Float) {
        self.thresholdDB = thresholdDB
        slope = 1 - 1 / ratio
        makeup = powf(10, makeupDB / 20)
        attack = expf(-1 / (0.005 * sampleRate))
        release = expf(-1 / (0.120 * sampleRate))
    }

    @inline(__always)
    public mutating func process(_ x: Float) -> Float {
        let level = abs(x)
        let coefficient = level > envelope ? attack : release
        envelope = level + coefficient * (envelope - level)
        let over = 20 * log10f(max(envelope, 1e-6)) - thresholdDB
        return over > 0 ? x * makeup * powf(10, -over * slope / 20) : x * makeup
    }
}
