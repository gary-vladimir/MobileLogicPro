import Foundation
import Testing
@testable import DSP

/// Sends one block to the looper and returns the loop signal.
private func run(_ looper: Looper, _ input: [Float]) -> [Float] {
    looper.handlePresses()
    return input.map { looper.process(signal: $0, send: 0).signal }
}

private func silence(_ count: Int) -> [Float] { [Float](repeating: 0, count: count) }

private func maxDifference(_ a: some Collection<Float>, _ b: some Collection<Float>) -> Float {
    zip(a, b).map { abs($0 - $1) }.max()!
}

/// A looper that plays a loop of one second with a 220 Hz tone.
private func loopOfOneSecond(seconds: Float = 4) -> Looper {
    let looper = Looper(sampleRate: sampleRate, seconds: seconds)
    looper.press(.loop)
    _ = run(looper, sine(220, seconds: 1))
    looper.press(.loop)
    return looper
}

@Test func loopRepeatsTheRecording() {
    let looper = Looper(sampleRate: sampleRate, seconds: 4)
    let input = sine(220, seconds: 1)
    looper.press(.loop)
    #expect(run(looper, input).allSatisfy { $0 == 0 })
    #expect(looper.state == .recording)
    looper.press(.loop)
    let first = run(looper, silence(48000))
    let second = run(looper, silence(48000))
    #expect(looper.state == .playing)
    #expect(looper.length == 48000)
    // The first 100 ms of the recording fade in.
    #expect(maxDifference(first[5000...], input[5000...]) < 0.0001)
    #expect(first == second)
}

@Test func loopStartsAgainWithoutAClick() {
    let looper = Looper(sampleRate: sampleRate, seconds: 4)
    // The recording ends at a peak of the 100 Hz tone, the worst point for a click. The player continues to play after the press.
    let frames = 48120
    let tone = sine(100, seconds: 2)
    looper.press(.loop)
    _ = run(looper, Array(tone[..<frames]))
    looper.press(.loop)
    let output = run(looper, Array(tone[frames...]) + silence(48000))
    #expect(abs(output[frames - 1]) > 0.49)
    // The largest step of the tone between two samples is 0.0065.
    #expect(abs(output[frames] - output[frames - 1]) < 0.01)
}

@Test func overdubAddsALayerAndUndoRemovesIt() {
    let looper = loopOfOneSecond()
    _ = run(looper, silence(48000))
    looper.press(.loop)
    _ = run(looper, sine(330, seconds: 1))
    #expect(looper.state == .overdubbing)
    looper.press(.loop)
    let both = run(looper, silence(48000))
    #expect(looper.state == .playing)
    #expect(looper.layers == 2)
    #expect(abs(amplitude(of: 220, in: both) - 0.5) < 0.01)
    #expect(abs(amplitude(of: 330, in: both) - 0.5) < 0.01)

    looper.press(.undo)
    let undone = run(looper, silence(48000))
    #expect(looper.active == 1)
    #expect(abs(amplitude(of: 220, in: undone) - 0.5) < 0.01)
    #expect(amplitude(of: 330, in: undone) < 0.001)
    // The layer fades out, so the undo makes no click.
    #expect(abs(undone[0] - both[0]) < 0.01)

    looper.press(.undo)
    let redone = run(looper, silence(48000))
    #expect(looper.active == 2)
    #expect(abs(amplitude(of: 330, in: redone) - 0.5) < 0.01)
}

@Test func overdubAfterUndoReplacesTheLayer() {
    let looper = loopOfOneSecond()
    looper.press(.loop)
    _ = run(looper, sine(330, seconds: 1))
    looper.press(.undo)
    _ = run(looper, silence(48000))
    looper.press(.loop)
    _ = run(looper, sine(550, seconds: 1))
    looper.press(.loop)
    let output = run(looper, silence(48000))
    #expect(looper.layers == 2)
    #expect(amplitude(of: 330, in: output) < 0.001)
    #expect(abs(amplitude(of: 550, in: output) - 0.5) < 0.01)
}

