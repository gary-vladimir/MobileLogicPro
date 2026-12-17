import Foundation
import Testing
@testable import DSP

@Test func compressorReducesLoudSignalsOnly() {
    var compressor = Compressor()
    compressor.set(thresholdDB: -20, ratio: 4, makeupDB: 0, sampleRate: sampleRate)
    let quiet = sine(440, amplitude: 0.05)
    #expect(abs(dB(rms(quiet.map { compressor.process($0) }) / rms(quiet))) < 0.2)

    // A 0 dB peak is 20 dB over the threshold. Ratio 4 leaves 5 dB over, so the gain is -15 dB.
    let loud = sine(440, amplitude: 1)
    #expect(abs(dB(rms(loud.map { compressor.process($0) }) / rms(loud)) + 15) < 1.5)
}

@Test func limiterNeverExceedsCeiling() {
    var limiter = Limiter()
    limiter.set(sampleRate: sampleRate)
    for x in sine(440, amplitude: 3) {
        var left = x, right = -x
        limiter.process(&left, &right)
        #expect(abs(left) <= 0.8901 && abs(right) <= 0.8901)
    }
    #expect(limiter.gain < 0.5)
}

@Test func limiterLeavesQuietSignalUntouched() {
    var limiter = Limiter()
    limiter.set(sampleRate: sampleRate)
    var left: Float = 0.5, right: Float = -0.5
    limiter.process(&left, &right)
    #expect(left == 0.5 && right == -0.5)
}

/// A loud low note keeps its shape: the gain does not move inside a cycle. Each frequency has a whole number of cycles in the measured second, so the measurement of one harmonic does not see the fundamental.
@Test(arguments: [41, 82, 110] as [Float]) func limiterDoesNotDistortSustainedLowNote(frequency: Float) {
    var limiter = Limiter()
    limiter.set(sampleRate: sampleRate)
    let output = sine(frequency, seconds: 2, amplitude: 2).map { x -> Float in
        var left = x, right = x
        limiter.process(&left, &right)
        return left
    }
    var harmonics: Float = 0
    for multiple in 2...10 { harmonics += powf(amplitude(of: frequency * Float(multiple), in: output), 2) }
    #expect(sqrtf(harmonics) / amplitude(of: frequency, in: output) < 0.001)
}

@Test func limiterRecoversAfterLoudPassage() {
    var limiter = Limiter()
    limiter.set(sampleRate: sampleRate)
    for x in sine(440, seconds: 0.2, amplitude: 3) + [Float](repeating: 0, count: Int(sampleRate)) {
        var left = x, right = x
        limiter.process(&left, &right)
    }
    #expect(limiter.gain > 0.999)
}

@Test func reverbTailDecaysAndIsStereo() {
    let reverb = Reverb(sampleRate: sampleRate)
    var energy = [Float](repeating: 0, count: 4)
    var difference: Float = 0
    for n in 0..<Int(2 * sampleRate) {
        let (left, right) = reverb.process(n == 0 ? 1 : 0)
        #expect(left.isFinite && right.isFinite)
        energy[n / Int(sampleRate / 2)] += left * left
        difference += abs(left - right)
    }
    #expect(energy[0] > 0)
    #expect(energy[1] < energy[0] && energy[2] < energy[1] && energy[3] < energy[2])
    #expect(energy[3] < energy[0] * 0.01)
    #expect(difference > 0)
}
