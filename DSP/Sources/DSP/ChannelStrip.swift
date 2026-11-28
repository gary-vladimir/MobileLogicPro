import Foundation

/// Processing chain of one input: pitch correction (voice only), EQ, compressor, gain.
///
/// The UI thread writes the public parameters and the audio thread reads them. Each parameter is one machine word, so a read never sees a partial write.
public final class ChannelStrip {
    public let presets: [Preset]
    public var presetIndex = 0
    /// Linear gain, 1 is unity.
    public var gain: Float = 1
    public var muted = false
    /// Amount of this strip sent to the reverb, 0 to 1.
    public var reverbSend: Float = 0.25
    public var pitchCorrection = false
    /// Present on the voice strip only.
    public let corrector: PitchCorrector?
    /// Peak level after the strip, for the meter. It falls back to 0 over about 300 ms.
    public private(set) var level: Float = 0

    private let sampleRate: Float
    private let levelDecay: Float
    private var appliedPreset = -1
    private var smoothedGain: Float = 0
    private var highPass = Biquad()
    private var lowShelf = Biquad()
    private var peak = Biquad()
    private var highShelf = Biquad()
    private var compressor = Compressor()

    public init(presets: [Preset], sampleRate: Float, pitchCorrector: Bool) {
        self.presets = presets
        self.sampleRate = sampleRate
        levelDecay = expf(-1 / (0.3 * sampleRate))
        corrector = pitchCorrector ? PitchCorrector(sampleRate: sampleRate) : nil
    }

    @inline(__always)
    func process(_ input: Float) -> Float {
        if appliedPreset != presetIndex { applyPreset() }
        var x = input
        if pitchCorrection, let corrector { x = corrector.process(x) }
        x = highShelf.process(peak.process(lowShelf.process(highPass.process(x))))
        x = compressor.process(x)
        // Smoothing removes the stepping noise of a moving fader.
        smoothedGain += ((muted ? 0 : gain) - smoothedGain) * 0.002
        x *= smoothedGain
        level = max(abs(x), level * levelDecay)
        return x
    }

    private func applyPreset() {
        appliedPreset = presetIndex
        let preset = presets[min(max(appliedPreset, 0), presets.count - 1)]
        highPass.set(.highPass, frequency: preset.highPass, sampleRate: sampleRate)
        lowShelf.set(.lowShelf, frequency: preset.lowShelf.frequency, gainDB: preset.lowShelf.gainDB, sampleRate: sampleRate)
        peak.set(.peak, frequency: preset.peak.frequency, gainDB: preset.peak.gainDB, q: 1, sampleRate: sampleRate)
        highShelf.set(.highShelf, frequency: preset.highShelf.frequency, gainDB: preset.highShelf.gainDB, sampleRate: sampleRate)
        compressor.set(thresholdDB: preset.compressor.thresholdDB, ratio: preset.compressor.ratio, makeupDB: preset.compressor.makeupDB, sampleRate: sampleRate)
    }
}