@Test(arguments: [0, 1301]) func overdubMovesItsInputBackByTheLatency(inputDelay: Int) {
    let looper = Looper(sampleRate: sampleRate, seconds: 4)
    looper.latency = 480
    looper.inputDelay = inputDelay
    looper.press(.loop)
    _ = run(looper, silence(24000))
    looper.press(.loop)
    _ = run(looper, silence(1000))
    // The loop plays `inputDelay` frames ahead of its input. The click reaches the input while the loop plays frame 3000 + inputDelay, so the player played it on frame 3000 - 480.
    var click = silence(24000)
    click[2000] = 1
    looper.press(.loop)
    _ = run(looper, click)
    looper.press(.loop)
    let output = run(looper, silence(24000))
    let loudest = output.indices.max { abs(output[$0]) < abs(output[$1]) }!
    #expect(abs(output[loudest]) > 0.9)
    // The output starts at frame 1000 + inputDelay of the loop.
    #expect((1000 + inputDelay + loudest) % 24000 == 3000 - 480)
}

@Test func stopFadesOutAndTheNextStartPlaysFromTheFirstFrame() {
    let input = sine(220, seconds: 1)
    let looper = loopOfOneSecond()
    let playing = run(looper, silence(10000))
    looper.press(.stop)
    let fade = run(looper, silence(10000))
    #expect(looper.state == .stopped)
    #expect(abs(fade[0] - playing[9999]) < 0.02)
    #expect(fade[5000...].allSatisfy { abs($0) < 0.001 })
    #expect(fade[9999] == 0)
    #expect(looper.position == 0)

    looper.press(.stop)
    let again = run(looper, silence(48000))
    #expect(looper.state == .playing)
    #expect(maxDifference(again[6000...], input[6000...]) < 0.0001)
}

@Test func stopEndsTheFirstRecordingWithoutPlaying() {
    let looper = Looper(sampleRate: sampleRate, seconds: 4)
    looper.press(.loop)
    _ = run(looper, sine(220, seconds: 1))
    looper.press(.stop)
    #expect(run(looper, silence(48000)).allSatisfy { $0 == 0 })
    #expect(looper.state == .stopped)
    #expect(looper.length == 48000)
    looper.press(.loop)
    #expect(abs(amplitude(of: 220, in: run(looper, silence(48000))) - 0.5) < 0.01)
}

@Test func clearErasesTheLoopAndTheNextLoopHasItsOwnLength() {
    let looper = loopOfOneSecond()
    _ = run(looper, silence(1000))
    looper.press(.clear)
    _ = run(looper, silence(10000))
    #expect(looper.state == .empty)
    #expect(looper.layers == 0)

    looper.press(.loop)
    // 440 Hz and 220 Hz both have a whole number of periods in the part that the test measures.
    _ = run(looper, sine(440, seconds: 0.5))
    looper.press(.loop)
    let output = run(looper, silence(24000))
    #expect(looper.length == 24000)
    #expect(abs(amplitude(of: 440, in: output) - 0.5) < 0.01)
    #expect(amplitude(of: 220, in: output) < 0.001)
}

@Test func undoCancelsTheFirstRecording() {
    let looper = Looper(sampleRate: sampleRate, seconds: 4)
    looper.press(.loop)
    _ = run(looper, sine(220, seconds: 0.5))
    looper.press(.undo)
    _ = run(looper, silence(100))
    #expect(looper.state == .empty)
}

/// The memory of a layer keeps the audio of the loop before. A short overdub writes only a part of the layer, and the rest must stay silent.
@Test func shortOverdubDoesNotPlayOldMemory() {
    let looper = loopOfOneSecond()
    looper.press(.loop)
    _ = run(looper, sine(330, seconds: 1))
    looper.press(.clear)
    _ = run(looper, silence(10000))

    looper.press(.loop)
    _ = run(looper, silence(48000))
    looper.press(.loop)
    _ = run(looper, silence(5000))
    looper.press(.loop)
    _ = run(looper, silence(1000))
    looper.press(.loop)
    #expect(looper.layers == 2)
    #expect(run(looper, silence(96000)).allSatisfy { $0 == 0 })
}

