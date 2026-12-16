import Foundation
import Testing
@testable import DSP

/// Plays `blocks` blocks of 128 samples. `hit` runs before each block with the block number.
private func play(_ drums: Drums, blocks: Int, hit: (Int) -> Void = { _ in }) -> [Float] {
    var out: [Float] = []
    for block in 0..<blocks {
        hit(block)
        drums.handleHits()
        for _ in 0..<128 { out.append(drums.process()) }
    }
    return out
}

private func peak(_ x: [Float]) -> Float { x.map(abs).max() ?? 0 }

@Test func everyPadHasASound() {
    for note in Drums.notes {
        let hits = DrumHits()
        let drums = Drums(sampleRate: 48000, hits: hits)
        hits.add(note: note, velocity: 104)
        let out = play(drums, blocks: 20)
        #expect(peak(out) > 0.1, "note \(note)")
        #expect(peak(out) <= 1, "note \(note)")
    }
}

@Test func silentWithoutHitsAndForOtherNotes() {
    let hits = DrumHits()
    let drums = Drums(sampleRate: 48000, hits: hits)
    hits.add(note: 60, velocity: 100)
    hits.add(note: 38, velocity: 0)
    #expect(peak(play(drums, blocks: 20)) == 0)
}

@Test func hitsBeforeTheStartDoNotPlay() {
    let hits = DrumHits()
    hits.add(note: 38, velocity: 100)
    let drums = Drums(sampleRate: 48000, hits: hits)
    #expect(peak(play(drums, blocks: 20)) == 0)
}

@Test func softHitIsQuieter() {
    func level(_ velocity: UInt8) -> Float {
        let hits = DrumHits()
        let drums = Drums(sampleRate: 48000, hits: hits)
        hits.add(note: 38, velocity: velocity)
        return peak(play(drums, blocks: 20))
    }
    #expect(level(30) < 0.4 * level(104))
    #expect(level(127) == level(104))
}

@Test func secondHitWithin50MillisecondsIsIgnored() {
    func output(secondHitBlock: Int) -> [Float] {
        let hits = DrumHits()
        let drums = Drums(sampleRate: 48000, hits: hits)
        return play(drums, blocks: 40) { block in
            if block == 0 { hits.add(note: 43, velocity: 104) }
            if block == secondHitBlock { hits.add(note: 43, velocity: 40) }
        }
    }
    let single = output(secondHitBlock: -1)
    // Block 10 is 27 ms later, block 30 is 80 ms later.
    #expect(output(secondHitBlock: 10) == single)
    #expect(output(secondHitBlock: 30) != single)
}

@Test func levelScalesTheDrums() {
    let hits = DrumHits()
    let drums = Drums(sampleRate: 48000, hits: hits)
    drums.level = 0
    hits.add(note: 36, velocity: 104)
    #expect(peak(play(drums, blocks: 20)) == 0)
}

@Test func drumsReachTheMixerOutput() {
    let hits = DrumHits()
    let mixer = Mixer(sampleRate: 48000, drumHits: hits)
    hits.add(note: 38, velocity: 104)
    let silence = [Float](repeating: 0, count: 4800)
    var left = silence, right = silence
    silence.withUnsafeBufferPointer { s in
        left.withUnsafeMutableBufferPointer { l in
            right.withUnsafeMutableBufferPointer { r in
                mixer.process(input1: s.baseAddress, input2: s.baseAddress, left: l.baseAddress!, right: r.baseAddress!, count: 4800)
            }
        }
    }
    #expect(peak(left) > 0.1)
}

@Test func queueKeepsTheOrderAndDropsWhenFull() {
    let hits = DrumHits()
    for i in 0..<100 { hits.add(note: UInt8(i), velocity: 1) }
    var notes: [UInt8] = []
    while let hit = hits.next() { notes.append(hit.note) }
    #expect(notes == Array(0..<64))
}

/// A kit with `sound` on the pad of `note` and silence on the other pads.
private func kit(_ note: UInt8, _ sound: DrumSound) -> DrumKit {
    DrumKit(pads: Drums.notes.map { $0 == note ? sound : nil })
}

private func constant(_ value: Float, _ count: Int = 1000) -> [Float] { [Float](repeating: value, count: count) }

@Test func recordedSoundReplacesThePlaceholder() {
    let hits = DrumHits()
    let drums = Drums(sampleRate: 48000, hits: hits, kit: kit(38, DrumSound(layers: [[constant(0.5)]])))
    hits.add(note: 38, velocity: 104)
    let out = play(drums, blocks: 20)
    #expect(peak(out) == 0.5)
    #expect(out[1000...].allSatisfy { $0 == 0 })
}

@Test func velocityPicksTheLayer() {
    func first(_ velocity: UInt8, sensitivity: Float = 1) -> Float {
        let hits = DrumHits()
        let drums = Drums(sampleRate: 48000, hits: hits, kit: kit(36, DrumSound(layers: [[constant(0.2)], [constant(0.5)], [constant(1)]])))
        drums.sensitivity = sensitivity
        hits.add(note: 36, velocity: velocity)
        return play(drums, blocks: 1)[0]
    }
    // The gain is the velocity to the power of one third, because the sound has three layers.
    let soft: Float = 0.2 * powf(20.0 / 104, 1.0 / 3)
    let middle: Float = 0.5 * powf(52.0 / 104, 1.0 / 3)
    #expect(abs(first(20) - soft) < 1e-5)
    #expect(abs(first(52) - middle) < 1e-5)
    #expect(first(104) == 1)
    #expect(first(127) == 1)
    #expect(first(52, sensitivity: 2) == 1)
}

