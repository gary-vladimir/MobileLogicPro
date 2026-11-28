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

@Test func reverbTailDecaysAndIsStereo() {
    let reverb = Reverb()
    reverb.prepare(sampleRate: sampleRate)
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
