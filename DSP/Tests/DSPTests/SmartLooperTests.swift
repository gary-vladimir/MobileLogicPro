import Foundation
import Testing
@testable import DSP

/// Sends the input to the looper and returns the loop signal. A press happens before the frame of its entry.
private func run(_ looper: Looper, _ input: [Float], presses: [(frame: Int, button: Looper.Button)] = [], from offset: Int = 0) -> [Float] {
    var output: [Float] = []
    output.reserveCapacity(input.count)
    var next = 0
    for (index, sample) in input.enumerated() {
        while next < presses.count, presses[next].frame == offset + index {
            looper.press(presses[next].button)
            next += 1
        }
        // A block of one frame, so the press acts at exactly this frame.
        looper.handlePresses()
        output.append(looper.process(signal: sample, send: 0).signal)
    }
    return output
}

private let beat = 24000
private let first = 72000
/// 10 ms: the loop starts this far before its first note.
private let lead = 480
/// 2 ms.
private let close = 96

/// A phrase of four notes that repeats: one note on each beat, from the frame `first` on.
private func phrase(beats: Int) -> [Float] {
    let frequencies: [Float] = [196, 247, 294, 330]
    var result = [Float](repeating: 0, count: first + beats * beat)
    for index in 0..<beats {
        for (offset, sample) in pluck(frequencies[index % 4]).enumerated() where first + index * beat + offset < result.count {
            result[first + index * beat + offset] += sample
        }
    }
    return result
}

private func smartLooper(seconds: Float = 20) -> Looper {
    let looper = Looper(sampleRate: sampleRate, seconds: seconds)
    looper.snap = true
    return looper
}

@Test func smartLoopWaitsForTheFirstNote() {
    let looper = smartLooper()
    let input = phrase(beats: 4)
    _ = run(looper, Array(input[..<60000]), presses: [(36000, .loop)])
    #expect(looper.state == .armed)
    _ = run(looper, Array(input[60000..<90000]), from: 60000)
    #expect(looper.state == .recording)
    // The loop starts 10 ms before the note, which is 0.74 s after the press.
    #expect(abs(looper.startMove - (first - lead - 36000)) < close)
    #expect(abs(looper.position - (90000 - first + lead)) < close)
}

@Test(arguments: [-4000, -1500, 0, 1500, 4000, 6500])
func smartLoopEndsAtTheNoteNextToThePress(late: Int) {
    let looper = smartLooper()
    let input = phrase(beats: 12)
    let end = first + 4 * beat
    let output = run(looper, input, presses: [(36000, .loop), (end + late, .loop)])
    #expect(looper.state == .playing)
    // The loop is the four beats from note to note, whatever the moment of the press.
    #expect(abs(looper.length - 4 * beat) < close)
    #expect(abs(looper.endMove + late + lead) < close)
    // The loop plays the phrase in time with the player, who plays the same phrase again.
    let length = looper.length
    var difference: Float = 0
    for frame in (end + 2 * beat)..<(end + 7 * beat) { difference = max(difference, abs(output[frame] - input[frame - length])) }
    #expect(difference < 0.02)
}

@Test func smartLoopPlaysInTimeWithThePlayerWhenItsInputIsLate() {
    let looper = smartLooper()
    looper.inputDelay = 1301
    let input = phrase(beats: 12)
    let late = [Float](repeating: 0, count: 1301) + input.dropLast(1301)
    let end = first + 4 * beat
    let output = run(looper, late, presses: [(36000, .loop), (end, .loop)])
    #expect(looper.state == .playing)
    #expect(abs(looper.length - 4 * beat) < close)
    // The loop plays the phrase in time with the player, not with its late input.
    var difference: Float = 0
    for frame in (end + 2 * beat)..<(end + 7 * beat) { difference = max(difference, abs(output[frame] - input[frame - looper.length])) }
    #expect(difference < 0.02)
}

@Test func smartLoopPlaysFromThePressWhenNoNoteIsNear() {
    let looper = smartLooper()
    // One long tone: its start is the only note.
    let input = track(frames: 300000, notes: [first], note: sine(110, seconds: 4.5))
    let end = first + 100000
    let output = run(looper, input, presses: [(36000, .loop), (end, .loop)])
    #expect(looper.state == .playing)
    // The length of a loop is a multiple of 4 frames, so the end moves by 3 frames at most.
    #expect(looper.endMove <= 0 && looper.endMove > -4)
    #expect(looper.length % 4 == 0)
    #expect(abs(looper.length - (100000 + lead)) < close)
    // The loop plays from its first frame at the press, as without snap.
    let origin = end - looper.length
    var difference: Float = 0
    for frame in (end + 2000)..<(end + 60000) { difference = max(difference, abs(output[frame] - input[origin + frame - end])) }
    #expect(difference < 0.001)
}

