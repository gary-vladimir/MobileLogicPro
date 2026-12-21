/// Loop recorder: records what the channel strips play and repeats it. The first recording sets the length of the loop. Each later recording (an overdub) is a new layer that plays with the loop.
///
/// A layer has its own length and repeats with it: a quarter of the loop, a half of the loop, or 1, 2, 3 or more times the loop. The layer takes the length nearest to the time between its two presses. These lengths keep every layer in time with the loop. After a press that comes before the end of the layer, the layer records until its end. A layer does not play while it records.
///
/// The memory holds two values for each frame: the signal of the channel strips and their reverb send. The reverb runs on the loop while it plays, so the reverb of the last note continues over the point where the loop starts again.
///
/// With `snap` a press does not need exact timing. The looper listens for the starts of notes (see `NoteDetector`) and keeps the last third of a second of its input, so the loop can start before the press.
/// - The first recording starts with the first note after the press. With a note in the 120 ms before the press, it starts with that note.
/// - The first recording ends at the note next to the press, at most 120 ms before or after it. The loop plays from the press on. A note that comes after the press moves the end to that note.
/// - An overdub that starts up to 120 ms after its first note contains that note.
/// - An overdub that starts before its first note and is longer than its length starts later, at its first note at most. So it keeps its last notes.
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
    /// Frames that the mixer delays the input of the loop while the loop records the karaoke microphone, so the other inputs are as late as that microphone. The loop plays this far ahead of its input, so it stays in time with the player. The mixer writes it for each block.
    public var inputDelay = 0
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
    /// Frames that the overdub in recording has taken from the input.
    public private(set) var taken = 0
    /// Frames that the memory holds. The layers are in the memory one after the other.
    public let capacity: Int
    public let sampleRate: Float

    /// false when the memory has no room for one more layer as long as the loop.
    public var canOverdub: Bool { length > 0 && used + length <= capacity && active < Self.maxLayers }
    /// Frames of the last layer that plays. 0 while that layer has no length yet.
    public var lastSize: Int { active > 0 ? sizes[active - 1] : 0 }

    /// A frame is two values: signal, reverb send.
    private let buffer: UnsafeMutablePointer<Float>
    /// For each layer: its first frame in the memory, its length, the loop time of its first frame (less than its length), and the frames recorded so far. The frames after these hold old audio and do not play.
    private let offsets: UnsafeMutablePointer<Int>
    private let sizes: UnsafeMutablePointer<Int>
    private let phases: UnsafeMutablePointer<Int>
    private let counts: UnsafeMutablePointer<Int>
    /// Frames of the memory that the layers that play use.
    private var used = 0
    /// Frames that the loop has played since its first frame. A stop sets it back. Layer `n` plays its frame `(time - phases[n]) % sizes[n]`.
    private var time = 0
    /// The layer in recording has no length yet. It gets one when its recording ends.
    private var open = false
    /// The press came before the end of the layer, so the layer records until its end.
    private var tail = false
    /// Loop time of the first frame of the layer in recording.
    private var layerStart = 0
    /// Number of presses of each button. `presses` belongs to the UI thread and `handled` to the audio thread.
    private let presses: UnsafeMutablePointer<Int>
    private let handled: UnsafeMutablePointer<Int>
    /// Gain of the input on its way to the memory, and gain of the loop. Both move over a few milliseconds, so a button makes no click.
    private var recordGain: Float = 0
    private var playGain: Float = 0
    /// Gain of the last layer. An undo fades the layer out and a redo fades it in.
    private var lastLayerGain: Float = 1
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
    /// Frame of the overdub that runs where its first note starts, or -1 without a note.
    private var firstNote = -1

    public init(sampleRate: Float, seconds: Float) {
        self.sampleRate = sampleRate
        capacity = Int(seconds * sampleRate)
        buffer = .allocate(capacity: 2 * capacity)
        // The write makes the system supply every memory page now, so the audio thread never waits for one.
        buffer.initialize(repeating: 0, count: 2 * capacity)
        offsets = .allocate(capacity: Self.maxLayers)
        sizes = .allocate(capacity: Self.maxLayers)
        phases = .allocate(capacity: Self.maxLayers)
        sizes.initialize(repeating: 0, count: Self.maxLayers)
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
        offsets.deallocate()
        sizes.deallocate()
        phases.deallocate()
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
            if state == .overdubbing {
                if !detector.quiet { heard = true }
                if firstNote < 0, detector.notes != seenNotes { firstNote = max(0, taken + detector.note - lead - frame) }
            }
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
        playGain += ((running ? 1 : 0) - playGain) * Self.slowFade
        if !running, playGain < 0.001, recordGain < 0.001 {
            // The fade is complete. The next start plays from the first frame.
            playGain = 0
            recordGain = 0
            rewind()
            if clearing { reset() }
            return (0, 0)
        }
        lastLayerGain += ((active == layers ? 1 : 0) - lastLayerGain) * Self.slowFade
        var loop: (signal: Float, send: Float) = (0, 0)
        for layer in 0..<(open ? layers - 1 : layers) {
            let size = sizes[layer]
            var frame = (time - phases[layer]) % size
            if frame < 0 { frame += size }
            if frame < counts[layer] {
                let index = 2 * (offsets[layer] + frame)
                let gain = layer == layers - 1 ? lastLayerGain : 1
                loop.signal += buffer[index] * gain
                loop.send += buffer[index + 1] * gain
            }
        }
        recordGain += ((state == .overdubbing || (tail && running) ? 1 : 0) - recordGain) * Self.slowFade
        if recordGain > 0.001 {
            let layer = layers - 1
            let size = open ? capacity - offsets[layer] : sizes[layer]
            if taken < size {
                let index = 2 * (offsets[layer] + taken)
                buffer[index] = signal * recordGain
                buffer[index + 1] = send * recordGain
                taken += 1
                counts[layer] = taken
                if taken == size {
                    tail = false
                    // The memory is full.
                    if open {
                        state = .playing
                        closeLayer()
                    }
                }
            } else {
                // After its end the layer fades out into its start. So the point where the layer starts again makes no click.
                let index = 2 * (offsets[layer] + (taken - size) % size)
                buffer[index] += signal * recordGain
                buffer[index + 1] += send * recordGain
                taken += 1
            }
        }
        time += 1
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
            closeLayer()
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
            if closeLayer() { hide() }
        case (.undo, .playing), (.undo, .stopped):
            if active < layers {
                active = layers
                used = offsets[active - 1] + sizes[active - 1]
            } else if layers > 1 {
                hide()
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
        prepare()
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

    /// The values of the first layer before it has a length.
    private func prepare() {
        offsets[0] = 0
        phases[0] = 0
        sizes[0] = 0
        counts[0] = 0
        used = 0
        time = 0
        open = false
        tail = false
        lastLayerGain = 1
    }

    /// The first recording has its length. The length is a multiple of 4 frames, so a quarter of the loop is a whole number of frames and a short layer stays in time.
    private func setLength(_ frames: Int) {
        length = frames
        sizes[0] = frames
        counts[0] = frames
        used = frames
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
        prepare()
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
        endAt -= (endAt - origin) & 3
        setLength(endAt - origin)
        recorded = position
        time = now - endAt + inputDelay
        position = time % length
        // A loop that is already under way fades in.
        playGain = position < 4 && !stops ? 1 : 0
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
        let end = end - ((end - origin) & 3)
        guard end - origin >= shortest, end <= frame, end - origin <= recorded else { return }
        endAt = end
        setLength(end - origin)
        time = frame - end + inputDelay
        position = time % length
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
        guard position >= 4 else { return reset() }
        let frames = position & ~3
        // The frames after the last multiple of 4 go to the start of the loop, where the input continues.
        for index in 0..<(position - frames) {
            buffer[2 * index] += buffer[2 * (frames + index)]
            buffer[2 * index + 1] += buffer[2 * (frames + index) + 1]
        }
        setLength(frames)
        taken = position
        time = inputDelay
        position = time % length
        // A loop that starts after its first frame fades in.
        playGain = position < 4 ? 1 : 0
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
        // The layer moves its input back by the latency and the input delay, so it is in time with the loop.
        let shift = min(max(latency + inputDelay, 0), length)
        // A press shortly after a note: the layer starts before the press, with that note.
        var early = 0
        if snap {
            let note = detector.note
            if abs(note - (clock - pressDelay)) <= reach, note <= clock {
                early = min(clock - (note - lead), length - 1, historyMask)
            }
        }
        let layer = active
        offsets[layer] = used
        sizes[layer] = 0
        counts[layer] = 0
        layerStart = time - shift - early
        var gain: Float = 0
        for index in 0..<early {
            gain += (1 - gain) * fastFade
            let slot = 2 * ((clock - early + index) & historyMask)
            buffer[2 * (used + index)] = history[slot] * gain
            buffer[2 * (used + index) + 1] = history[slot + 1] * gain
        }
        taken = early
        open = true
        tail = false
        layers = active + 1
        active = layers
        recordGain = gain
        lastLayerGain = 1
        heard = early > 0
        firstNote = early > 0 ? 0 : -1
        seenNotes = detector.notes
        state = .overdubbing
    }

    /// Ends the recording of a layer and gives the layer its length. Returns false when the layer is not kept: an overdub without sound is not a layer, because it would use memory and one step of Undo.
    @discardableResult
    private func closeLayer() -> Bool {
        guard open else { return false }
        open = false
        let layer = layers - 1
        if snap, !heard {
            layers -= 1
            active = layers
            recordGain = 0
            return false
        }
        let size = layerSize(taken, room: capacity - offsets[layer])
        sizes[layer] = size
        if taken > size, snap, firstNote > 0 {
            // The first press came before the first note and the layer is too long. The layer starts later, at its first note at most, so it keeps its last notes.
            let skip = min(taken - size, firstNote)
            offsets[layer] += skip
            layerStart += skip
            taken -= skip
            var gain: Float = 0
            for index in 0..<min(size, Int(6 / fastFade)) {
                gain += (1 - gain) * fastFade
                buffer[2 * (offsets[layer] + index)] *= gain
                buffer[2 * (offsets[layer] + index) + 1] *= gain
            }
        }
        var phase = layerStart % size
        if phase < 0 { phase += size }
        phases[layer] = phase
        counts[layer] = min(taken, size)
        used = offsets[layer] + size
        tail = taken < size
        if taken > size {
            // The press came after the end of the layer. The frames after the end fade out into the start of the layer, and the layer fades in where it plays now.
            var index = 0
            while index < min(taken - size, size), recordGain > 0.001 {
                recordGain -= recordGain * Self.slowFade
                buffer[2 * (offsets[layer] + index)] += buffer[2 * (offsets[layer] + size + index)] * recordGain
                buffer[2 * (offsets[layer] + index) + 1] += buffer[2 * (offsets[layer] + size + index) + 1] * recordGain
                index += 1
            }
            if index < taken - size { recordGain = 0 }
            lastLayerGain = 0
        }
        return true
    }

    /// The length of a layer whose recording took `frames`: the nearest of a quarter of the loop, a half of the loop and the multiples of the loop that fit in `room`.
    private func layerSize(_ frames: Int, room: Int) -> Int {
        if 8 * frames < 3 * length { return length / 4 }
        if 4 * frames < 3 * length { return length / 2 }
        return max(1, min((2 * frames + length) / (2 * length), room / length)) * length
    }

    /// Undo: the last layer does not play.
    private func hide() {
        active = layers - 1
        used = offsets[active - 1] + sizes[active - 1]
        tail = false
    }

    /// A start plays the loop from its first frame, at the point where the longest layer starts.
    private func rewind() {
        var longest = 0
        for layer in 0..<active where sizes[layer] > sizes[longest] { longest = layer }
        time = length > 0 ? (phases[longest] + length / 2) / length * length % sizes[longest] : 0
        position = 0
    }

    private func stop() {
        let overdubbed = state == .overdubbing
        state = .stopped
        stopAtEnd = false
        if overdubbed { closeLayer() }
        tail = false
    }

    private func reset() {
        state = .empty
        length = 0
        position = 0
        time = 0
        used = 0
        taken = 0
        open = false
        tail = false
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
