import Foundation
import Testing
@testable import DSP

private func render(_ mixer: Mixer, input1: [Float]?, input2: [Float]?) -> (left: [Float], right: [Float]) {
    let count = input1?.count ?? input2!.count
    var left = [Float](repeating: 0, count: count), right = left
    func run(_ a: UnsafePointer<Float>?, _ b: UnsafePointer<Float>?) {
        left.withUnsafeMutableBufferPointer { l in
            right.withUnsafeMutableBufferPointer { r in
                mixer.process(input1: a, input2: b, left: l.baseAddress!, right: r.baseAddress!, count: count)
            }
        }
    }
    switch (input1, input2) {
    case let (a?, b?): a.withUnsafeBufferPointer { a in b.withUnsafeBufferPointer { b in run(a.baseAddress, b.baseAddress) } }
    case let (a?, nil): a.withUnsafeBufferPointer { run($0.baseAddress, nil) }
    case let (nil, b?): b.withUnsafeBufferPointer { run(nil, $0.baseAddress) }
    default: break
    }
    return (left, right)
}

private func maxDifference(_ a: [Float], _ b: [Float]) -> Float {
    zip(a, b).map { abs($0 - $1) }.max()!
}

/// Mixer with one instrument on the second channel strip and no reverb, so the output is the channel strip alone.
private func mixer(_ instrument: Instrument, preset: Int = 0) -> Mixer {
    let mixer = Mixer(sampleRate: sampleRate)
    mixer.second.instrument = instrument
    mixer.second.presetIndex = preset
    mixer.second.reverbSend = 0
    return mixer
}

@Test func monoSendsSameSignalToBothOutputs() {
    let mixer = Mixer(sampleRate: sampleRate)
    let output = render(mixer, input1: voiceLike(220), input2: voiceLike(110))
    #expect(maxDifference(output.left, output.right) == 0)
    #expect(rms(output.left) > 0.05)
}

@Test func stereoOutputsDifferOnlyByReverb() {
    let wet = Mixer(sampleRate: sampleRate)
    wet.stereo = true
    let wetOutput = render(wet, input1: voiceLike(220), input2: nil)
    #expect(maxDifference(wetOutput.left, wetOutput.right) > 0.001)

    let dry = Mixer(sampleRate: sampleRate)
    dry.stereo = true
    dry.first.reverbSend = 0
    let dryOutput = render(dry, input1: voiceLike(220), input2: nil)
    #expect(maxDifference(dryOutput.left, dryOutput.right) == 0)
}

@Test func muteSilencesStripAndMeterFollowsLevel() {
    let mixer = Mixer(sampleRate: sampleRate)
    mixer.first.reverbSend = 0
    mixer.second.muted = true
    _ = render(mixer, input1: sine(440, amplitude: 0.1), input2: sine(440, amplitude: 0.1))
    #expect(mixer.first.level > 0.05)
    #expect(mixer.second.level < 0.001)
}

@Test func stripThatIsOffDoesNotRunAndAddsNoSound() {
    let off = Mixer(sampleRate: sampleRate)
    off.first.enabled = false
    let output = render(off, input1: sine(440, amplitude: 0.1), input2: nil)
    #expect(off.first.level == 0)
    #expect(rms(output.left) == 0)

    let alone = Mixer(sampleRate: sampleRate)
    let both = Mixer(sampleRate: sampleRate)
    both.second.enabled = false
    let expected = render(alone, input1: voiceLike(220), input2: nil)
    let actual = render(both, input1: voiceLike(220), input2: voiceLike(110))
    #expect(maxDifference(expected.left, actual.left) == 0)
}