@Test func smartLoopStartsWithTheNoteBeforeALatePress() {
    let looper = smartLooper()
    let input = phrase(beats: 8)
    // The press comes 40 ms after the first note.
    _ = run(looper, input, presses: [(first + 1920, .loop), (first + 4 * beat + 1920, .loop)])
    #expect(abs(looper.startMove + 1920 + lead) < close)
    #expect(abs(looper.length - 4 * beat) < close)
}

@Test func smartLoopStartsAtThePressInASoundWithoutANote() {
    let looper = smartLooper()
    let input = track(frames: 200000, notes: [24000], note: sine(110, seconds: 3.5))
    _ = run(looper, Array(input[..<100000]), presses: [(96000, .loop)])
    #expect(looper.state == .recording)
    _ = run(looper, Array(input[100000...]), from: 100000)
    #expect(looper.startMove == 0)
    #expect(looper.position == 200000 - 96000)
}

@Test func smartLoopStartsWithASoundThatSwells() {
    let looper = smartLooper()
    // A tone that takes two seconds to reach its level has no note.
    var input = [Float](repeating: 0, count: 240000)
    for (index, sample) in sine(220, seconds: 3.5).enumerated() { input[first + index] = sample * min(1, Float(index) / 96000) }
    _ = run(looper, input, presses: [(36000, .loop)])
    #expect(looper.state == .recording)
}

@Test func pressWhileTheLoopWaitsRecordsAtOnce() {
    let looper = smartLooper()
    _ = run(looper, [Float](repeating: 0, count: 96000), presses: [(36000, .loop), (60000, .loop)])
    #expect(looper.state == .recording)
    #expect(looper.position == 36000)
    let other = smartLooper()
    _ = run(other, [Float](repeating: 0, count: 96000), presses: [(36000, .loop), (60000, .stop)])
    #expect(other.state == .empty)
}

@Test func recordingShorterThanAQuarterSecondErasesItself() {
    let looper = smartLooper()
    _ = run(looper, phrase(beats: 2), presses: [(36000, .loop), (first + 6000, .loop)])
    #expect(looper.state == .empty)
}

/// A looper with snap that plays a loop of one second with a 110 Hz tone, after `frames` frames of input.
private func toneLoop() -> (looper: Looper, frames: Int) {
    let looper = smartLooper()
    let input = track(frames: first + 96000, notes: [first], note: sine(110, seconds: 2))
    _ = run(looper, input, presses: [(36000, .loop), (first - lead + 48000, .loop)])
    return (looper, input.count)
}

@Test func overdubThatStartsLateContainsItsNote() {
    let (looper, frames) = toneLoop()
    #expect(abs(looper.length - 48000) < close)
    // The note starts at frame 20000 of this block and the press comes 40 ms later.
    let note = pluck(330)
    let block = track(frames: 96000, notes: [20000], note: note)
    let position = (looper.position + 20000) % looper.length
    _ = run(looper, block, presses: [(frames + 21920, .loop), (frames + 60000, .loop)], from: frames)
    #expect(looper.layers == 2)
    // The loop with the layer, then the loop without it. The difference is the layer.
    var start = (position - looper.position + 2 * looper.length) % looper.length
    let with = run(looper, [Float](repeating: 0, count: start + 4800))
    looper.press(.undo)
    _ = run(looper, [Float](repeating: 0, count: looper.length - 4800 + 48000))
    start = (position - looper.position + 2 * looper.length) % looper.length
    let without = run(looper, [Float](repeating: 0, count: start + 4800))
    let layer = zip(with.suffix(4800), without.suffix(4800)).map { $0 - $1 }
    // The first 20 ms of the note are in the layer.
    var difference: Float = 0
    for index in 0..<960 { difference = max(difference, abs(layer[index] - note[index])) }
    #expect(difference < 0.02)
}

@Test func overdubWithoutSoundIsNotALayer() {
    let (looper, frames) = toneLoop()
    // The tone of the loop ends with this block. The overdub starts when the input is quiet again.
    _ = run(looper, [Float](repeating: 0, count: 150000), presses: [(frames + 96000, .loop), (frames + 140000, .loop)], from: frames)
    #expect(looper.state == .playing)
    #expect(looper.layers == 1)
    // With sound it is a layer.
    let block = track(frames: 60000, notes: [20000])
    _ = run(looper, block, presses: [(10000, .loop), (50000, .loop)])
    #expect(looper.layers == 2)
}

