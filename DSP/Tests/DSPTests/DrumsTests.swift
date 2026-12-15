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

@Test func recordedSoundReplacesTheSynthesizedOne() {
    let hits = DrumHits()
    let drums = Drums(sampleRate: 48000, hits: hits, samples: [38: [Float](repeating: 0.5, count: 1000)])
    hits.add(note: 38, velocity: 104)
    let out = play(drums, blocks: 20)
    #expect(peak(out) == 0.5)
    #expect(out[1000...].allSatisfy { $0 == 0 })
}

@Test func padPlaysTwoVoicesAtMost() {
    let hits = DrumHits()
    let drums = Drums(sampleRate: 48000, hits: hits, samples: [49: [Float](repeating: 1, count: 48000)])
    // Hits at 0 ms, 107 ms and 213 ms. The first hit fades out over 5 ms after the third.
    let out = play(drums, blocks: 120) { block in
        if block % 40 == 0 && block < 120 { hits.add(note: 49, velocity: 104) }
    }
    #expect(out[60 * 128] == 2)
    #expect(abs(out[100 * 128] - 2) < 0.001)
    #expect(out[80 * 128 + 100] > 2)
}

@Test func readsAStereoWAVAsMono() {
    var bytes = Array("RIFF".utf8) + [0, 0, 0, 0] + Array("WAVEfmt ".utf8)
    func u16(_ v: Int) { bytes += [UInt8(v & 0xFF), UInt8(v >> 8 & 0xFF)] }
    func u32(_ v: Int) { u16(v & 0xFFFF); u16(v >> 16) }
    u32(16); u16(1); u16(2); u32(44100); u32(44100 * 4); u16(4); u16(16)
    bytes += Array("data".utf8); u32(8)
    u16(16384); u16(0); u16(0xC000); u16(0xC000)
    let wav = Drums.readWAV(bytes)
    #expect(wav?.sampleRate == 44100)
    #expect(wav?.samples == [0.25, -0.5])
}

@Test func resampleKeepsTheDuration() {
    let sound = (0..<48000).map { Float($0) / 48000 }
    let out = Drums.resample(sound, from: 48000, to: 44100)
    #expect(abs(out.count - 44100) <= 1)
    #expect(abs(out[22050] - 0.5) < 0.001)
}