@Test func swapExchangesTheInputsOfTheStrips() {
    let mixer = Mixer(sampleRate: sampleRate)
    _ = render(mixer, input1: sine(440, amplitude: 0.1), input2: nil)
    #expect(mixer.first.level > 0.05)
    #expect(mixer.second.level < 0.001)

    let swapped = Mixer(sampleRate: sampleRate)
    swapped.swapped = true
    _ = render(swapped, input1: sine(440, amplitude: 0.1), input2: nil)
    #expect(swapped.first.level < 0.001)
    #expect(swapped.second.level > 0.05)
}

@Test func reverbSendAtFullIsNearDryLevel() {
    let dryMixer = Mixer(sampleRate: sampleRate)
    dryMixer.first.reverbSend = 0
    let wetMixer = Mixer(sampleRate: sampleRate)
    wetMixer.first.reverbSend = 1
    let input = voiceLike(220, seconds: 2, amplitude: 0.1)
    let dry = render(dryMixer, input1: input, input2: nil).left
    let both = render(wetMixer, input1: input, input2: nil).left
    let wet = zip(both, dry).map { $0 - $1 }
    let level = dB(rms(wet) / rms(dry))
    print("Reverb level at full send: \(level) dB")
    #expect(abs(level) < 3)
}

@Test(arguments: [Instrument.voice, .acousticGuitar, .piano, .ukulele])
func presetsChangeTone(instrument: Instrument) {
    let input = sine(8000, amplitude: 0.01)
    let levels = instrument.presets.indices.map { index in
        dB(rms(render(mixer(instrument, preset: index), input1: nil, input2: input).left) / rms(input))
    }
    // Order: Natural, Warm, Bright, Flat. Bright has the most treble, Warm the least.
    #expect(levels[2] > levels[0] && levels[0] > levels[1])
    #expect(abs(levels[3]) < 0.2)
}

@Test func everyInstrumentHasFourPresetsWithDifferentNames() {
    for instrument in Instrument.allCases where instrument != .track {
        #expect(Set(instrument.presets.map(\.name)).count == 4)
    }
    #expect(Instrument.track.presets.map(\.name) == ["Flat"])
}

@Test func trackKeepsTheLevel() {
    let input = voiceLike(147)
    let output = render(mixer(.track), input1: nil, input2: input).left
    let level = dB(rms(Array(output.suffix(4800))) / rms(Array(input.suffix(4800))))
    #expect(abs(level) < 0.2)
}

@Test func electricGuitarPresetsAddSpeakerCabinet() {
    func level(preset: Int, frequency: Float) -> Float {
        let input = sine(frequency, amplitude: 0.01)
        return dB(rms(render(mixer(.electricGuitar, preset: preset), input1: nil, input2: input).left) / rms(input))
    }
    // Order: Clean, Crunch, Lead, Flat. The cabinet removes the range above 5 kHz that makes a guitar without an amplifier harsh.
    #expect(level(preset: 0, frequency: 10000) < level(preset: 0, frequency: 1000) - 20)
    #expect(abs(level(preset: 3, frequency: 10000)) < 0.2)
    // Only the electric guitar presets set the drive.
    #expect(Preset.electricGuitar.map(\.drive) == [0, 0.35, 0.75, nil])
    #expect(Preset.acousticGuitar.allSatisfy { $0.drive == nil })
}

@Test func loudInputNeverClipsOutput() {
    let mixer = Mixer(sampleRate: sampleRate)
    mixer.first.gain = 4
    mixer.second.gain = 4
    let output = render(mixer, input1: voiceLike(220, amplitude: 0.9), input2: voiceLike(147, amplitude: 0.9))
    #expect(output.left.map { abs($0) }.max()! <= 0.8901)
    #expect(mixer.limiterGain < 1)
}

