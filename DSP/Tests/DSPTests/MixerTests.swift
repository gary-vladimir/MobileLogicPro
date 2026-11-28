import Foundation
import Testing
@testable import DSP

private func render(_ mixer: Mixer, voice: [Float]?, guitar: [Float]?) -> (left: [Float], right: [Float]) {
    let count = voice?.count ?? guitar!.count
    var left = [Float](repeating: 0, count: count), right = left
    func run(_ v: UnsafePointer<Float>?, _ g: UnsafePointer<Float>?) {
        left.withUnsafeMutableBufferPointer { l in
            right.withUnsafeMutableBufferPointer { r in
                mixer.process(voice: v, guitar: g, left: l.baseAddress!, right: r.baseAddress!, count: count)
            }
        }
    }
    switch (voice, guitar) {
    case let (v?, g?): v.withUnsafeBufferPointer { v in g.withUnsafeBufferPointer { g in run(v.baseAddress, g.baseAddress) } }
    case let (v?, nil): v.withUnsafeBufferPointer { run($0.baseAddress, nil) }
    case let (nil, g?): g.withUnsafeBufferPointer { run(nil, $0.baseAddress) }
    default: break
    }
    return (left, right)
}

private func maxDifference(_ a: [Float], _ b: [Float]) -> Float {
    zip(a, b).map { abs($0 - $1) }.max()!
}

@Test func monoSendsSameSignalToBothOutputs() {
    let mixer = Mixer(sampleRate: sampleRate)
    let output = render(mixer, voice: voiceLike(220), guitar: voiceLike(110))
    #expect(maxDifference(output.left, output.right) == 0)
    #expect(rms(output.left) > 0.05)
}

@Test func stereoOutputsDifferOnlyByReverb() {
    let wet = Mixer(sampleRate: sampleRate)
    wet.stereo = true
    let wetOutput = render(wet, voice: voiceLike(220), guitar: nil)
    #expect(maxDifference(wetOutput.left, wetOutput.right) > 0.001)

    let dry = Mixer(sampleRate: sampleRate)
    dry.stereo = true
    dry.voice.reverbSend = 0
    let dryOutput = render(dry, voice: voiceLike(220), guitar: nil)
    #expect(maxDifference(dryOutput.left, dryOutput.right) == 0)
}

@Test func muteSilencesStripAndMeterFollowsLevel() {
    let mixer = Mixer(sampleRate: sampleRate)
    mixer.voice.reverbSend = 0
    mixer.guitar.muted = true
    _ = render(mixer, voice: sine(440, amplitude: 0.1), guitar: sine(440, amplitude: 0.1))
    #expect(mixer.voice.level > 0.05)
    #expect(mixer.guitar.level < 0.001)
}

@Test func reverbSendAtFullIsNearDryLevel() {
    let dryMixer = Mixer(sampleRate: sampleRate)
    dryMixer.voice.reverbSend = 0
    let wetMixer = Mixer(sampleRate: sampleRate)
    wetMixer.voice.reverbSend = 1
    let input = voiceLike(220, seconds: 2, amplitude: 0.1)
    let dry = render(dryMixer, voice: input, guitar: nil).left
    let both = render(wetMixer, voice: input, guitar: nil).left
    let wet = zip(both, dry).map { $0 - $1 }
    let level = dB(rms(wet) / rms(dry))
    print("Reverb level at full send: \(level) dB")
    #expect(abs(level) < 3)
}

@Test func presetsChangeTone() {
    let input = sine(8000, amplitude: 0.01)
    var levels: [Float] = []
    for index in 0..<Preset.voice.count {
        let mixer = Mixer(sampleRate: sampleRate)
        mixer.voice.reverbSend = 0
        mixer.voice.presetIndex = index
        levels.append(dB(rms(render(mixer, voice: input, guitar: nil).left) / rms(input)))
    }
    // Order: Natural, Warm, Bright, Flat. Bright has the most treble, Warm the least.
    #expect(levels[2] > levels[0] && levels[0] > levels[1])
    #expect(abs(levels[3]) < 0.2)
}