@Test func recordingEndsWhenTheMemoryIsFull() {
    let looper = Looper(sampleRate: sampleRate, seconds: 1)
    looper.press(.loop)
    _ = run(looper, sine(220, seconds: 1.5))
    #expect(looper.state == .playing)
    #expect(looper.length == 48000)
    // The memory has no room for a layer, so the press changes nothing.
    #expect(!looper.canOverdub)
    looper.press(.loop)
    _ = run(looper, silence(100))
    #expect(looper.state == .playing)
    #expect(looper.layers == 1)
}

@Test func memoryLimitsTheNumberOfLayers() {
    let looper = Looper(sampleRate: sampleRate, seconds: 1)
    looper.press(.loop)
    _ = run(looper, silence(19200))
    looper.press(.loop)
    #expect(run(looper, silence(100)).count == 100)
    #expect(looper.canOverdub)
    looper.press(.loop)
    _ = run(looper, silence(19200))
    looper.press(.loop)
    _ = run(looper, silence(100))
    #expect(looper.layers == 2)
    #expect(!looper.canOverdub)
}

@Test func overdubEndsWhenTheMemoryIsFull() {
    let looper = Looper(sampleRate: sampleRate, seconds: 1)
    looper.press(.loop)
    _ = run(looper, silence(12000))
    looper.press(.loop)
    looper.press(.loop)
    _ = run(looper, silence(40000))
    #expect(looper.state == .playing)
    #expect(looper.layers == 2)
    #expect(looper.lastSize == 36000)
    #expect(!looper.canOverdub)
}

@Test func shortOverdubRepeatsWithItsOwnLength() {
    let looper = loopOfOneSecond()
    looper.press(.loop)
    let recording = run(looper, sine(440, seconds: 0.5))
    looper.press(.loop)
    _ = run(looper, silence(24000))
    let output = run(looper, silence(48000))
    #expect(looper.layers == 2)
    #expect(looper.lastSize == 24000)
    // A layer does not play while it records.
    #expect(amplitude(of: 440, in: recording) < 0.001)
    #expect(abs(amplitude(of: 440, in: Array(output[..<24000])) - 0.5) < 0.01)
    #expect(abs(amplitude(of: 440, in: Array(output[24000...])) - 0.5) < 0.01)
    #expect(abs(amplitude(of: 220, in: output) - 0.5) < 0.01)
}

/// A press of a foot is not exact: 40 ms before or after the half of the loop still gives a layer of half the loop.
@Test(arguments: [22080, 25920]) func layerTakesTheLengthNearestToItsPresses(frames: Int) {
    let looper = loopOfOneSecond()
    let input = sine(440, seconds: 0.5) + silence(24000)
    looper.press(.loop)
    _ = run(looper, Array(input[..<frames]))
    looper.press(.loop)
    _ = run(looper, Array(input[frames...]))
    let output = run(looper, silence(48000))
    #expect(looper.lastSize == 24000)
    #expect(abs(amplitude(of: 440, in: Array(output[..<24000])) - 0.5) < 0.01)
    #expect(abs(amplitude(of: 440, in: Array(output[24000...])) - 0.5) < 0.01)
    // The layer starts again without a click. The largest step of the two tones between two samples is 0.043.
    #expect(abs(output[24000] - output[23999]) < 0.06)
}