@Test func loopRecordsOnlyTheStripsThatAreInTheLoop() {
    let mixer = Mixer(sampleRate: sampleRate, loopSeconds: 2)
    mixer.stereo = true
    mixer.first.reverbSend = 0
    mixer.first.looped = false
    mixer.looper.press(.loop)
    _ = render(mixer, input1: sine(220, seconds: 1, amplitude: 0.1), input2: sine(330, seconds: 1, amplitude: 0.1))
    mixer.looper.press(.loop)
    let silence = [Float](repeating: 0, count: 48000)
    let output = render(mixer, input1: silence, input2: nil)
    #expect(amplitude(of: 330, in: output.left) > 0.05)
    #expect(amplitude(of: 220, in: output.left) < 0.001)
    // The loop goes to the reverb with the reverb send of its recording, so the two outputs differ.
    #expect(maxDifference(output.left, output.right) > 0.001)

    mixer.looper.level = 0.5
    let half = render(mixer, input1: silence, input2: nil)
    #expect(abs(dB(rms(half.left) / rms(output.left)) + 6) < 0.5)
}

@Test func loopPlaysTheKaraokeMicrophoneInTimeWithTheOtherInputs() {
    /// Records a loop of half a second with a tone burst on the voice with Mic enhance or on the guitar. Returns the frame of the loudest sample while the loop records and while it plays.
    func loudest(voice: Bool) -> (recorded: Int, played: Int) {
        let mixer = Mixer(sampleRate: sampleRate, loopSeconds: 2)
        mixer.first.enhance = true
        mixer.first.reverbSend = 0
        mixer.second.reverbSend = 0
        let silence = [Float](repeating: 0, count: 24000)
        var burst = silence
        burst.replaceSubrange(10000..<10960, with: sine(1000, seconds: 0.02, amplitude: 0.3))
        mixer.looper.press(.loop)
        let recorded = render(mixer, input1: voice ? burst : silence, input2: voice ? silence : burst).left
        mixer.looper.press(.loop)
        let played = render(mixer, input1: silence, input2: silence).left
        func peak(_ x: [Float]) -> Int { x.indices.max { abs(x[$0]) < abs(x[$1]) }! }
        return (peak(recorded), peak(played))
    }
    let guitar = loudest(voice: false)
    #expect(guitar.played == guitar.recorded)
    // The karaoke microphone comes late, so the loop plays it that much earlier.
    let voice = loudest(voice: true)
    #expect(voice.played == voice.recorded - Int((MicProfile.delay * sampleRate).rounded()))
}

@Test func loopRecordsTheDrumsOnlyWhenTheyAreInTheLoop() {
    func secondPass(drumsLooped: Bool) -> Float {
        let mixer = Mixer(sampleRate: sampleRate, loopSeconds: 2)
        mixer.drumsLooped = drumsLooped
        let silence = [Float](repeating: 0, count: 48000)
        mixer.looper.press(.loop)
        mixer.drums.taps.add(note: 38, velocity: 104)
        _ = render(mixer, input1: silence, input2: silence)
        mixer.looper.press(.loop)
        _ = render(mixer, input1: silence, input2: silence)
        // The live hit has ended, so only the loop can play the snare.
        return render(mixer, input1: silence, input2: silence).left.map(abs).max()!
    }
    #expect(secondPass(drumsLooped: true) > 0.1)
    #expect(secondPass(drumsLooped: false) < 0.001)
}

@Test func drumRecordingHoldsTheDrumsOfEachFrame() {
    let mixer = Mixer(sampleRate: sampleRate)
    let silence = [Float](repeating: 0, count: 4800)
    _ = render(mixer, input1: silence, input2: silence)
    mixer.drumRecording.skip()
    mixer.drums.taps.add(note: 38, velocity: 104)
    _ = render(mixer, input1: silence, input2: silence)
    var drums = [Float](repeating: 0, count: 10000)
    let count = mixer.drumRecording.read(into: &drums, count: drums.count)
    #expect(count == 4800)
    #expect(rms(Array(drums.prefix(count))) > 0.01)
    #expect(mixer.drumRecording.read(into: &drums, count: drums.count) == 0)
}

