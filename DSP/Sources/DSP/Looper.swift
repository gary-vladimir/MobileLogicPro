/// Loop recorder: records what the channel strips play and repeats it. The first recording sets the length of the loop. Each later recording (an overdub) is a new layer of the same length that plays with the loop.
///
/// The memory holds two values for each frame: the signal of the channel strips and their reverb send. The reverb runs on the loop while it plays, so the reverb of the last note continues over the point where the loop starts again.
///
/// With `snap` a press does not need exact timing. The looper listens for the starts of notes (see `NoteDetector`) and keeps the last third of a second of its input, so the loop can start before the press.
/// - The first recording starts with the first note after the press. With a note in the 120 ms before the press, it starts with that note.
/// - The first recording ends at the note next to the press, at most 120 ms before or after it. The loop plays from the press on. A note that comes after the press moves the end to that note.
/// - An overdub that starts up to 120 ms after its first note contains that note.
/// - An overdub without sound does not become a layer.
/// - A press of Stop in the last part of the loop stops the loop at its end.
/// A press without a note next to it does what it does without `snap`.
///
/// The UI thread calls `press` and writes `level`, `latency` and `snap`. The audio thread does everything else. Each value that both threads use is one machine word, so a read never sees a partial write.
public final class Looper {
    public enum State: Int, Sendable {
        case empty, recording, playing, overdubbing, stopped
        /// The looper waits for the first note. The first recording starts with it.
        case armed
    }

    /// The four buttons of the pedal, in their order on the pedal.
    public enum Button: Int, CaseIterable, Sendable {
        /// Starts the first recording, then switches between play and overdub.
        case loop
        /// Stops the loop, or starts it again from its first frame.
        case stop
        /// Removes the last layer, or brings it back.
        case undo
        /// Erases the loop.
        case clear
    }

    public static let maxLayers = 32

    /// Linear gain of the loop in the mix, 1 is the level of the recording.
    public var level: Float = 1
    /// Frames from the output of a loop frame to the input of a note that the player plays on it: the latency of the interface. An overdub moves its input this far back, so the layer is in time with the loop.
    public var latency = 0
    /// true moves the start and the end of a recording to the notes next to the presses.
    public var snap = false

    public private(set) var state = State.empty
    /// Frames of the loop. 0 until the first recording ends.
    public private(set) var length = 0
    /// During the first recording, the frames recorded so far. After that, the frame of the loop that plays.
    public private(set) var position = 0
    /// Recorded layers. The first recording is layer 1.
    public private(set) var layers = 0
    /// Layers that play. One less than `layers` after an undo.
    public private(set) var active = 0
    /// Frames from the press that started the first recording to the start of the loop. Negative when the loop starts before the press.
    public private(set) var startMove = 0
    /// Frames from the press that ended the first recording to the end of the loop. Negative when the loop ends before the press.
    public private(set) var endMove = 0
    /// Frames that the memory holds. Every layer uses as many frames as the loop is long.
    public let capacity: Int
    public let sampleRate: Float

    /// false when the memory has no room for one more layer.
    public var canOverdub: Bool { length > 0 && (active + 1) * length <= capacity && active < Self.maxLayers }

    /// Layer `n` starts at frame `n * length`. A frame is two values: signal, reverb send.
    private let buffer: UnsafeMutablePointer<Float>
    /// For each layer, the loop frame where its recording started and the frames recorded since, at most `length`. The other frames of the layer hold old audio and do not play.
    private let starts: UnsafeMutablePointer<Int>
    private let counts: UnsafeMutablePointer<Int>
    /// Number of presses of each button. `presses` belongs to the UI thread and `handled` to the audio thread.
    private let presses: UnsafeMutablePointer<Int>
    private let handled: UnsafeMutablePointer<Int>
    /// Gain of the input on its way to the memory, and gain of the loop. Both move over a few milliseconds, so a button makes no click.
    private var recordGain: Float = 0
    private var playGain: Float = 0
    /// Gain of the last layer. An undo fades the layer out and a redo fades it in.
    private var lastLayerGain: Float = 1
    /// Frames that the layer in recording moves its input back.
    private var shift = 0
    /// true from a press of Clear until the loop has faded out.
    private var clearing = false

