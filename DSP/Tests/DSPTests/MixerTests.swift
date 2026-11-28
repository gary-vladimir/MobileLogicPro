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
    // Order: Clean Natural, Warm, Bright, Flat. Bright has the most treble, Warm the least.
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

@Test func processesFasterThanRealTime() {
    let mixer = Mixer(sampleRate: sampleRate)
    mixer.voice.pitchCorrection = true
    let voice = voiceLike(213, seconds: 10), guitar = voiceLike(110, seconds: 10)
    let elapsed = ContinuousClock().measure { _ = render(mixer, voice: voice, guitar: guitar) }
    let factor = 10 / (Double(elapsed.components.attoseconds) / 1e18 + Double(elapsed.components.seconds))
    print("Real-time factor: \(factor)")
    #expect(factor > 4)
}
