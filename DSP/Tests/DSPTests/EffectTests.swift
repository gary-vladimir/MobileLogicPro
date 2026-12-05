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
    let jungle = presets.first { $0.name == "Jungle" }!
    #expect(jungle.time(tempo: 60) == 0.318)
    #expect(jungle.time(tempo: 180) == 0.318)
}

@Test func bodyBlendsCableAndMicrophoneSound() {
    let taps = BodyFilter.taps
    func response(amount: Float) -> [Float] {
        let body = Body()
        return taps.indices.map { body.process($0 == 0 ? 1 : 0, amount: amount) }
    }
    // An impulse at full amount gives the taps of the filter. At 0 it stays an impulse. At 0.5 the output is half of each.
    #expect(zip(response(amount: 1), taps).allSatisfy { abs($0 - $1) < 1e-6 })
    #expect(response(amount: 0) == [1] + [Float](repeating: 0, count: taps.count - 1))
    let half = response(amount: 0.5)
    #expect(abs(half[0] - (0.5 + 0.5 * taps[0])) < 1e-6)
    #expect(zip(half, taps).dropFirst().allSatisfy { abs($0 - 0.5 * $1) < 1e-6 })
}

@Test func bodyKeepsHistoryWhileOff() {
    let body = Body()
    _ = body.process(1, amount: 0)
    // The impulse entered while the amount was 0. Its response continues when the amount rises.
    #expect(abs(body.process(0, amount: 1) - BodyFilter.taps[1]) < 1e-6)
}

@Test func chorusAddsMovingCopy() {
    let input = sine(440, seconds: 2)
    let dry = Chorus(sampleRate: sampleRate)
    #expect(input.map { dry.process($0, amount: 0) } == input)
    let chorus = Chorus(sampleRate: sampleRate)
    let output = input.map { chorus.process($0, amount: 1) }
    // The copy moves in and out of phase with the input, so the level changes over time.
    let windows = stride(from: 48000, to: 96000, by: 2400).map { start in
        sqrtf(output[start..<start + 2400].reduce(0) { $0 + $1 * $1 } / 2400)
    }
    #expect(windows.max()! > 1.5 * windows.min()!)
    #expect(output.allSatisfy { abs($0) <= 1.01 })
}

@Test func tremoloMovesVolumeByDepth() {
    var tremolo = Tremolo()
    tremolo.set(sampleRate: sampleRate)
    let output = (0..<48000).map { _ in tremolo.process(1, depth: 0.6) }
    #expect(abs(output.max()! - 1) < 0.01)
    #expect(abs(output.min()! - 0.4) < 0.01)
    var off = Tremolo()
    off.set(sampleRate: sampleRate)
    #expect(off.process(0.5, depth: 0) == 0.5)
}

@Test func driveAddsHarmonicsAndLimitsLevel() {
    var drive = Drive()
    drive.set(sampleRate: sampleRate)
    let input = sine(220, seconds: 1, amplitude: 0.5)
    let output = input.map { drive.process($0, amount: 0.5) }
    #expect(amplitude(of: 660, in: input) < 0.001)
    #expect(amplitude(of: 660, in: output) > 0.2 * amplitude(of: 220, in: output))
    #expect(output.allSatisfy { abs($0) < 0.5 })
    // A quiet input stays quieter than a loud input.
    var quietDrive = Drive()
    quietDrive.set(sampleRate: sampleRate)
    let quiet = sine(220, seconds: 1, amplitude: 0.01).map { quietDrive.process($0, amount: 0.5) }
    #expect(rms(quiet) < rms(output))
}
