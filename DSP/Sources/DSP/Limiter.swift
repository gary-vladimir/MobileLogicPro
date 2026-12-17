import Foundation

/// Keeps the stereo output below the ceiling to protect the speaker. The gain drops instantly, stays while the mix stays loud and recovers slowly.
///
/// The gain follows the highest peak of the last 30 ms to 60 ms, not the level of each sample. Without this hold, the gain recovers between two peaks of a low note and each peak lowers it again: the wave of a loud bass note gets a flat top in every cycle, which sounds distorted.
public struct Limiter {
    let ceiling: Float = 0.89
    var release: Float = 0
    /// Frames of one hold window: one cycle of the lowest note of a bass, 33 Hz.
    var window = 1
    var frame = 0
    /// The highest peak of the window that runs and of the window before it.
    var current: Float = 0
    var previous: Float = 0
    /// Current gain, 1 when the limiter is idle.
    public private(set) var gain: Float = 1

    public init() {}

    public mutating func set(sampleRate: Float) {
        release = 1 - expf(-1 / (0.100 * sampleRate))
        window = max(1, Int(0.030 * sampleRate))
    }

    @inline(__always)
    public mutating func process(_ left: inout Float, _ right: inout Float) {
        let peak = max(abs(left), abs(right))
        if peak > current { current = peak }
        frame += 1
        if frame >= window {
            frame = 0
            previous = current
            current = 0
        }
        let held = max(peak, max(current, previous))
        let target = held > ceiling ? ceiling / held : 1
        gain = target < gain ? target : gain + (target - gain) * release
        left *= gain
        right *= gain
    }
}