    private let detector: NoteDetector
    /// The last frames of the input of the loop, two values for each frame.
    private let history: UnsafeMutablePointer<Float>
    private let historyMask: Int
    /// Number of frames processed. Frame `clock` is the next one.
    private var clock = 0
    /// A recording starts this far before its note, so it contains the start of the attack.
    private let lead: Int
    /// Largest distance between a press and the note that it moves to.
    private let reach: Int
    /// A press reaches the looper late: the Bluetooth link of the pedal and the audio block take about 30 ms.
    private let pressDelay: Int
    /// A shorter first recording is a mistake and erases itself.
    private let shortest: Int
    /// Step of the short fade at a start or an end that is at a note. Such a fade ends before the attack.
    private let fastFade: Float
    /// Step of the fade at a start or an end that is at a press: 10 ms at 48 kHz.
    private static let slowFade: Float = 0.002
    /// Frames before the end of the loop where a press of Stop waits for the end, and frames that the fade of a stop takes.
    private let lastPart: Int
    private let stopFade: Int

    /// The recording that runs started with `snap`.
    private var smart = false
    /// Frame of `clock` that is frame 0 of the loop.
    private var origin = 0
    /// The step of the fades at the start and at the end of the first recording.
    private var fadeStep = Looper.slowFade
    /// Number of notes that the looper has looked at.
    private var seenNotes = 0
    /// true while the start of the first recording can still move. `startAt` is the best start so far and `startNote` the number of its note, or -1 without a note. `startPress` is the moment that the player meant.
    private var startOpen = false
    private var startAt = 0
    private var startNote = -1
    private var startPress = 0
    private var startUntil = 0
    private var pressFrame = 0
    /// Frames in a row with sound while the looper waits for the first note.
    private var soundFrames = 0
    /// true while the end of the first recording can still move. The input goes to the memory until then, `recorded` frames so far.
    private var closing = false
    private var endAt = 0
    private var endNote = -1
    private var endPress = 0
    private var closeUntil = 0
    private var recorded = 0
    /// A press of Stop waits for the end of the loop.
    private var stopAtEnd = false
    /// The overdub that runs has recorded sound.
    private var heard = false

    public init(sampleRate: Float, seconds: Float) {
        self.sampleRate = sampleRate
        capacity = Int(seconds * sampleRate)
        buffer = .allocate(capacity: 2 * capacity)
        // The write makes the system supply every memory page now, so the audio thread never waits for one.
        buffer.initialize(repeating: 0, count: 2 * capacity)
        starts = .allocate(capacity: Self.maxLayers)
        counts = .allocate(capacity: Self.maxLayers)
        presses = .allocate(capacity: Button.allCases.count)
        handled = .allocate(capacity: Button.allCases.count)
        presses.initialize(repeating: 0, count: Button.allCases.count)
        handled.initialize(repeating: 0, count: Button.allCases.count)

        detector = NoteDetector(sampleRate: sampleRate)
        lead = Int(0.01 * sampleRate)
        reach = Int(0.12 * sampleRate)
        pressDelay = Int(0.03 * sampleRate)
        shortest = Int(0.25 * sampleRate)
        fastFade = 1 / (0.002 * sampleRate)
        lastPart = Int(0.3 * sampleRate)
        stopFade = Int(0.043 * sampleRate)
        // A third of a second, as a power of 2.
        var frames = 1
        while Float(frames) < 0.33 * sampleRate { frames *= 2 }
        historyMask = frames - 1
        history = .allocate(capacity: 2 * frames)
        history.initialize(repeating: 0, count: 2 * frames)
    }

    deinit {
        buffer.deallocate()
        starts.deallocate()
        counts.deallocate()
        presses.deallocate()
        handled.deallocate()
        history.deallocate()
    }

    /// One press of a pedal button or of its button on the screen. The audio thread acts on it at the start of its next block.
    public func press(_ button: Button) {
        presses[button.rawValue] &+= 1
    }

    /// Called on the audio thread once for each block.
    func handlePresses() {
        for button in Button.allCases {
            while handled[button.rawValue] != presses[button.rawValue] {
                handled[button.rawValue] &+= 1
                handle(button)
            }
        }
    }

    /// Takes the signal and the reverb send of the channel strips that the loop records. Returns the loop.
    @inline(__always)
    func process(signal: Float, send: Float) -> (signal: Float, send: Float) {
        process(signal: signal, send: send, input: signal)
    }

