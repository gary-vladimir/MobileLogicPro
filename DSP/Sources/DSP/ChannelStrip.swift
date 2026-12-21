import Foundation

/// Processing chain of one input: body, Mic enhance, pitch correction and harmony, EQ, compressor, drive, speaker cabinet, chorus, tremolo, delay, gain. The instrument decides which parts run.
///
/// The UI thread writes the public parameters and the audio thread reads them. Each parameter is one machine word, so a read never sees a partial write.
public final class ChannelStrip {
    public var instrument = Instrument.voice
    /// Index in the presets of the instrument.
    public var presetIndex = 0
    /// Linear gain, 1 is unity.
    public var gain: Float = 1
    public var muted = false
    /// false turns the strip off: the mixer does not run it, so it adds no sound and needs no processing time.
    public var enabled = true
    /// Amount of this strip sent to the reverb, 0 to 1.
    public var reverbSend: Float = 0.25
    /// false keeps this strip out of the loop: the loop does not record it.
    public var looped = true
    public var pitchCorrection = false
    /// Share of the microphone sound of an acoustic guitar, 0 to 1. At 0 the strip uses the cable signal alone.
    public var body: Float = 0
    /// Gives a karaoke microphone the tone of a studio microphone and removes most of its hiss. Only the voice has it.
    public var enhance = false
    /// true when Mic enhance runs. The input is then the karaoke microphone, which comes `MicProfile.delay` later than the other inputs.
    public var enhancing: Bool { enhance && instrument.hasEnhance }
    /// Amount of each effect, 0 to 1. 0 turns the effect off.
    public var drive: Float = 0
    public var chorus: Float = 0
    public var tremolo: Float = 0
    /// Level of the delay repeats relative to the input, 0 to 1. At 0 the delay takes no new input and the last repeats fade out.
    public var delay: Float = 0
    /// Index in `DelayPreset.all`.
    public var delayPreset = 0
    /// Tempo of the song in beats per minute. The delay presets that are set in beats follow it.
    public var tempo: Float = 120
    /// Runs only while the instrument is the voice.
    public let corrector: PitchCorrector
    /// Peak level after the strip, for the meter. It falls back to 0 over about 300 ms.
    public private(set) var level: Float = 0
    /// Number of input samples at full level since the start. A count that goes up means that the input of the interface clips: its GAIN knob is too high.
    public private(set) var clips = 0

    /// An interface that clips gives samples at 1 or just below it.
    private static let fullLevel: Float = 0.999
    private let sampleRate: Float
    private let levelDecay: Float
    private var appliedPreset = -1
    private var appliedInstrument = Instrument.voice
    private var cabinet = false
    private var cabinetHighPass = Biquad()
    private var cabinetLowPass = (Biquad(), Biquad())
    private var smoothedGain: Float = 0
    private let bodyUnit = Body()
    private let enhanceUnit: MicEnhance
    private var bodyAmount: Float = 0
    private var highPass = Biquad()
    private var lowShelf = Biquad()
    private var peak = Biquad()
    private var highShelf = Biquad()
    private var compressor = Compressor()
    private var driveUnit = Drive()
    private let chorusUnit: Chorus
    private var tremoloUnit = Tremolo()
    private let delayUnit: Delay
    private var driveAmount: Float = 0
    private var chorusAmount: Float = 0
    private var tremoloDepth: Float = 0
    private var delaySend: Float = 0
    private var delayMix: Float = 0
    private var appliedDelayPreset = -1
    private var appliedTempo: Float = 0
    /// Samples the delay keeps running after it is turned off: 20 seconds, enough for the longest repeats to fade out.
    private let delayTailLength: Int
    private var delayTail = 0

    public init(sampleRate: Float) {
        self.sampleRate = sampleRate
        levelDecay = expf(-1 / (0.3 * sampleRate))
        corrector = PitchCorrector(sampleRate: sampleRate)
        enhanceUnit = MicEnhance(sampleRate: sampleRate)
        chorusUnit = Chorus(sampleRate: sampleRate)
        delayUnit = Delay(sampleRate: sampleRate)
        delayTailLength = Int(20 * sampleRate)
        driveUnit.set(sampleRate: sampleRate)
        tremoloUnit.set(sampleRate: sampleRate)
        // A guitar speaker passes about 80 Hz to 5 kHz. Two low-pass filters in series give the steep fall above 5 kHz.
        cabinetHighPass.set(.highPass, frequency: 80, sampleRate: sampleRate)
        cabinetLowPass.0.set(.lowPass, frequency: 5000, sampleRate: sampleRate)
        cabinetLowPass.1.set(.lowPass, frequency: 5000, sampleRate: sampleRate)
    }

