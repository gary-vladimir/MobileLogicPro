/// Loop recorder: records what the channel strips play and repeats it. The first recording sets the length of the loop. Each later recording (an overdub) is a new layer of the same length that plays with the loop.
///
/// The memory holds two values for each frame: the signal of the channel strips and their reverb send. The reverb runs on the loop while it plays, so the reverb of the last note continues over the point where the loop starts again.
///
/// The UI thread calls `press` and writes `level` and `latency`. The audio thread does everything else. Each value that both threads use is one machine word, so a read never sees a partial write.
public final class Looper {
    public enum State: Int, Sendable {
        case empty, recording, playing, overdubbing, stopped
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

    public private(set) var state = State.empty
    /// Frames of the loop. 0 until the first recording ends.
    public private(set) var length = 0
    /// During the first recording, the frames recorded so far. After that, the frame of the loop that plays.
    public private(set) var position = 0
    /// Recorded layers. The first recording is layer 1.
    public private(set) var layers = 0
    /// Layers that play. One less than `layers` after an undo.
    public private(set) var active = 0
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
    }

    deinit {
        buffer.deallocate()
        starts.deallocate()
        counts.deallocate()
        presses.deallocate()
        handled.deallocate()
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
        if state == .empty { return (0, 0) }
        if state == .recording {
            recordGain += (1 - recordGain) * 0.002
            buffer[2 * position] = signal * recordGain
            buffer[2 * position + 1] = send * recordGain
            position += 1
            if position == capacity { close() }
            return (0, 0)
        }
        let running = state != .stopped
        recordGain += ((state == .overdubbing ? 1 : 0) - recordGain) * 0.002
        playGain += ((running ? 1 : 0) - playGain) * 0.002
        if !running, playGain < 0.001, recordGain < 0.001 {
            // The fade is complete. The next start plays from the first frame.
            playGain = 0
            recordGain = 0
            position = 0
            if clearing { reset() }
            return (0, 0)
        }
        lastLayerGain += ((active == layers ? 1 : 0) - lastLayerGain) * 0.002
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
        switch (button, state) {
        case (.loop, .empty) where capacity > 0:
            state = .recording
            layers = 1
            active = 1
            starts[0] = 0
            counts[0] = 0
            shift = 0
            lastLayerGain = 1
        case (.loop, .recording):
            close()
        case (.loop, .playing):
            overdub()
        case (.loop, .overdubbing), (.loop, .stopped), (.stop, .stopped):
            state = .playing
        case (.stop, .recording):
            close()
            if state == .playing {
                state = .stopped
                playGain = 0
            }
        case (.stop, .playing), (.stop, .overdubbing):
            state = .stopped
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

    /// Ends the first recording. Its length is the length of the loop.
    private func close() {
        guard position > 0 else { return reset() }
        length = position
        counts[0] = length
        position = 0
        playGain = 1
        state = .playing
    }

    /// Starts a new layer. A layer that an undo removed is erased.
    private func overdub() {
        guard canOverdub else { return }
        shift = min(max(latency, 0), length)
        var frame = position - shift
        if frame < 0 { frame += length }
        starts[active] = frame
        counts[active] = 0
        layers = active + 1
        active = layers
        recordGain = 0
        lastLayerGain = 1
        state = .overdubbing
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
    }
}