@Test func layerRecordsUntilItsEndAfterAnEarlyPress() {
    let looper = loopOfOneSecond()
    let tone = sine(440, seconds: 0.5)
    looper.press(.loop)
    _ = run(looper, Array(tone[..<19200]))
    looper.press(.loop)
    _ = run(looper, Array(tone[19200...]) + silence(24000))
    let output = run(looper, silence(24000))
    // The part of the layer after the press.
    #expect(abs(amplitude(of: 440, in: Array(output[19200...])) - 0.5) < 0.01)
}

@Test func longOverdubPlaysOverTwoLoops() {
    let looper = loopOfOneSecond()
    looper.press(.loop)
    _ = run(looper, sine(440, seconds: 1) + sine(660, seconds: 1))
    looper.press(.loop)
    let output = run(looper, silence(192000))
    #expect(looper.lastSize == 96000)
    for cycle in [0, 96000] {
        let first = Array(output[cycle..<(cycle + 48000)])
        let second = Array(output[(cycle + 48000)..<(cycle + 96000)])
        #expect(abs(amplitude(of: 440, in: first) - 0.5) < 0.01)
        #expect(amplitude(of: 660, in: first) < 0.001)
        #expect(abs(amplitude(of: 660, in: second) - 0.5) < 0.01)
        #expect(amplitude(of: 440, in: second) < 0.001)
        #expect(abs(amplitude(of: 220, in: second) - 0.5) < 0.01)
    }
}

@Test func shortLayerStaysInTimeWithTheLoop() {
    let looper = Looper(sampleRate: sampleRate, seconds: 4)
    looper.press(.loop)
    _ = run(looper, silence(48000))
    looper.press(.loop)
    _ = run(looper, silence(10000))
    // The click is frame 3000 of a layer that starts at frame 10000 of the loop.
    var click = silence(24000)
    click[3000] = 1
    looper.press(.loop)
    _ = run(looper, click)
    looper.press(.loop)
    // The output starts at frame 34000 of the loop. The click plays at frame 13000 and at frame 37000 of each pass.
    let output = run(looper, silence(96000))
    let clicks = output.indices.filter { abs(output[$0]) > 0.5 }
    #expect(clicks == [3000, 27000, 51000, 75000])
}

@Test func startAfterAStopPlaysTheLongLayerFromItsStart() {
    let looper = loopOfOneSecond()
    _ = run(looper, silence(48000))
    looper.press(.loop)
    _ = run(looper, sine(440, seconds: 1) + sine(660, seconds: 1))
    looper.press(.loop)
    _ = run(looper, silence(30000))
    looper.press(.stop)
    _ = run(looper, silence(10000))
    looper.press(.stop)
    let output = run(looper, silence(48000))
    #expect(looper.position == 0)
    #expect(abs(amplitude(of: 440, in: output) - 0.5) < 0.01)
    #expect(amplitude(of: 660, in: output) < 0.001)
}

@Test func overdubAfterUndoOfALongLayerUsesItsMemory() {
    let looper = loopOfOneSecond(seconds: 3)
    looper.press(.loop)
    _ = run(looper, sine(660, seconds: 2))
    looper.press(.loop)
    _ = run(looper, silence(100))
    #expect(!looper.canOverdub)
    looper.press(.undo)
    _ = run(looper, silence(95900))
    #expect(looper.canOverdub)
    looper.press(.loop)
    _ = run(looper, sine(440, seconds: 0.5))
    looper.press(.loop)
    _ = run(looper, silence(24000))
    let output = run(looper, silence(48000))
    #expect(looper.layers == 2)
    #expect(looper.lastSize == 24000)
    #expect(amplitude(of: 660, in: output) < 0.001)
    #expect(abs(amplitude(of: 440, in: Array(output[..<24000])) - 0.5) < 0.01)
    #expect(abs(amplitude(of: 440, in: Array(output[24000...])) - 0.5) < 0.01)
}

@Test func looperWithoutMemoryStaysEmpty() {
    let looper = Looper(sampleRate: sampleRate, seconds: 0)
    looper.press(.loop)
    _ = run(looper, silence(100))
    #expect(looper.state == .empty)
}