@Test func layerThatStartsBeforeItsFirstNoteKeepsItsLastNotes() {
    let (looper, frames) = toneLoop()
    // The press comes 0.2 s before a tone of half a second, and the next press at the end of the tone.
    let block = track(frames: 60000, notes: [19600], note: sine(440, seconds: 0.5))
    _ = run(looper, block, presses: [(frames + 10000, .loop), (frames + 43600, .loop)], from: frames)
    #expect(looper.layers == 2)
    #expect(looper.lastSize == looper.length / 2)
    // Two passes of the layer. The tone has no gap: its level stays the same in every 50 ms.
    let output = run(looper, [Float](repeating: 0, count: 144000)).suffix(looper.length)
    for part in 0..<20 {
        let slice = Array(output.dropFirst(part * 2400).prefix(2400))
        #expect(abs(amplitude(of: 440, in: slice + slice) - 0.5) < 0.05, "part \(part)")
    }
}

@Test func stopNearTheEndOfTheLoopWaitsForTheEnd() {
    let (looper, _) = toneLoop()
    let length = looper.length
    // To the frame 0.2 s before the end of the loop.
    _ = run(looper, [Float](repeating: 0, count: (2 * length - 9600 - looper.position) % length))
    looper.press(.stop)
    let output = run(looper, [Float](repeating: 0, count: 14400))
    // The loop plays at full level until 50 ms before its end.
    #expect(output[..<7000].map { abs($0) }.max()! > 0.45)
    #expect(output[4800..<7200].map { abs($0) }.max()! > 0.45)
    #expect(looper.state == .stopped)
    // After the end it is silent.
    #expect(output[10600...].allSatisfy { abs($0) < 0.001 })
}

@Test func stopInTheMiddleOfTheLoopStopsAtOnce() {
    let (looper, _) = toneLoop()
    let length = looper.length
    _ = run(looper, [Float](repeating: 0, count: (2 * length + 20000 - looper.position) % length))
    looper.press(.stop)
    let output = run(looper, [Float](repeating: 0, count: 6000))
    #expect(looper.state == .stopped)
    #expect(output[4500...].allSatisfy { abs($0) < 0.001 })
}

@Test func secondPressOfStopNearTheEndStopsAtOnce() {
    let (looper, _) = toneLoop()
    let length = looper.length
    _ = run(looper, [Float](repeating: 0, count: (2 * length - 9600 - looper.position) % length))
    looper.press(.stop)
    _ = run(looper, [Float](repeating: 0, count: 480))
    #expect(looper.state == .playing)
    looper.press(.stop)
    let output = run(looper, [Float](repeating: 0, count: 6000))
    #expect(looper.state == .stopped)
    #expect(output[4500...].allSatisfy { abs($0) < 0.001 })
}

@Test func smartLoopStartsAgainWithoutAClick() {
    let looper = smartLooper()
    let input = phrase(beats: 12)
    let end = first + 4 * beat
    let output = run(looper, input, presses: [(36000, .loop), (end + 1500, .loop)])
    // The largest step between two samples of the phrase is the attack of a note.
    var step: Float = 0
    for frame in 1..<input.count { step = max(step, abs(input[frame] - input[frame - 1])) }
    var loopStep: Float = 0
    for frame in (end + beat)..<output.count { loopStep = max(loopStep, abs(output[frame] - output[frame - 1])) }
    #expect(loopStep < step * 1.1)
}

@Test func mixerFindsTheNotesBeforeTheChannelStrips() {
    let mixer = Mixer(sampleRate: sampleRate, loopSeconds: 10)
    mixer.looper.snap = true
    let input = phrase(beats: 4)
    var left = [Float](repeating: 0, count: 480)
    var right = [Float](repeating: 0, count: 480)
    var frame = 0
    while frame + 480 <= input.count {
        if frame == 36000 { mixer.looper.press(.loop) }
        input.withUnsafeBufferPointer { mixer.process(input1: $0.baseAddress! + frame, input2: nil, left: &left, right: &right, count: 480) }
        if frame == 60000 { #expect(mixer.looper.state == .armed) }
        frame += 480
    }
    #expect(mixer.looper.state == .recording)
}