@Test func fullSampleQueueDropsTheNewSamples() {
    let queue = SampleQueue(capacity: 4)
    for i in 1...6 { queue.write(Float(i)) }
    #expect(queue.count == 4)
    #expect(queue.room == 0)
    var out = [Float](repeating: 0, count: 8)
    #expect(queue.read(into: &out, count: 3) == 3)
    #expect(queue.room == 3)
    queue.write(7)
    #expect(queue.read(into: &out[3], count: 5) == 2)
    #expect(Array(out.prefix(5)) == [1, 2, 3, 4, 7])
}

/// CPU time of this thread in seconds. Other tests run at the same time, so the wall clock is not a stable measure.
private func threadTime() -> Double {
    var time = timespec()
    clock_gettime(CLOCK_THREAD_CPUTIME_ID, &time)
    return Double(time.tv_sec) + Double(time.tv_nsec) / 1e9
}

/// Two voices with pitch correction and harmony are the setup that needs the most processing.
@Test func processesFasterThanRealTimeWithEveryEffectOn() {
    let mixer = Mixer(sampleRate: sampleRate)
    for strip in [mixer.first, mixer.second] {
        strip.instrument = .voice
        strip.pitchCorrection = true
        strip.corrector.harmonySteps = 2
        strip.chorus = 0.5
        strip.delay = 0.5
    }
    let start = threadTime()
    _ = render(mixer, input1: voiceLike(213, seconds: 10), input2: voiceLike(160, seconds: 10))
    let factor = 10 / (threadTime() - start)
    print("Real-time factor: \(factor)")
    // A debug build has no optimization, and the tests that run at the same time make it slower. The app runs a release build.
    #if DEBUG
    #expect(factor > 0.3)
    #else
    #expect(factor > 5)
    #endif
}

/// The body filter is the most expensive part of a channel strip: 2048 products for every sample.
@Test func processesFasterThanRealTimeWithBody() {
    let mixer = Mixer(sampleRate: sampleRate)
    mixer.first.pitchCorrection = true
    mixer.first.corrector.harmonySteps = 2
    mixer.second.body = 1
    mixer.second.chorus = 0.5
    mixer.second.delay = 0.5
    let start = threadTime()
    _ = render(mixer, input1: voiceLike(213, seconds: 3), input2: voiceLike(160, seconds: 3))
    let factor = 3 / (threadTime() - start)
    print("Real-time factor with body: \(factor)")
    // A debug build has no optimization, so only a release build must reach real time.
    #if !DEBUG
    #expect(factor > 3)
    #endif
}

@Test func twoVoicesGetPitchCorrection() {
    let mixer = Mixer(sampleRate: sampleRate)
    for strip in [mixer.first, mixer.second] {
        strip.instrument = .voice
        strip.pitchCorrection = true
    }
    // 213 Hz is between G#3 and A3, and 160 Hz is between D#3 and E3. In C major the targets are A3 (note 57) and E3 (note 52).
    _ = render(mixer, input1: voiceLike(213), input2: voiceLike(160))
    #expect(mixer.first.corrector.target == 57)
    #expect(mixer.second.corrector.target == 52)
}

@Test func instrumentWithoutAnEffectIgnoresIt() {
    let input = voiceLike(147)
    func output(_ instrument: Instrument, _ change: (ChannelStrip) -> Void = { _ in }) -> [Float] {
        let mixer = mixer(instrument)
        change(mixer.second)
        return render(mixer, input1: nil, input2: input).left
    }
    // The voice has no drive and no tremolo. The piano has no drive. Only the voice has pitch correction. Only the acoustic guitar has the body.
    #expect(maxDifference(output(.voice), output(.voice) { $0.drive = 0.5; $0.tremolo = 0.5 }) == 0)
    for instrument in Instrument.allCases where instrument != .acousticGuitar {
        #expect(maxDifference(output(instrument), output(instrument) { $0.body = 1 }) == 0)
    }
    #expect(maxDifference(output(.piano), output(.piano) { $0.drive = 0.5 }) == 0)
    #expect(maxDifference(output(.piano), output(.piano) { $0.tremolo = 0.5 }) > 0.01)
    #expect(maxDifference(output(.ukulele), output(.ukulele) { $0.drive = 0.5 }) == 0)
    // Track has no effect at all.
    #expect(maxDifference(output(.track), output(.track) { $0.drive = 0.5; $0.chorus = 0.5; $0.tremolo = 0.5; $0.delay = 0.5 }) == 0)
    #expect(maxDifference(output(.acousticGuitar), output(.acousticGuitar) { $0.pitchCorrection = true; $0.corrector.harmonySteps = 2 }) == 0)
    #expect(maxDifference(output(.voice), output(.voice) { $0.corrector.harmonySteps = 2 }) > 0.01)
}

