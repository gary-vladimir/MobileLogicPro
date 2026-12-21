import Foundation
import Testing
@testable import DSP

/// Median detected frequency over the second half of the signal.
private func detect(_ signal: [Float]) -> Float {
    let detector = PitchDetector(sampleRate: sampleRate)
    var estimates: [Float] = []
    for (n, x) in signal.enumerated() where detector.push(x) && n > signal.count / 2 {
        estimates.append(detector.frequency)
    }
    return estimates.sorted()[estimates.count / 2]
}

private func cents(_ frequency: Float, from reference: Float) -> Float { 1200 * log2f(frequency / reference) }

@Test(arguments: [82.41, 110, 196, 220, 329.63, 440, 880] as [Float])
func detectorFindsPitch(frequency: Float) {
    #expect(abs(cents(detect(sine(frequency)), from: frequency)) < 5)
    #expect(abs(cents(detect(voiceLike(frequency, seconds: 0.5)), from: frequency)) < 5)
}

@Test func detectorReportsNoPitchForSilenceAndNoise() {
    var generator = SystemRandomNumberGenerator()
    let noise = (0..<24000).map { _ in Float.random(in: -0.3...0.3, using: &generator) }
    let detector = PitchDetector(sampleRate: sampleRate)
    var voiced = 0, total = 0
    for x in noise where detector.push(x) {
        total += 1
        if detector.frequency > 0 { voiced += 1 }
    }
    #expect(voiced * 20 < total)
    #expect(detect([Float](repeating: 0, count: 24000)) == 0)
}

@Test func snapUsesKeyAndScale() {
    // 58 is A#. C major does not contain it, F major does.
    #expect(Tuning.snap(58.2, key: 0, scale: .major) == 59)
    #expect(Tuning.snap(57.8, key: 0, scale: .major) == 57)
    #expect(Tuning.snap(58.2, key: 5, scale: .major) == 58)
    #expect(Tuning.snap(60.4, key: 9, scale: .minor) == 60)
    #expect(Tuning.snap(61.4, key: 0, scale: .chromatic) == 61)
    #expect(Tuning.name(note: 57, key: 0, scale: .major) == "A3")
    #expect(abs(Tuning.note(frequency: 220) - 57) < 0.001)
}

@Test func shifterRaisesPitchWithoutClicks() {
    let shifter = PitchShifter(sampleRate: sampleRate)
    let ratio = powf(2, 1.0 / 12)
    let output = sine(220, seconds: 1).map { shifter.process($0, ratio: ratio, period: sampleRate / 220) }
    #expect(abs(cents(detect(output), from: 220 * ratio)) < 5)
    let steepest = 0.5 * 2 * Float.pi * 220 * ratio / sampleRate
    let jumps = zip(output.dropFirst(1000), output.dropFirst(1001)).map { abs($1 - $0) }
    #expect(jumps.max()! < steepest * 1.3)
}

@Test func shifterPassesAudioWhenRatioIsOne() {
    let shifter = PitchShifter(sampleRate: sampleRate)
    let input = sine(300)
    let output = input.map { shifter.process($0, ratio: 1, period: 0) }
    #expect(abs(dB(rms(output) / rms(input))) < 0.1)
}

@Test func correctorMovesFlatNoteToScale() {
    let corrector = PitchCorrector(sampleRate: sampleRate)
    corrector.key = 9
    corrector.scale = .minor
    // 213 Hz is A3 minus 56 cents.
    let output = voiceLike(213).map { corrector.process($0) }
    #expect(abs(cents(detect(output), from: 220)) < 6)
    #expect(corrector.target == 57)
    #expect(abs(corrector.note - 56.44) < 0.05)
}

@Test func correctorLeavesInTuneNoteUnchanged() {
    let corrector = PitchCorrector(sampleRate: sampleRate)
    let input = voiceLike(261.63)
    let output = input.map { corrector.process($0) }
    #expect(abs(cents(detect(output), from: 261.63)) < 4)
    #expect(abs(dB(rms(output) / rms(input))) < 0.5)
}

@Test func correctorFollowsKeyChange() {
    // 233.08 Hz is A#3. It is in F major and stays. In C major it moves to A3 or B3.
    let inF = PitchCorrector(sampleRate: sampleRate)
    inF.key = 5
    #expect(abs(cents(detect(voiceLike(233.08).map { inF.process($0) }), from: 233.08)) < 5)

    let inC = PitchCorrector(sampleRate: sampleRate)
    let moved = detect(voiceLike(236).map { inC.process($0) })
    #expect(abs(cents(moved, from: 246.94)) < 6)
}