@Test func loudInputNeverClipsOutput() {
    let mixer = Mixer(sampleRate: sampleRate)
    mixer.voice.gain = 4
    mixer.guitar.gain = 4
    let output = render(mixer, voice: voiceLike(220, amplitude: 0.9), guitar: voiceLike(147, amplitude: 0.9))
    #expect(output.left.map { abs($0) }.max()! <= 0.8901)
    #expect(mixer.limiterGain < 1)
}

/// CPU time of this thread in seconds. Other tests run at the same time, so the wall clock is not a stable measure.
private func threadTime() -> Double {
    var time = timespec()
    clock_gettime(CLOCK_THREAD_CPUTIME_ID, &time)
    return Double(time.tv_sec) + Double(time.tv_nsec) / 1e9
}

@Test func processesFasterThanRealTimeWithEveryEffectOn() {
    let mixer = Mixer(sampleRate: sampleRate)
    mixer.voice.pitchCorrection = true
    mixer.voice.corrector?.harmonySteps = 2
    for strip in [mixer.voice, mixer.guitar] {
        strip.drive = 0.5
        strip.chorus = 0.5
        strip.tremolo = 0.5
        strip.delay = 0.5
    }
    let voice = voiceLike(213, seconds: 10), guitar = voiceLike(110, seconds: 10)
    let start = threadTime()
    _ = render(mixer, voice: voice, guitar: guitar)
    let factor = 10 / (threadTime() - start)
    print("Real-time factor: \(factor)")
    // A debug build has no optimization. The app runs a release build.
    #if DEBUG
    #expect(factor > 1)
    #else
    #expect(factor > 8)
    #endif
}

private func level(_ x: some Collection<Float>) -> Float { sqrtf(x.reduce(0) { $0 + $1 * $1 } / Float(x.count)) }

private func takeItAllMixer(delay: Float) -> Mixer {
    let mixer = Mixer(sampleRate: sampleRate)
    mixer.guitar.reverbSend = 0
    mixer.guitar.delay = delay
    mixer.guitar.delayPreset = DelayPreset.all.firstIndex { $0.name == "Take It All" }!
    mixer.guitar.tempo = 152
    return mixer
}

@Test func stripDelayRepeatsAfterInputStops() {
    let burst = sine(440, seconds: 0.1) + [Float](repeating: 0, count: 28800)
    let dry = render(takeItAllMixer(delay: 0), voice: nil, guitar: burst).left
    let wet = render(takeItAllMixer(delay: 0.5), voice: nil, guitar: burst).left
    #expect(level(dry[9600...]) < 0.0001)
    // The first repeat starts 296 ms after the burst starts.
    #expect(level(wet[9600..<13000]) < 0.001)
    #expect(level(wet[14400..<18000]) > 0.05)
}

@Test func delayRepeatsFadeOutAfterSwitchOff() {
    let mixer = takeItAllMixer(delay: 0.5)
    _ = render(mixer, voice: nil, guitar: sine(440, seconds: 0.1))
    mixer.guitar.delay = 0
    let silence = [Float](repeating: 0, count: 28800)
    #expect(level(render(mixer, voice: nil, guitar: silence).left) > 0.02)
    // After the switch-off the delay takes no new input.
    let late = render(mixer, voice: nil, guitar: sine(440, seconds: 3) + [Float](repeating: 0, count: 28800)).left
    #expect(level(late[(late.count - 9600)...]) < 0.001)
}

@Test func stripEffectsChangeSignalOnlyWhenOn() {
    let input = voiceLike(147)
    let clean = render(Mixer(sampleRate: sampleRate), voice: nil, guitar: input).left
    #expect(maxDifference(clean, render(Mixer(sampleRate: sampleRate), voice: nil, guitar: input).left) == 0)
    for effect in [\ChannelStrip.drive, \.chorus, \.tremolo] {
        let mixer = Mixer(sampleRate: sampleRate)
        mixer.guitar[keyPath: effect] = 0.5
        #expect(maxDifference(clean, render(mixer, voice: nil, guitar: input).left) > 0.01)
    }
}