    /// `input` is the sum of the inputs of these channel strips before any processing. The looper finds the notes in it, so presets and effects do not change what it finds.
    @inline(__always)
    func process(signal: Float, send: Float, input: Float) -> (signal: Float, send: Float) {
        let frame = clock
        clock &+= 1
        if snap {
            detector.process(input, frame: frame)
            let slot = 2 * (frame & historyMask)
            history[slot] = signal
            history[slot + 1] = send
            if state == .armed {
                waitForNote(frame)
                return (0, 0)
            }
            if startOpen { followStart(frame) }
            if closing { followEnd(frame, signal, send) }
            if state == .overdubbing, !detector.quiet { heard = true }
        }
        if state == .empty || state == .armed { return (0, 0) }
        if state == .recording {
            recordGain += (1 - recordGain) * Self.slowFade
            buffer[2 * position] = signal * recordGain
            buffer[2 * position + 1] = send * recordGain
            position += 1
            if position == capacity {
                if startOpen { settleStart(now: clock) }
                if position == capacity { close() }
            }
            return (0, 0)
        }
        if stopAtEnd, length - position <= stopFade { stop() }
        let running = state != .stopped
        recordGain += ((state == .overdubbing ? 1 : 0) - recordGain) * Self.slowFade
        playGain += ((running ? 1 : 0) - playGain) * Self.slowFade
        if !running, playGain < 0.001, recordGain < 0.001 {
            // The fade is complete. The next start plays from the first frame.
            playGain = 0
            recordGain = 0
            position = 0
            if clearing { reset() }
            return (0, 0)
        }
        lastLayerGain += ((active == layers ? 1 : 0) - lastLayerGain) * Self.slowFade
        var loop: (signal: Float, send: Float) = (0, 0)
        for layer in 0..<layers {
            var offset = position - starts[layer]
            if offset < 0 { offset += length }
            if offset < counts[layer] {
                let index = 2 * (layer * length + position)
                let gain = layer == layers - 1 ? lastLayerGain : 1
                loop.signal += buffer[index] * gain
                loop.send += buffer[index + 1] * gain
            }
        }
        // After the recording stops, the input fades out into the layer. The end of the first recording so continues into the start of the loop, and the point where the loop starts again makes no click.
        if recordGain > 0.001 {
            let layer = layers - 1
            var frame = position - shift
            if frame < 0 { frame += length }
            var offset = frame - starts[layer]
            if offset < 0 { offset += length }
            let index = 2 * (layer * length + frame)
            if offset < counts[layer] {
                buffer[index] += signal * recordGain
                buffer[index + 1] += send * recordGain
            } else if offset == counts[layer] {
                buffer[index] = signal * recordGain
                buffer[index + 1] = send * recordGain
                counts[layer] += 1
            }
        }
        position += 1
        if position == length { position = 0 }
        let gain = playGain * level
        return (loop.signal * gain, loop.send * gain)
    }

    private func handle(_ button: Button) {
        // A press during the fade of a clear ends the fade.
        if clearing { reset() }
        if closing { settleEnd() }
        let waiting = stopAtEnd
        stopAtEnd = false
        switch (button, state) {
        case (.loop, .empty) where capacity > 0:
            if snap { arm() } else { record() }
        case (.loop, .armed):
            record()
        case (.stop, .armed), (.undo, .armed), (.clear, .armed):
            reset()
        case (.loop, .recording):
            if smart { finish(stops: false) } else { close() }
        case (.loop, .playing):
            overdub()
        case (.loop, .overdubbing):
            state = .playing
            dropSilentLayer()
        case (.loop, .stopped), (.stop, .stopped):
            state = .playing
        case (.stop, .recording):
            if smart {
                finish(stops: true)
            } else {
                close()
                if state == .playing {
                    state = .stopped
                    playGain = 0
                }
            }
        case (.stop, .playing), (.stop, .overdubbing):
            // In the last part of the loop the stop waits for the end, so the last notes play. A second press stops at once.
            if snap, !waiting, length - position <= min(lastPart, length / 4) {
                stopAtEnd = true
            } else {
                stop()
            }
        case (.undo, .recording), (.clear, .recording):
            reset()
        case (.undo, .overdubbing):
            state = .playing
            active = layers - 1
        case (.undo, .playing), (.undo, .stopped):
            if active < layers {
                active = layers
            } else if layers > 1 {
                active = layers - 1
            }
        case (.clear, .playing), (.clear, .overdubbing), (.clear, .stopped):
            state = .stopped
            clearing = true
        default:
            break
        }
    }

    /// Starts the first recording at the press.
    private func record() {
        state = .recording
        layers = 1
        active = 1
        starts[0] = 0
        counts[0] = 0
        shift = 0
        lastLayerGain = 1
        position = 0
        recordGain = 0
        fadeStep = Self.slowFade
        smart = snap
        origin = clock
        startOpen = false
        startMove = 0
        endMove = 0
    }