@Test(arguments: [(0, -56), (0.5, -28), (1, 0)] as [(Float, Float)])
func strengthSetsHowFarTheVoiceMoves(strength: Float, expected: Float) {
    // 213 Hz is A3 minus 56 cents.
    let corrector = PitchCorrector(sampleRate: sampleRate)
    corrector.strength = strength
    let output = voiceLike(213).map { corrector.process($0) }
    #expect(abs(cents(detect(output), from: 220) - expected) < 6)
}

@Test func noKeyMovesToTheNearestOfAllNotes() {
    // 236 Hz is A#3 plus 22 cents. C major does not have A#.
    let corrector = PitchCorrector(sampleRate: sampleRate)
    corrector.noKey = true
    let moved = detect(voiceLike(236).map { corrector.process($0) })
    #expect(abs(cents(moved, from: 233.08)) < 6)
}

@Test func stepMovesAlongScale() {
    #expect(Tuning.step(60, by: 2, key: 0, scale: .major) == 64)
    #expect(Tuning.step(62, by: 2, key: 0, scale: .major) == 65)
    #expect(Tuning.step(60, by: 4, key: 0, scale: .major) == 67)
    #expect(Tuning.step(60, by: -2, key: 0, scale: .major) == 57)
    #expect(Tuning.step(57, by: 2, key: 9, scale: .minor) == 60)
    #expect(Tuning.step(60, by: 0, key: 0, scale: .major) == 60)
}

@Test(arguments: [(2, 261.63), (-2, 174.61), (4, 329.63)] as [(Int, Float)])
func harmonyAddsVoiceInKey(steps: Int, frequency: Float) {
    // A3 in C major: the third above is C4, the third below is F3, the fifth above is E4.
    let input = voiceLike(220, seconds: 2)
    let plain = PitchCorrector(sampleRate: sampleRate)
    let withoutHarmony = input.map { plain.process($0, correct: false) }
    #expect(withoutHarmony == input)
    let corrector = PitchCorrector(sampleRate: sampleRate)
    corrector.harmonySteps = steps
    corrector.harmonyLevel = 0.5
    let output = input.map { corrector.process($0, correct: false) }
    let sung = amplitude(of: 220, in: input)
    #expect(amplitude(of: frequency, in: input) < 0.05 * sung)
    #expect(amplitude(of: frequency, in: output) > 0.3 * sung)
    #expect(amplitude(of: frequency, in: output) < 0.7 * sung)
}

@Test func harmonyIsSilentWithoutPitch() {
    let corrector = PitchCorrector(sampleRate: sampleRate)
    corrector.harmonySteps = 2
    var generator = SystemRandomNumberGenerator()
    let noise = (0..<48000).map { _ in Float.random(in: -0.1...0.1, using: &generator) }
    let output = noise.map { corrector.process($0, correct: false) }
    #expect(abs(rms(output) - rms(noise)) < 0.05 * rms(noise))
}

@Test func scalesHaveTheirNotes() {
    #expect(Scale.major.mask == 0b1010_1011_0101)
    #expect(Scale.minor.mask == 0b0101_1010_1101)
    #expect(Scale.harmonicMinor.mask == 0b1001_1010_1101)
    #expect(Scale.majorPentatonic.mask == 0b0010_1001_0101)
    #expect(Scale.minorPentatonic.mask == 0b0100_1010_1001)
    // The app stores the index of a scale, so the first three keep their place.
    #expect(Scale.presets.prefix(3).map(\.name) == ["Major", "Minor", "Chromatic"])
    #expect(Scale.harmonicMinor.name == "Harmonic minor")
}

@Test func customScaleAddsAndRemovesNotes() {
    // C major without F: an F moves to E, the nearer of E and G.
    let custom = Scale.major.toggling(interval: 5)
    #expect(custom.name == "Custom")
    #expect(!custom.contains(interval: 5))
    #expect(Tuning.snap(65.1, key: 0, scale: custom) == 64)
    #expect(Tuning.snap(66.2, key: 0, scale: custom) == 67)
    #expect(custom.toggling(interval: 5) == .major)
    // In Eb the same scale has no Ab (68).
    #expect(Tuning.snap(68.2, key: 3, scale: custom) == 67)
    // A scale with one note moves every note to it.
    let root = Scale(mask: 1)
    #expect(Tuning.snap(65.6, key: 0, scale: root) == 60)
    #expect(Tuning.snap(66.4, key: 0, scale: root) == 72)
    #expect(Scale(mask: 0) == .chromatic)
    #expect(root.toggling(interval: 0) == .chromatic)
}

