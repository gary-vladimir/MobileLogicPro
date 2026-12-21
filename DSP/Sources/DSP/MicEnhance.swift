import Foundation

/// Makes a karaoke microphone sound like a studio microphone and removes most of its hiss. `MicProfile` holds the measurements of one karaoke microphone and one studio microphone. It adds no latency.
///
/// 21 bands of a third octave, from 125 Hz to 12.7 kHz, do two things at the same time:
/// - Each band has a fixed gain, so the karaoke microphone gets the tone of the studio microphone.
/// - Each band compares its level with the level of the hiss in the band. A band that holds little more than hiss gets quieter, by at most `MicProfile.floor` dB. So the hiss goes away in the pauses, and only the bands where the singer sings open.
///
/// The karaoke microphone gives hiss alone above 13 kHz, so its level above `MicProfile.hissFrequency` gives the level of the hiss in each band, also while the singer sings. Below 100 Hz and above 12 kHz the microphone gives no voice, so two filters remove these ranges.
public final class MicEnhance {
    private struct Band {
        let frequency: Float
        /// Fixed gain in dB that gives the band the tone of the studio microphone.
        let tone: Float
        /// Power of the hiss in the band, relative to the power of the hiss above `MicProfile.hissFrequency`.
        let hiss: Float
        let levelStep: Float
        /// Two band-pass filters that measure the level of the band.
        var detector = (Biquad(), Biquad())
        /// The peak filter that gives the band its gain, and the filter that it glides to.
        var filter = Biquad()
        var target = Biquad()
        /// Power of the input in the band.
        var level: Float = 0
        /// Gain of the noise reduction in dB, 0 or less.
        var reduction: Float = 0
    }

    /// Frames between two updates of the gains of the bands.
    private static let interval = 32
    private let count = MicProfile.frequencies.count
    private let sampleRate: Float
    private let bands: UnsafeMutablePointer<Band>
    private var highPass = (Biquad(), Biquad())
    private var lowPass = (Biquad(), Biquad(), Biquad(), Biquad())
    private var hissFilter = (Biquad(), Biquad())
    /// Power of the input above `MicProfile.hissFrequency`.
    private var hiss: Float = 0
    private let hissStep: Float
    private let attackStep: Float
    private let releaseStep: Float
    /// The share of the way to its target that a filter moves in one frame: most of the way in one update interval.
    private let glideStep = 1 - expf(-4 / Float(MicEnhance.interval))
    private var frame = 0
    private var amount: Float = 0

    public init(sampleRate: Float) {
        self.sampleRate = sampleRate
        bands = .allocate(capacity: count)
        for i in 0..<count {
            let frequency = MicProfile.frequencies[i]
            var band = Band(frequency: frequency, tone: MicProfile.gains[i], hiss: MicProfile.hiss[i], levelStep: 1 - expf(-1 / (MicProfile.envelopeTimes[i] * sampleRate)))
            band.detector.0.set(.bandPass, frequency: frequency, q: MicProfile.q, sampleRate: sampleRate)
            band.detector.1 = band.detector.0
            band.filter.set(.peak, frequency: frequency, gainDB: band.tone, q: MicProfile.q, sampleRate: sampleRate)
            band.target = band.filter
            (bands + i).initialize(to: band)
        }
        // Butterworth filters: order 4 for the high-pass filters, order 8 for the low-pass filter.
        highPass.0.set(.highPass, frequency: MicProfile.highPass, q: 0.5412, sampleRate: sampleRate)
        highPass.1.set(.highPass, frequency: MicProfile.highPass, q: 1.3066, sampleRate: sampleRate)
        lowPass.0.set(.lowPass, frequency: MicProfile.lowPass, q: 0.5098, sampleRate: sampleRate)
        lowPass.1.set(.lowPass, frequency: MicProfile.lowPass, q: 0.6013, sampleRate: sampleRate)
        lowPass.2.set(.lowPass, frequency: MicProfile.lowPass, q: 0.9000, sampleRate: sampleRate)
        lowPass.3.set(.lowPass, frequency: MicProfile.lowPass, q: 2.5629, sampleRate: sampleRate)
        hissFilter.0.set(.highPass, frequency: MicProfile.hissFrequency, q: 0.5412, sampleRate: sampleRate)
        hissFilter.1.set(.highPass, frequency: MicProfile.hissFrequency, q: 1.3066, sampleRate: sampleRate)
        hissStep = 1 - expf(-1 / (MicProfile.hissTime * sampleRate))
        attackStep = 1 - expf(-Float(Self.interval) / (MicProfile.attack * sampleRate))
        releaseStep = 1 - expf(-Float(Self.interval) / (MicProfile.release * sampleRate))
    }

    deinit {
        bands.deinitialize(count: count)
        bands.deallocate()
    }

    /// `on` switches Mic enhance. The output moves to the new sound over a few milliseconds, so the switch makes no click.
    @inline(__always)
    public func process(_ x: Float, on: Bool) -> Float {
        // The level of the hiss is always measured, so it is correct at the moment the switch turns on.
        let high = hissFilter.1.process(hissFilter.0.process(x))
        hiss += (high * high - hiss) * hissStep
        amount = on || amount > 0.001 ? amount + ((on ? 1 : 0) - amount) * 0.002 : 0
        guard amount > 0 else { return x }
        for i in 0..<count {
            let y = bands[i].detector.1.process(bands[i].detector.0.process(x))
            bands[i].level += (y * y - bands[i].level) * bands[i].levelStep
        }
        frame += 1
        if frame == Self.interval {
            frame = 0
            updateGains()
        }
        var y = highPass.1.process(highPass.0.process(x))
        y = lowPass.3.process(lowPass.2.process(lowPass.1.process(lowPass.0.process(y))))
        for i in 0..<count {
            bands[i].filter.glide(to: bands[i].target, step: glideStep)
            y = bands[i].filter.process(y)
        }
        return x + (y * MicProfile.outputGain - x) * amount
    }

    private func updateGains() {
        for i in 0..<count {
            let noise = max(bands[i].hiss * hiss, 1e-20)
            let signalToNoise = 10 * log10f(bands[i].level / noise + 1e-12)
            let target = min(0, max(MicProfile.floor, MicProfile.slope * (signalToNoise - MicProfile.threshold)))
            bands[i].reduction += (target - bands[i].reduction) * (target > bands[i].reduction ? attackStep : releaseStep)
            bands[i].target.set(.peak, frequency: bands[i].frequency, gainDB: bands[i].tone + bands[i].reduction, q: MicProfile.q, sampleRate: sampleRate)
        }
    }
}