    /// A press of the loop button with `snap`. The recording starts with the note next to the press. Without a note and without sound it waits for the first note.
    private func arm() {
        let press = clock - pressDelay
        pressFrame = clock
        seenNotes = detector.notes
        startPress = press
        let note = detector.note
        if abs(note - press) <= reach, note <= clock {
            begin(at: note - lead, note: detector.notes, now: clock)
            startUntil = max(press + reach, note) + detector.settleFrames
        } else if detector.quiet {
            state = .armed
            soundFrames = 0
            startMove = 0
            endMove = 0
        } else {
            begin(at: clock, note: -1, now: clock)
            startUntil = press + reach + detector.settleFrames
        }
    }

    /// One frame while the looper waits for the first note. A sound without a clear start, for example a swell, also starts the recording.
    private func waitForNote(_ frame: Int) {
        if detector.notes != seenNotes {
            seenNotes = detector.notes
            startPress = detector.note
            begin(at: detector.note - lead, note: detector.notes, now: frame + 1)
            startUntil = frame + 1 + detector.settleFrames
        } else if detector.quiet {
            soundFrames = 0
        } else {
            // A short crackle is not a sound: the input must stay over its noise for 10 ms.
            soundFrames += 1
            if soundFrames >= lead {
                startPress = frame + 1 - lead
                begin(at: frame + 1 - 2 * lead, note: -1, now: frame + 1)
                startUntil = frame + 1 + reach + detector.settleFrames
            }
        }
    }

    /// Starts the first recording at the frame `start`, which is not later than `now`. The frames from `start` to `now` come from the history. The start can still move until `startUntil`.
    private func begin(at start: Int, note: Int, now: Int) {
        // The memory keeps room for the frame that follows.
        let count = max(0, min(now - start, historyMask, capacity - 1))
        let start = now - count
        for index in 0..<count {
            let slot = 2 * ((start + index) & historyMask)
            buffer[2 * index] = history[slot]
            buffer[2 * index + 1] = history[slot + 1]
        }
        state = .recording
        layers = 1
        active = 1
        starts[0] = 0
        counts[0] = 0
        shift = 0
        lastLayerGain = 1
        position = count
        // The fade at the start is applied when the start is final.
        recordGain = 1
        smart = true
        origin = start
        startOpen = true
        startAt = start
        startNote = note
        startMove = start - pressFrame
        endMove = 0
    }

    /// One frame while the start of the first recording can still move: the note of the start grows, or a note arrives that is nearer to the press.
    private func followStart(_ frame: Int) {
        let notes = detector.notes
        if notes == startNote {
            startAt = detector.note - lead
        } else if notes != seenNotes {
            let note = detector.note
            if abs(note - startPress) <= reach, startNote < 0 || abs(note - startPress) < abs(startAt + lead - startPress) {
                startNote = notes
                startAt = note - lead
            }
        }
        seenNotes = notes
        if frame + 1 >= startUntil { settleStart(now: frame + 1) }
    }

    /// Moves the recording to its final start and fades it in.
    private func settleStart(now: Int) {
        startOpen = false
        let target = min(max(startAt, now - historyMask), now - 1)
        let move = target - origin
        if move > 0, move < position {
            buffer.update(from: buffer + 2 * move, count: 2 * (position - move))
            position -= move
            origin = target
        } else if move < 0, position - move < capacity {
            (buffer - 2 * move).update(from: buffer, count: 2 * position)
            for index in 0..<(-move) {
                let slot = 2 * ((target + index) & historyMask)
                buffer[2 * index] = history[slot]
                buffer[2 * index + 1] = history[slot + 1]
            }
            position -= move
            origin = target
        }
        startMove = origin - pressFrame
        fadeStep = startNote >= 0 ? fastFade : Self.slowFade
        var gain: Float = 0
        for index in 0..<min(position, Int(6 / fadeStep)) {
            gain += (1 - gain) * fadeStep
            buffer[2 * index] *= gain
            buffer[2 * index + 1] *= gain
        }
    }