@Test func harmonyUsesAScaleWithSevenNotes() {
    #expect(Scale.harmonicMinor.harmony == .harmonicMinor)
    #expect(Scale.chromatic.harmony == .major)
    #expect(Scale.majorPentatonic.harmony == .major)
    #expect(Scale.minorPentatonic.harmony == .minor)
}

@Test func noteNamesFollowTheKey() {
    let majorKeys = (0..<12).map { Tuning.noteNames(key: $0, scale: .major)[$0] }
    #expect(majorKeys == ["C", "Db", "D", "Eb", "E", "F", "F#", "G", "Ab", "A", "Bb", "B"])
    let minorKeys = (0..<12).map { Tuning.noteNames(key: $0, scale: .minor)[$0] }
    #expect(minorKeys == ["C", "C#", "D", "Eb", "E", "F", "F#", "G", "G#", "A", "Bb", "B"])
    #expect(Tuning.name(note: 58, key: 3, scale: .major) == "Bb3")
    #expect(Tuning.name(note: 58, key: 11, scale: .major) == "A#3")
}

@Test func correctorMovesNoteAcrossARemovedNote() {
    // C major without B: the nearest scale notes of a B (246.94 Hz) are A (220 Hz) and C (261.63 Hz). A B that is slightly sharp moves to C.
    let corrector = PitchCorrector(sampleRate: sampleRate)
    corrector.scale = Scale.major.toggling(interval: 11)
    let moved = detect(voiceLike(250).map { corrector.process($0) })
    #expect(abs(cents(moved, from: 261.63)) < 6)
}

/// A voice channel strip with the Flat preset, so only pitch correction and harmony change the signal.
private func voiceStrip() -> ChannelStrip {
    let strip = ChannelStrip(sampleRate: sampleRate)
    strip.instrument = .voice
    strip.presetIndex = 3
    return strip
}

@Test func correctionThatTurnsOnPlaysNoOldAudio() {
    let strip = voiceStrip()
    strip.pitchCorrection = true
    for x in voiceLike(220, seconds: 0.5) { _ = strip.process(x) }
    strip.pitchCorrection = false
    for _ in 0..<Int(sampleRate) { _ = strip.process(0) }
    strip.pitchCorrection = true
    let output = (0..<4800).map { _ in strip.process(0) }
    #expect(output.map(abs).max()! < 0.001)
}

/// The largest step between two samples of a 150 Hz sine at amplitude 0.5.
private let steepest = 0.5 * 2 * Float.pi * 150 / sampleRate

@Test(arguments: [true, false]) func correctionSwitchMakesNoClick(on: Bool) {
    let strip = voiceStrip()
    strip.pitchCorrection = !on
    let input = sine(150, seconds: 1)
    var output: [Float] = []
    for (n, x) in input.enumerated() {
        // Frame 24080 is at a peak of the sine, where a hard switch makes the largest step.
        if n == 24080 { strip.pitchCorrection = on }
        output.append(strip.process(x))
    }
    let jumps = zip(output[23000...], output[23001...]).map { abs($1 - $0) }
    #expect(jumps.max()! < steepest * 1.5)
}

@Test func harmonyThatTurnsOffFadesOut() {
    let strip = voiceStrip()
    strip.pitchCorrection = false
    strip.corrector.harmonySteps = 2
    strip.corrector.harmonyLevel = 1
    var output: [Float] = []
    for (n, x) in sine(150, seconds: 1).enumerated() {
        if n == 24080 { strip.corrector.harmonySteps = 0 }
        output.append(strip.process(x))
    }
    let jumps = zip(output[23000...], output[23001...]).map { abs($1 - $0) }
    // The harmony voice is a third higher and as loud as the voice, so its steps are larger.
    #expect(jumps.max()! < steepest * 3)
    #expect(jumps[1000..<1100].max()! < jumps[900..<1000].max()! * 1.05)
}
