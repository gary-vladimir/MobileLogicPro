import Foundation
import Testing
@testable import DSP

private func threadTime() -> Double {
    var time = timespec()
    clock_gettime(CLOCK_THREAD_CPUTIME_ID, &time)
    return Double(time.tv_sec) + Double(time.tv_nsec) / 1e9
}

/// Prints the processing time of each part of the signal path for one sample, and the share of one processor core that the part needs at 48 kHz. It checks nothing. Run it in a release build on a simulator: Docker runs the body filter and the pitch detector many times slower than an Apple processor.
@Test func printsTheProcessingTimeOfEachPart() {
    // A debug build has no optimization, so its times mean nothing. One short run keeps the test fast there.
    #if DEBUG
    let (seconds, runs): (Float, Int) = (0.2, 1)
    #else
    let (seconds, runs): (Float, Int) = (4, 7)
    #endif
    let input = voiceLike(213, seconds: seconds)
    var lines: [String] = []
    func measure(_ name: String, _ process: (Float) -> Float) {
        // The smallest of the runs: other tests run at the same time and slow down single runs.
        var time = Double.infinity
        for _ in 0..<runs {
            var sum: Float = 0
            let start = threadTime()
            for x in input { sum += process(x) }
            time = min(time, (threadTime() - start) / Double(input.count))
            _ = sum
        }
        lines.append("SPEED \(name): \(Int((time * 1e9).rounded())) ns, \(String(format: "%.2f", time * Double(sampleRate) * 100)) % of one core")
    }
    func strip(_ instrument: Instrument, _ change: (ChannelStrip) -> Void = { _ in }) -> ChannelStrip {
        let strip = ChannelStrip(sampleRate: sampleRate)
        strip.instrument = instrument
        change(strip)
        return strip
    }

    let body = Body()
    measure("body") { body.process($0, amount: 1) }
    let enhance = MicEnhance(sampleRate: sampleRate)
    measure("mic enhance") { enhance.process($0, on: true) }
    let detector = PitchDetector(sampleRate: sampleRate)
    measure("pitch detector") { detector.push($0) ? 1 : 0 }
    let corrector = PitchCorrector(sampleRate: sampleRate)
    corrector.harmonySteps = 2
    measure("pitch correction with harmony") { corrector.process($0) }
    var compressor = Compressor()
    compressor.set(thresholdDB: -18, ratio: 3, makeupDB: 3, sampleRate: sampleRate)
    measure("compressor") { compressor.process($0) }
    var drive = Drive()
    drive.set(sampleRate: sampleRate)
    measure("drive") { drive.process($0, amount: 0.5) }
    let chorus = Chorus(sampleRate: sampleRate)
    measure("chorus") { chorus.process($0, amount: 0.5) }
    let delay = Delay(sampleRate: sampleRate)
    measure("delay") { delay.process($0) }
    let reverb = Reverb(sampleRate: sampleRate)
    measure("reverb") { reverb.process($0).left }
    let drums = Drums(sampleRate: sampleRate, kit: DrumKit(pads: Drums.notes.map { _ in DrumSound(layers: [[[Float](repeating: 0.1, count: 48000 * 30)]]) }))
    for note in Drums.notes { drums.taps.add(note: note, velocity: 100) }
    drums.handleHits()
    measure("drums with 9 sounds at once") { _ in drums.process() }
    let plain = strip(.voice)
    measure("channel strip without effects") { plain.process($0) }
    let voice = strip(.voice) { $0.enhance = true; $0.pitchCorrection = true; $0.corrector.harmonySteps = 2; $0.chorus = 0.5; $0.delay = 0.5 }
    measure("voice with every effect") { voice.process($0) }
    let guitar = strip(.acousticGuitar) { $0.body = 1; $0.drive = 0.5; $0.chorus = 0.5; $0.tremolo = 0.5; $0.delay = 0.5 }
    measure("acoustic guitar with every effect") { guitar.process($0) }
    print(lines.joined(separator: "\n"))
}
