import Testing
@testable import DSP

private func gainDB(_ kind: Biquad.Kind, at frequency: Float, cutoff: Float, gain: Float = 0) -> Float {
    var filter = Biquad()
    filter.set(kind, frequency: cutoff, gainDB: gain, sampleRate: sampleRate)
    let input = sine(frequency)
    return dB(rms(input.map { filter.process($0) }) / rms(input))
}

@Test func highPassRemovesRumbleAndKeepsVoice() {
    #expect(gainDB(.highPass, at: 20, cutoff: 80) < -20)
    #expect(abs(gainDB(.highPass, at: 1000, cutoff: 80)) < 0.5)
}

@Test func shelvesAndPeakApplyTheirGain() {
    #expect(abs(gainDB(.lowShelf, at: 50, cutoff: 200, gain: 6) - 6) < 0.5)
    #expect(abs(gainDB(.lowShelf, at: 5000, cutoff: 200, gain: 6)) < 0.5)
    #expect(abs(gainDB(.highShelf, at: 12000, cutoff: 6000, gain: -6) + 6) < 0.7)
    #expect(abs(gainDB(.peak, at: 1000, cutoff: 1000, gain: 4) - 4) < 0.3)
    #expect(abs(gainDB(.peak, at: 100, cutoff: 1000, gain: 4)) < 0.5)
}
