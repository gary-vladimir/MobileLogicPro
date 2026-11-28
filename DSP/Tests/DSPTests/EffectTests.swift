import Foundation
import Testing
@testable import DSP

@Test func delayRepeatsAtSetTimeWithFeedback() {
    let delay = Delay(sampleRate: sampleRate)
    delay.time = 0.3
    delay.feedback = 0.5
    delay.tone = 20000
    var output = [Float]()
    for n in 0..<48000 { output.append(delay.process(n == 0 ? 1 : 0)) }
    let first = output[14300..<14500].max()!
    let second = output[28700..<28900].max()!
    #expect(output[..<14300].allSatisfy { abs($0) < 0.001 })
    #expect(output.firstIndex(of: first)! == 14400)
    #expect(first > 0.8)
    #expect(abs(second / first - 0.5) < 0.1)
}

@Test func delayToneMakesRepeatsDarker() {
    func repeatLevel(tone: Float, frequency: Float) -> Float {
        let delay = Delay(sampleRate: sampleRate)
        delay.tone = tone
        return rms(sine(frequency, seconds: 1).map { delay.process($0) })
    }
    #expect(dB(repeatLevel(tone: 2000, frequency: 8000) / repeatLevel(tone: 2000, frequency: 200)) < -10)
}

@Test func delayPresetTimeFollowsTempo() {
    let presets = DelayPreset.all
    let takeItAll = presets.first { $0.name == "Take It All" }!
    #expect(takeItAll.tempo == 152)
    #expect(abs(takeItAll.time(tempo: 152) - 0.296) < 0.001)
    let quarter = presets.first { $0.name == "Quarter" }!
    #expect(quarter.time(tempo: 120) == 0.5)
    let slapback = presets.first { $0.name == "Slapback" }!
    #expect(slapback.time(tempo: 60) == slapback.time(tempo: 180))
}
