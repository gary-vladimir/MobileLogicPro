import Foundation
import Testing
@testable import DSP

/// Runs the detector and returns the start of each note that it found, as it is when the note is final.
private func notes(in input: [Float]) -> [Int] {
    let detector = NoteDetector(sampleRate: sampleRate)
    var result: [Int] = []
    var count = 0
    for (frame, sample) in input.enumerated() {
        detector.process(sample, frame: frame)
        if detector.notes != count {
            count = detector.notes
            result.append(0)
        }
        if count > 0 { result[count - 1] = detector.note }
    }
    return result
}

@Test func detectorFindsTheStartOfEachNote() {
    let starts = [24000, 48000, 72000, 96000]
    let found = notes(in: track(frames: 120000, notes: starts))
    #expect(found.count == starts.count)
    // 96 frames are 2 ms.
    for (note, start) in zip(found, starts) { #expect(abs(note - start) < 96) }
}

@Test func detectorFindsNotesAtAnyInputGain() {
    let starts = [24000, 48000, 72000]
    let loud = track(frames: 96000, notes: starts)
    let soft = loud.map { $0 * 0.01 }
    #expect(notes(in: soft) == notes(in: loud))
}

@Test func detectorFindsNoNoteInASteadyToneOrInNoise() {
    // The tone starts at frame 24000, which is one note. After that it does not change.
    let tone = track(frames: 240000, notes: [24000], note: sine(110, seconds: 4.5))
    #expect(notes(in: tone).count == 1)
    #expect(notes(in: noise(frames: 240000, amplitude: 0.01)).isEmpty)
}

@Test func detectorFindsANoteOverNoise() {
    var input = noise(frames: 144000, amplitude: 0.003)
    for (index, sample) in pluck().enumerated() { input[96000 + index] += sample }
    let found = notes(in: input)
    #expect(found.count == 1)
    #expect(abs(found[0] - 96000) < 96)
}

@Test func detectorSkipsASoftNoiseBeforeTheNote() {
    // The hand touches the strings 30 ms before the note.
    var input = track(frames: 96000, notes: [48000])
    for (index, sample) in pluck(2000, seconds: 0.003, amplitude: 0.02).enumerated() { input[48000 - 1440 + index] += sample }
    let found = notes(in: input)
    #expect(found.count == 1)
    #expect(abs(found[0] - 48000) < 96)
}

@Test func detectorKnowsWhenTheInputIsQuiet() {
    let detector = NoteDetector(sampleRate: sampleRate)
    var input = noise(frames: 96000, amplitude: 0.003)
    for (index, sample) in pluck().enumerated() { input[72000 + index] += sample }
    var quietBefore = true
    var quietInNote = true
    for (frame, sample) in input.enumerated() {
        detector.process(sample, frame: frame)
        if frame > 24000, frame < 72000, !detector.quiet { quietBefore = false }
        if frame == 73000 { quietInNote = detector.quiet }
    }
    #expect(quietBefore)
    #expect(!quietInNote)
}
