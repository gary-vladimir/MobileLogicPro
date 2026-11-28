import Foundation

/// Moves a sung note to the nearest note of a key and scale.
public final class PitchCorrector {
    /// 0 for C up to 11 for B.
    public var key = 0
    public var scale = Scale.major
    /// Seconds to reach the target note. 0 gives the hard robotic effect, 0.03 sounds natural, larger values keep vibrato.
    public var retuneTime: Float = 0.03
    /// Detected MIDI note with fraction. 0 means no pitch.
    public private(set) var note: Float = 0
    /// Scale note the voice is moved to.
    public private(set) var target = 0

    private let sampleRate: Float
    private let detector: PitchDetector
    private let shifter: PitchShifter
    private var correction: Float = 0
    private var ratio: Float = 1
    private var period: Float = 0

    public init(sampleRate: Float) {
        self.sampleRate = sampleRate
        detector = PitchDetector(sampleRate: sampleRate)
        shifter = PitchShifter(sampleRate: sampleRate)
    }

    @inline(__always)
    public func process(_ x: Float) -> Float {
        if detector.push(x) { update() }
        return shifter.process(x, ratio: ratio, period: period)
    }

    private func update() {
        let frequency = detector.frequency
        guard frequency > 0 else {
            note = 0
            ratio = 1
            period = 0
            return
        }
        note = Tuning.note(frequency: frequency)
        var snapped = Int(Tuning.snap(note, key: key, scale: scale))
        // Stay on the current target near the midpoint between two notes. This prevents rapid switching.
        if snapped != target, Tuning.contains(target, key: key, scale: scale),
           abs(note - Float(target)) < abs(note - Float(snapped)) + 0.2 {
            snapped = target
        }
        target = snapped
        let blend = retuneTime > 0 ? 1 - expf(-detector.hopSeconds / retuneTime) : 1
        correction += (Float(target) - note - correction) * blend
        correction = min(max(correction, -2), 2)
        ratio = powf(2, correction / 12)
        period = sampleRate / frequency
    }
}
