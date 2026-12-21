import Foundation

/// Moves a sung note to the nearest note of a key and scale, and can add a harmony voice in the same key and scale.
public final class PitchCorrector {
    /// 0 for C up to 11 for B.
    public var key = 0
    public var scale = Scale.major
    /// true corrects to the nearest of all 12 notes, for a song that changes key. The harmony voice still uses `key` and `scale`.
    public var noKey = false
    /// Share of the distance to the target note that the voice moves, 0 to 1.
    public var strength: Float = 1
    /// Seconds to reach the target note. 0 gives the hard robotic effect, 0.03 sounds natural, larger values keep vibrato.
    public var retuneTime: Float = 0.03
    /// Scale notes from the sung note to the harmony voice: 2 is a third above, -2 is a third below, 4 is a fifth above. 0 turns the harmony voice off. With a scale that does not have 7 notes, the harmony voice uses the major scale or the minor scale.
    public var harmonySteps = 0
    /// Level of the harmony voice relative to the sung voice, 0 to 1.
    public var harmonyLevel: Float = 0.5
    /// Detected MIDI note with fraction. 0 means no pitch.
    public private(set) var note: Float = 0
    /// Scale note the voice is moved to.
    public private(set) var target = 0

    private let sampleRate: Float
    private let detector: PitchDetector
    private let shifter: PitchShifter
    private let harmonyShifter: PitchShifter
    private var correction: Float = 0
    /// Share of the corrected voice in the output, 0 to 1.
    private var correctGain: Float = 0
    private var ratio: Float = 1
    private var period: Float = 0
    private var harmonyShift: Float = 0
    private var harmonyRatio: Float = 1
    private var harmonyGain: Float = 0

    public init(sampleRate: Float) {
        self.sampleRate = sampleRate
        detector = PitchDetector(sampleRate: sampleRate)
        shifter = PitchShifter(sampleRate: sampleRate)
        harmonyShifter = PitchShifter(sampleRate: sampleRate)
    }

    /// true while the corrected voice or the harmony voice still fades out after its switch went off.
    var fading: Bool { correctGain > 0.0001 || harmonyGain > 0.0001 }

    /// `correct` false leaves the sung voice unchanged. Pitch detection and the harmony voice still work. The corrected voice and the harmony voice fade in and out over a few milliseconds, so a switch makes no click.
    @inline(__always)
    public func process(_ x: Float, correct: Bool = true) -> Float {
        if detector.push(x) { update() }
        var y = x
        if correct || correctGain > 0.0001 {
            correctGain += ((correct ? 1 : 0) - correctGain) * 0.002
            y += (shifter.process(x, ratio: ratio, period: period) - x) * correctGain
        } else {
            shifter.rest(x)
        }
        if harmonySteps != 0 || harmonyGain > 0.0001 {
            // The shifter needs the period of the voice, so the harmony voice is silent when the input has no pitch.
            let voiced = harmonySteps != 0 && period > 0
            harmonyGain += ((voiced ? harmonyLevel : 0) - harmonyGain) * 0.002
            y += harmonyGain * harmonyShifter.process(x, ratio: period > 0 ? harmonyRatio : 1, period: period)
        } else {
            harmonyShifter.rest(x)
        }
        return y
    }

    /// Takes one sample while pitch correction and harmony are off. The delay lines of both voices take the sample, so they hold no old audio when a switch goes on.
    @inline(__always)
    func rest(_ x: Float) {
        shifter.rest(x)
        harmonyShifter.rest(x)
        ratio = 1
        period = 0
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
        let allowed = noKey ? .chromatic : scale
        var snapped = Int(Tuning.snap(note, key: key, scale: allowed))
        // Stay on the current target near the midpoint between two notes. This prevents rapid switching.
        if snapped != target, Tuning.contains(target, key: key, scale: allowed),
           abs(note - Float(target)) < abs(note - Float(snapped)) + 0.2 {
            snapped = target
        }
        target = snapped
        let blend = retuneTime > 0 ? 1 - expf(-detector.hopSeconds / retuneTime) : 1
        correction += (Float(target) - note - correction) * blend
        correction = min(max(correction, -6), 6)
        ratio = powf(2, correction * strength / 12)
        period = sampleRate / frequency
        if harmonySteps != 0 {
            let harmonyNote = Tuning.step(target, by: harmonySteps, key: key, scale: scale.harmony)
            harmonyShift += (Float(harmonyNote) - note - harmonyShift) * blend
            harmonyRatio = powf(2, harmonyShift / 12)
        }
    }
}
