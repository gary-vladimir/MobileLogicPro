import Foundation

/// Keeps the stereo output below the ceiling to protect the speaker. The gain drops instantly and recovers slowly.
public struct Limiter {
    let ceiling: Float = 0.89
    var release: Float = 0
    /// Current gain, 1 when the limiter is idle.
    public private(set) var gain: Float = 1

    public init() {}

    public mutating func set(sampleRate: Float) {
        release = 1 - expf(-1 / (0.100 * sampleRate))
    }

    @inline(__always)
    public mutating func process(_ left: inout Float, _ right: inout Float) {
        let peak = max(abs(left), abs(right))
        let target = peak > ceiling ? ceiling / peak : 1
        gain = target < gain ? target : gain + (target - gain) * release
        left *= gain
        right *= gain
    }
}