    /// A press that ends the first recording with `snap`. The loop ends at the note next to the press, or at the press. The loop plays at once. The end can still move until `closeUntil`.
    private func finish(stops: Bool) {
        let now = clock
        if startOpen { settleStart(now: now) }
        guard now - origin >= shortest else { return reset() }
        let press = now - pressDelay
        endPress = press
        seenNotes = detector.notes
        endAt = now
        endNote = -1
        let note = detector.note
        if abs(note - press) <= reach, note - lead <= now, note - lead - origin >= shortest {
            endAt = note - lead
            endNote = detector.notes
        }
        length = endAt - origin
        counts[0] = length
        recorded = position
        position = (now - endAt) % length
        // A loop that is already under way fades in.
        playGain = position == 0 && !stops ? 1 : 0
        recordGain = 0
        state = stops ? .stopped : .playing
        closing = true
        closeUntil = max(press + reach + detector.settleFrames, endAt + Int(6 / fadeStep))
        endMove = endAt - now
    }

    /// One frame while the end of the first recording can still move. The input still goes to the memory after the loop, so a later end has its audio.
    private func followEnd(_ frame: Int, _ signal: Float, _ send: Float) {
        if recorded < capacity {
            buffer[2 * recorded] = signal
            buffer[2 * recorded + 1] = send
            recorded += 1
        }
        let notes = detector.notes
        if notes == endNote {
            // The note of the end grows. A move of less than 2 ms is not worth a jump of the loop.
            let end = detector.note - lead
            if abs(end - endAt) >= lead / 5 { moveEnd(to: end, frame) }
        } else if notes != seenNotes {
            let note = detector.note
            if abs(note - endPress) <= reach, endNote < 0 || abs(note - endPress) < abs(endAt + lead - endPress) {
                endNote = notes
                moveEnd(to: note - lead, frame)
            }
        }
        seenNotes = notes
        if frame + 1 >= closeUntil { settleEnd() }
    }

    private func moveEnd(to end: Int, _ frame: Int) {
        guard end - origin >= shortest, end <= frame, end - origin <= recorded else { return }
        endAt = end
        length = end - origin
        counts[0] = length
        position = (frame - end) % length
        if state == .playing { playGain = 0 }
        closeUntil = max(closeUntil, end + Int(6 / fadeStep))
        endMove = end - (endPress + pressDelay)
    }

    /// The end is final. The frames after the end fade out into the start of the loop, so the point where the loop starts again makes no click.
    private func settleEnd() {
        closing = false
        var gain: Float = 1
        for index in 0..<max(0, min(Int(6 / fadeStep), recorded - length, length)) {
            gain -= gain * fadeStep
            buffer[2 * index] += buffer[2 * (length + index)] * gain
            buffer[2 * index + 1] += buffer[2 * (length + index) + 1] * gain
        }
    }

    /// Ends the first recording. Its length is the length of the loop.
    private func close() {
        guard position > 0 else { return reset() }
        length = position
        counts[0] = length
        position = 0
        playGain = 1
        state = .playing
        if smart {
            // The memory is full, so no frames after the end exist for a fade.
            recordGain = 0
            endMove = 0
        }
    }

    /// Starts a new layer. A layer that an undo removed is erased.
    private func overdub() {
        guard canOverdub else { return }
        shift = min(max(latency, 0), length)
        var frame = position - shift
        if frame < 0 { frame += length }
        // A press shortly after a note: the layer starts before the press, with that note.
        var early = 0
        if snap {
            let note = detector.note
            if abs(note - (clock - pressDelay)) <= reach, note <= clock {
                early = min(clock - (note - lead), length - 1, historyMask)
            }
        }
        var start = frame - early
        if start < 0 { start += length }
        let layer = active
        starts[layer] = start
        counts[layer] = early
        var gain: Float = 0
        for index in 0..<early {
            gain += (1 - gain) * fastFade
            let slot = 2 * ((clock - early + index) & historyMask)
            var at = start + index
            if at >= length { at -= length }
            buffer[2 * (layer * length + at)] = history[slot] * gain
            buffer[2 * (layer * length + at) + 1] = history[slot + 1] * gain
        }
        layers = active + 1
        active = layers
        recordGain = gain
        lastLayerGain = 1
        heard = early > 0
        state = .overdubbing
    }

    /// An overdub without sound is not a layer: it would use memory and one step of Undo.
    private func dropSilentLayer() {
        guard snap, !heard, layers > 1, active == layers else { return }
        layers -= 1
        active = layers
        recordGain = 0
    }

    private func stop() {
        let overdubbed = state == .overdubbing
        state = .stopped
        stopAtEnd = false
        if overdubbed { dropSilentLayer() }
    }

    private func reset() {
        state = .empty
        length = 0
        position = 0
        layers = 0
        active = 0
        recordGain = 0
        playGain = 0
        clearing = false
        smart = false
        startOpen = false
        closing = false
        stopAtEnd = false
    }
}