private func level(_ x: some Collection<Float>) -> Float { sqrtf(x.reduce(0) { $0 + $1 * $1 } / Float(x.count)) }

private func takeItAllMixer(delay: Float) -> Mixer {
    let mixer = Mixer(sampleRate: sampleRate)
    mixer.second.reverbSend = 0
    mixer.second.delay = delay
    mixer.second.delayPreset = DelayPreset.all.firstIndex { $0.name == "Take It All" }!
    mixer.second.tempo = 152
    return mixer
}

@Test func stripDelayRepeatsAfterInputStops() {
    let burst = sine(440, seconds: 0.1) + [Float](repeating: 0, count: 28800)
    let dry = render(takeItAllMixer(delay: 0), input1: nil, input2: burst).left
    let wet = render(takeItAllMixer(delay: 0.5), input1: nil, input2: burst).left
    #expect(level(dry[9600...]) < 0.0001)
    // The first repeat starts 296 ms after the burst starts.
    #expect(level(wet[9600..<13000]) < 0.001)
    #expect(level(wet[14400..<18000]) > 0.05)
}

@Test func delayRepeatsFadeOutAfterSwitchOff() {
    let mixer = takeItAllMixer(delay: 0.5)
    _ = render(mixer, input1: nil, input2: sine(440, seconds: 0.1))
    mixer.second.delay = 0
    let silence = [Float](repeating: 0, count: 28800)
    #expect(level(render(mixer, input1: nil, input2: silence).left) > 0.02)
    // After the switch-off the delay takes no new input.
    let late = render(mixer, input1: nil, input2: sine(440, seconds: 3) + [Float](repeating: 0, count: 28800)).left
    #expect(level(late[(late.count - 9600)...]) < 0.001)
}

@Test func stripEffectsChangeSignalOnlyWhenOn() {
    let input = voiceLike(147)
    let clean = render(Mixer(sampleRate: sampleRate), input1: nil, input2: input).left
    #expect(maxDifference(clean, render(Mixer(sampleRate: sampleRate), input1: nil, input2: input).left) == 0)
    for effect in [\ChannelStrip.body, \.drive, \.chorus, \.tremolo] {
        let mixer = Mixer(sampleRate: sampleRate)
        mixer.second[keyPath: effect] = 0.5
        #expect(maxDifference(clean, render(mixer, input1: nil, input2: input).left) > 0.01)
    }
}

private func render4(_ mixer: Mixer, _ inputs: [[Float]]) -> [Float] {
    let count = inputs[0].count
    var left = [Float](repeating: 0, count: count), right = left
    inputs[0].withUnsafeBufferPointer { a in
        inputs[1].withUnsafeBufferPointer { b in
            inputs[2].withUnsafeBufferPointer { c in
                inputs[3].withUnsafeBufferPointer { d in
                    mixer.process(input1: a.baseAddress, input2: b.baseAddress, input3: c.baseAddress, input4: d.baseAddress, left: &left, right: &right, count: count)
                }
            }
        }
    }
    return left
}