    @inline(__always)
    func process(_ input: Float) -> Float {
        if appliedPreset != presetIndex || appliedInstrument != instrument { applyPreset() }
        if abs(input) >= Self.fullLevel { clips &+= 1 }
        let body = instrument.hasBody ? self.body : 0
        // The amount moves to its new value over a few milliseconds, so the switch makes no click.
        bodyAmount = body > 0 || bodyAmount > 0.001 ? bodyAmount + (body - bodyAmount) * 0.002 : 0
        var x = bodyUnit.process(input, amount: bodyAmount)
        x = enhanceUnit.process(x, on: enhancing)
        if instrument.hasPitch, pitchCorrection || corrector.harmonySteps != 0 || corrector.fading {
            x = corrector.process(x, correct: pitchCorrection)
        } else {
            corrector.rest(x)
        }
        x = highShelf.process(peak.process(lowShelf.process(highPass.process(x))))
        x = effects(compressor.process(x))
        // Smoothing removes the stepping noise of a moving fader.
        smoothedGain += ((muted ? 0 : gain) - smoothedGain) * 0.002
        x *= smoothedGain
        level = max(abs(x), level * levelDecay)
        return x
    }

    /// Every amount moves to its new value over a few milliseconds, so a switch or a slider makes no click.
    @inline(__always)
    private func effects(_ input: Float) -> Float {
        var x = input
        // An effect that the instrument does not have stays off.
        let drive = instrument.hasDrive ? self.drive : 0
        let tremolo = instrument.hasTremolo ? self.tremolo : 0
        let chorus = instrument.hasEffects ? self.chorus : 0
        let delay = instrument.hasEffects ? self.delay : 0
        if drive > 0 || driveAmount > 0.001 {
            driveAmount += (drive - driveAmount) * 0.002
            // Below an amount of 0.05 the output fades to the clean signal.
            x += (driveUnit.process(x, amount: driveAmount) - x) * min(driveAmount * 20, 1)
        }
        if cabinet { x = cabinetLowPass.1.process(cabinetLowPass.0.process(cabinetHighPass.process(x))) }
        // The chorus always runs, so its delay line never holds old audio when it is turned on.
        chorusAmount += (chorus - chorusAmount) * 0.002
        x = chorusUnit.process(x, amount: chorusAmount)
        if tremolo > 0 || tremoloDepth > 0.001 {
            tremoloDepth += (tremolo - tremoloDepth) * 0.002
            x = tremoloUnit.process(x, depth: tremoloDepth)
        }
        if delay > 0 { delayTail = delayTailLength }
        if delayTail > 0 {
            delayTail -= 1
            if appliedDelayPreset != delayPreset || appliedTempo != tempo { applyDelayPreset() }
            if delay > 0 { delayMix += (delay - delayMix) * 0.002 }
            delaySend += ((delay > 0 ? 1 : 0) - delaySend) * 0.002
            x += delayUnit.process(x * delaySend) * delayMix
        }
        return x
    }

    private func applyPreset() {
        appliedPreset = presetIndex
        appliedInstrument = instrument
        let presets = appliedInstrument.presets
        let preset = presets[min(max(appliedPreset, 0), presets.count - 1)]
        cabinet = preset.cabinet
        highPass.set(.highPass, frequency: preset.highPass, sampleRate: sampleRate)
        lowShelf.set(.lowShelf, frequency: preset.lowShelf.frequency, gainDB: preset.lowShelf.gainDB, sampleRate: sampleRate)
        peak.set(.peak, frequency: preset.peak.frequency, gainDB: preset.peak.gainDB, q: 1, sampleRate: sampleRate)
        highShelf.set(.highShelf, frequency: preset.highShelf.frequency, gainDB: preset.highShelf.gainDB, sampleRate: sampleRate)
        compressor.set(thresholdDB: preset.compressor.thresholdDB, ratio: preset.compressor.ratio, makeupDB: preset.compressor.makeupDB, sampleRate: sampleRate)
    }

    private func applyDelayPreset() {
        appliedDelayPreset = delayPreset
        appliedTempo = tempo
        let preset = DelayPreset.all[min(max(appliedDelayPreset, 0), DelayPreset.all.count - 1)]
        delayUnit.time = preset.time(tempo: appliedTempo)
        delayUnit.feedback = preset.feedback
        delayUnit.tone = preset.tone
    }
}
