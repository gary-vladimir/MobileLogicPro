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
    #expect(level(30) < 0.2 * level(104))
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