@Test func fourInputsGoToTheirOwnStrips() {
    let mixer = Mixer(sampleRate: sampleRate)
    mixer.swapped = true
    mixer.fourth.muted = true
    let output = render4(mixer, [110, 230, 330, 470].map { sine($0, amplitude: 0.1) })
    #expect(mixer.strips.map { $0.level > 0.05 } == [true, true, true, false])
    // The swap exchanges input 1 and input 2 only.
    #expect(amplitude(of: 330, in: output) > 0.05)
    #expect(amplitude(of: 470, in: output) < 0.001)
}

/// An interface with two inputs gives no input 3 and no input 4. The settings of their channel strips must not change the sound.
@Test func stripsWithoutAnInputDoNotChangeTheOutput() {
    let plain = Mixer(sampleRate: sampleRate)
    let changed = Mixer(sampleRate: sampleRate)
    for strip in [changed.third, changed.fourth] {
        strip.gain = 2
        strip.reverbSend = 1
        strip.body = 1
        strip.chorus = 0.5
        strip.delay = 0.5
    }
    let a = render(plain, input1: voiceLike(220), input2: voiceLike(147)).left
    let b = render(changed, input1: voiceLike(220), input2: voiceLike(147)).left
    #expect(maxDifference(a, b) == 0)
    #expect(changed.third.level == 0 && changed.fourth.level == 0)
}

@Test func loopRecordsTheThirdAndTheFourthStrip() {
    let mixer = Mixer(sampleRate: sampleRate, loopSeconds: 2)
    mixer.fourth.looped = false
    let silence = [Float](repeating: 0, count: 48000)
    mixer.looper.press(.loop)
    _ = render4(mixer, [silence, silence, sine(330, seconds: 1, amplitude: 0.1), sine(440, seconds: 1, amplitude: 0.1)])
    mixer.looper.press(.loop)
    let output = render4(mixer, [silence, silence, silence, silence])
    #expect(amplitude(of: 330, in: output) > 0.05)
    #expect(amplitude(of: 440, in: output) < 0.001)
}

/// Four voices with pitch correction and harmony, and four acoustic guitars with Body, are the setups that need the most processing.
@Test(arguments: [Instrument.voice, .acousticGuitar])
func processesFasterThanRealTimeWithFourInputs(instrument: Instrument) {
    let mixer = Mixer(sampleRate: sampleRate)
    for strip in mixer.strips {
        strip.instrument = instrument
        strip.pitchCorrection = true
        strip.corrector.harmonySteps = 2
        strip.body = 1
        strip.chorus = 0.5
        strip.delay = 0.5
    }
    let start = threadTime()
    _ = render4(mixer, [213, 160, 180, 240].map { voiceLike($0, seconds: 3) })
    let factor = 3 / (threadTime() - start)
    print("Real-time factor with four inputs, \(instrument.name): \(factor)")
    // A debug build has no optimization, so only a release build must reach real time.
    #if !DEBUG
    #expect(factor > 1.5)
    #endif
}

@Test func stripCountsInputSamplesAtFullLevel() {
    let strip = ChannelStrip(sampleRate: sampleRate)
    for x in sine(440, amplitude: 0.9) { _ = strip.process(x) }
    #expect(strip.clips == 0)
    // An input that clips: a sine with flat tops at full level.
    for x in sine(440, amplitude: 2) { _ = strip.process(min(max(x, -1), 1)) }
    #expect(strip.clips > 1000)
}

@Test func mixerCountsTheFramesThatTheLimiterLowers() {
    let quiet = Mixer(sampleRate: sampleRate)
    _ = render(quiet, input1: sine(440, amplitude: 0.1), input2: nil)
    #expect(quiet.limitedFrames == 0)
    let loud = Mixer(sampleRate: sampleRate)
    loud.first.gain = 4
    _ = render(loud, input1: sine(440, amplitude: 0.9), input2: nil)
    #expect(loud.limitedFrames > 12000)
}