@Test func roundRobinsPlayInTurn() {
    let hits = DrumHits()
    let drums = Drums(sampleRate: 48000, hits: hits, kit: kit(38, DrumSound(layers: [[constant(0.3, 100_000), constant(0.6, 100_000)]])))
    // Hits 100 ms apart: each new hit fades out the hit before the last one.
    let out = play(drums, blocks: 120) { block in
        if block % 40 == 0 { hits.add(note: 38, velocity: 104) }
    }
    #expect(out[10 * 128] == 0.3)
    #expect(abs(out[50 * 128] - 0.9) < 1e-5)
    #expect(abs(out[90 * 128] - 0.9) < 1e-5)
}

@Test func padPlaysTwoVoicesAtMost() {
    let hits = DrumHits()
    let drums = Drums(sampleRate: 48000, hits: hits, kit: kit(49, DrumSound(layers: [[constant(1, 48000)]])))
    // Hits at 0 ms, 107 ms and 213 ms. The first hit fades out over 5 ms after the third.
    let out = play(drums, blocks: 120) { block in
        if block % 40 == 0 { hits.add(note: 49, velocity: 104) }
    }
    #expect(out[60 * 128] == 2)
    #expect(abs(out[100 * 128] - 2) < 0.001)
    #expect(out[80 * 128 + 100] > 2)
}

@Test func padLevelAndHitCount() {
    let hits = DrumHits()
    let drums = Drums(sampleRate: 48000, hits: hits, kit: kit(42, DrumSound(layers: [[constant(1)]])))
    drums.setLevel(0.5, pad: 2)
    hits.add(note: 42, velocity: 104)
    #expect(peak(play(drums, blocks: 2)) == 0.5)
    #expect(drums.hits(pad: 2).count == 1)
    #expect(drums.hits(pad: 2).velocity == Float(104) / 127)
    #expect(drums.hits(pad: 0).count == 0)
}

@Test func tapsFromTheScreenPlay() {
    let drums = Drums(sampleRate: 48000, kit: kit(42, DrumSound(layers: [[constant(1)]])))
    drums.taps.add(note: 42, velocity: 104)
    #expect(peak(play(drums, blocks: 2)) == 1)
}

@Test func newKitPlaysAndTheOldOneIsReleased() {
    let hits = DrumHits()
    weak var old: DrumKit?
    let drums: Drums = {
        let first = kit(38, DrumSound(layers: [[constant(0.5)]]))
        old = first
        return Drums(sampleRate: 48000, hits: hits, kit: first)
    }()
    drums.load(kit(38, DrumSound(layers: [[constant(0.25)]])))
    hits.add(note: 38, velocity: 104)
    #expect(peak(play(drums, blocks: 2)) == 0.25)
    #expect(old != nil)
    drums.collect()
    #expect(old == nil)
}

@Test func tuningChangesTheLength() {
    let sound = DrumSound(layers: [[constant(1, 48000)]])
    #expect(abs(sound.tuned(12).layers[0][0].count - 24000) <= 1)
    #expect(abs(sound.tuned(-12).layers[0][0].count - 96000) <= 2)
}

@Test func eightOhEightPlaysTheKey() {
    let a = DrumSound.bassFrequency(key: 9)
    #expect(abs(a - 55) < 0.01)
    let sound = DrumSound.eightOhEight(frequency: a, sampleRate: 48000).layers[0][0]
    // Upward zero crossings in 0.5 s to 1.5 s, after the falling start.
    var crossings = 0
    for i in 24000..<72000 where sound[i - 1] < 0 && sound[i] >= 0 { crossings += 1 }
    #expect(abs(crossings - 55) <= 1)
}

@Test func reversedCymbalLastsOneBar() {
    let crash = DrumSound(layers: [[(0..<96000).map { Float(96000 - $0) / 96000 }]])
    let bar = DrumSound.reversed(crash, seconds: 1.5, sampleRate: 48000).layers[0][0]
    #expect(bar.count == 72000)
    #expect(bar.last! > bar[36000])
}

@Test func boomKeepsTheLayersOfTheTom() {
    let tom = DrumSound(layers: [[constant(0.2, 1000)], [constant(0.8, 1000)]])
    let boom = DrumSound.boom(tom: tom, frequency: 40, sampleRate: 48000)
    #expect(boom.layers.count == 2)
    #expect(boom.layers[1][0].count == 3 * 48000)
}

@Test func resampleKeepsTheDuration() {
    let sound = (0..<48000).map { Float($0) / 48000 }
    let out = DrumSound.resample(sound, from: 48000, to: 44100)
    #expect(abs(out.count - 44100) <= 1)
    #expect(abs(out[22050] - 0.5) < 0.001)
}

@Test func hiHatPedalPlaysItsOwnPad() {
    let hits = DrumHits()
    let drums = Drums(sampleRate: 48000, hits: hits, kit: kit(44, DrumSound(layers: [[constant(0.5)]])))
    hits.add(note: 42, velocity: 100)
    #expect(peak(play(drums, blocks: 4)) == 0)
    hits.add(note: 44, velocity: 100)
    #expect(peak(play(drums, blocks: 4)) > 0.4)
    #expect(drums.hits(pad: Drums.notes.firstIndex(of: 44)!).count == 1)
}

@Test func closedHiHatAndPedalStopTheOpenHiHat() {
    for closing: UInt8 in [42, 44] {
        let hits = DrumHits()
        let drums = Drums(sampleRate: 48000, hits: hits, kit: kit(46, DrumSound(layers: [[constant(0.5, 48000)]])))
        hits.add(note: 46, velocity: 100)
        #expect(peak(play(drums, blocks: 4)) > 0.4)
        hits.add(note: closing, velocity: 100)
        let out = play(drums, blocks: 8)
        #expect(peak(Array(out.suffix(512))) == 0, "note \(closing)")
    }
}
