import CAndroid
import DSP

private func nanoseconds() -> Int64 {
    var time = timespec()
    clock_gettime(CLOCK_MONOTONIC, &time)
    return Int64(time.tv_sec) * 1_000_000_000 + Int64(time.tv_nsec)
}

/// One direction of the sound of a USB interface: the numbers of the interface, its alternate setting and its endpoint, and the format of the samples.
struct Stream {
    let interface: UInt32
    let alternate: UInt32
    let endpoint: Int32
    let maxPacket: Int
    let channels: Int
    /// 3 or 4.
    let sampleBytes: Int
    var frameBytes: Int { channels * sampleBytes }
}

/// Runs the mixer between the inputs and the output of a USB interface with 1 to 4 inputs. It talks to the interface directly over USB, because the sound driver of the phone loses input samples and adds latency.
///
/// The input and the output have the same clock, so each input transfer of 1 ms starts one output transfer with the same number of frames.
///
/// The main thread writes `volume` and `running` and reads the counts. Each is one machine word, so a read never sees a partial write.
final class Engine {
    /// Returned by `run` when the interface sends nothing for 100 ms.
    static let noAnswer: Int32 = -1000
    /// Returned by `run` when the interface does not accept 48 kHz.
    static let wrongRate: Int32 = -1001

    private static let sampleRate = 48000
    /// Packets in one transfer. The interface sends 8 packets in 1 ms.
    private static let packets = 8
    /// More frames than one transfer has at 48 kHz.
    private static let capacity = 512
    static let maxInputs = 4
    /// From an input to the output through the interface, measured with a cable: 9.5 ms.
    private static let latency = 456
    /// Input transfers that wait for the interface. More of them add no latency.
    private static let inputTransfers = 16
    /// Output transfers of 1 ms in the queue. Fewer mean less latency and more risk of gaps.
    private static let queue = 4

    let mixer: Mixer
    private let inputs: Int
    var volume: Float = 0
    var running = true
    /// Share of the available time that the processing needs, where 1 means that the sound has gaps.
    private(set) var load: Float = 0
    /// Times that the audio thread came too late, so the output had nothing to play.
    private(set) var gaps: Int32 = 0
    /// Packets that did not arrive.
    private(set) var lost: Int32 = 0

    /// The mix and the inputs before the channel strips, on their way to a recording. The drums have their queue in the mixer.
    private let mixRecording = (SampleQueue(capacity: 4 * sampleRate), SampleQueue(capacity: 4 * sampleRate))
    private let inputRecording = (0..<maxInputs).map { _ in SampleQueue(capacity: 4 * sampleRate) }
    /// The main thread asks for a recording, and the audio thread starts and stops it between two blocks. So all tracks start at the same sample.
    var recordingWanted = false
    /// Frames that a recording lost since the start of audio, because the recording thread did not read for more than 2 seconds.
    private(set) var recordingLost = 0
    private var recording = false

    private var file: Int32 = 0
    private var input: Stream!
    private var output: Stream!
    private var callbacks = 0
    private var streaming = false
    private var finished = false
    private var streamResult: Int32 = 0
    private var smoothedVolume: Float = 0
    /// The inputs one after the other, `capacity` frames each.
    private let samples = UnsafeMutablePointer<Float>.allocate(capacity: maxInputs * capacity)
    private let left = UnsafeMutablePointer<Float>.allocate(capacity: capacity)
    private let right = UnsafeMutablePointer<Float>.allocate(capacity: capacity)

    /// The loop memory holds 5 minutes: 115 MB.
    init(inputs: Int, drumHits: DrumHits, drumKit: DrumKit?) {
        self.inputs = inputs
        mixer = Mixer(sampleRate: Float(Self.sampleRate), loopSeconds: 300, drumHits: drumHits, drumKit: drumKit)
        mixer.looper.latency = Self.latency
    }

    deinit {
        samples.deallocate()
        left.deallocate()
        right.deallocate()
    }

    /// Returns after `running` becomes false, with 0, or with an error. `file` is the USB file of Android, `clock` the number of the clock in the interface, and `control` the number of the interface that has the clock.
    func run(file: Int32, clock: Int32, control: UInt32, input: Stream, output: Stream) -> Int32 {
        self.input = input
        self.output = output
        let streams = [output, input]
        let interfaces = [control] + streams.map(\.interface)
        defer { for interface in interfaces.reversed() { usb_release(file, interface) } }
        for interface in interfaces {
            let result = usb_claim(file, interface)
            if result < 0 { return result }
        }
        for stream in streams { _ = usb_alternate(file, stream.interface, 0) }
        var rate = UInt32(Self.sampleRate)
        _ = usb_control(file, 0x21, 1, 0x0100, clock << 8 | Int32(control), &rate, 4)
        rate = 0
        _ = usb_control(file, 0xA1, 1, 0x0100, clock << 8 | Int32(control), &rate, 4)
        if rate != UInt32(Self.sampleRate) { return Self.wrongRate }
        defer { for stream in streams { _ = usb_alternate(file, stream.interface, 0) } }
        for stream in streams {
            let result = usb_alternate(file, stream.interface, stream.alternate)
            if result < 0 { return result }
        }
        return runInRealTime(file)
    }

    /// Runs `stream` in the callback of a silent sound stream to the speaker of the phone. An app cannot ask for real-time priority, but Android gives it to the thread of this callback. With normal priority, the screen and other apps delay the sound about 20 times in a minute.
    private func runInRealTime(_ file: Int32) -> Int32 {
        self.file = file
        var builder: OpaquePointer?
        var result = AAudio_createStreamBuilder(&builder)
        guard result == 0, let builder else { return result }
        defer { AAudioStreamBuilder_delete(builder) }
        AAudioStreamBuilder_setPerformanceMode(builder, aaudio_performance_mode_t(AAUDIO_PERFORMANCE_MODE_LOW_LATENCY))
        AAudioStreamBuilder_setChannelCount(builder, 2)
        AAudioStreamBuilder_setFormat(builder, aaudio_format_t(AAUDIO_FORMAT_PCM_FLOAT))
        AAudioStreamBuilder_setDataCallback(builder, { _, user, data, frames in
            data.initializeMemory(as: Float.self, repeating: 0, count: 2 * Int(frames))
            return aaudio_data_callback_result_t(Unmanaged<Engine>.fromOpaque(user!).takeUnretainedValue().callback() ? AAUDIO_CALLBACK_RESULT_CONTINUE : AAUDIO_CALLBACK_RESULT_STOP)
        }, Unmanaged.passUnretained(self).toOpaque())
        var silent: OpaquePointer?
        result = AAudioStreamBuilder_openStream(builder, &silent)
        guard result == 0, let silent else { return result }
        // Waits for the end of the callback.
        defer { AAudioStream_close(silent) }
        result = AAudioStream_requestStart(silent)
        if result != 0 { return result }
        while !finished, running || streaming { usleep(20_000) }
        return streamResult
    }

    /// Returns false when the audio is over.
    private func callback() -> Bool {
        guard running, !finished else { return false }
        callbacks += 1
        // Android sets the priority some callbacks after the start.
        if callbacks < 20 { return true }
        streaming = true
        streamResult = stream(file)
        finished = true
        return false
    }

    private func stream(_ file: Int32) -> Int32 {
        let inputs = (0..<Self.inputTransfers).map { _ in urb_create(input.endpoint, Int32(Self.packets), Int32(Self.packets * input.maxPacket))! }
        let outputs = (0..<Self.queue + 3).map { _ in urb_create(output.endpoint, Int32(Self.packets), Int32(Self.packets * output.maxPacket))! }
        var free = outputs
        var inputsQueued = 0
        var outputsQueued = 0
        defer {
            for urb in inputs + outputs { urb_discard(file, urb) }
            while inputsQueued + outputsQueued > 0, let urb = urb_reap(file) {
                if Int32(urb.pointee.endpoint) == input.endpoint { inputsQueued -= 1 } else { outputsQueued -= 1 }
            }
            // The kernel can still write to the memory of a transfer that did not come back.
            if inputsQueued + outputsQueued == 0 { for urb in inputs + outputs { urb_free(urb) } }
        }
        for urb in inputs {
            for i in 0..<Self.packets { urb_packets(urb)[i].length = UInt32(input.maxPacket) }
            let result = urb_submit(file, urb)
            if result < 0 { return result }
            inputsQueued += 1
        }

        // No allocation and no locks from here.
        var lastBlock: Int64 = 0
        while running {
            guard let urb = urb_reap(file) else { return Self.noAnswer }
            if Int32(urb.pointee.endpoint) != input.endpoint {
                outputsQueued -= 1
                free.append(urb)
                continue
            }
            let start = nanoseconds()
            // Cores 6 and 7 are the fast cores of the Moto G72. Android moves the thread to a slow core at its start, and each time the app goes to the background or comes back.
            if current_core() < 6 { pin_to_cores(0b1100_0000) }
            var lengths = SIMD8<UInt32>()
            let count = read(urb, &lengths, started: lastBlock != 0)
            let result = urb_submit(file, urb)
            if result < 0 { return result }
            // The interface sends nothing in its first milliseconds.
            if count == 0 { continue }

            mixer.process(input1: samples(0), input2: samples(1), input3: samples(2), input4: samples(3), left: left, right: right, count: count)
            record(count)

            if lastBlock != 0, start - lastBlock > Int64(Self.queue) * 1_000_000 { gaps &+= 1 }
            lastBlock = start
            if outputsQueued == 0 {
                for _ in 0..<Self.queue {
                    guard let silent = free.popLast() else { break }
                    silent.pointee.buffer.initializeMemory(as: UInt8.self, repeating: 0, count: Self.packets * output.maxPacket)
                    let result = submit(silent, SIMD8(repeating: UInt32(Self.sampleRate / 8000)), file)
                    if result < 0 { return result }
                    outputsQueued += 1
                }
            }
            // After a gap the queue is longer than before. Without a free transfer this block is dropped, so the latency does not grow.
            if let next = free.popLast() {
                write(next, count)
                let result = submit(next, lengths, file)
                if result < 0 { return result }
                outputsQueued += 1
            }
            load = max(Float(nanoseconds() - start) * Float(Self.sampleRate) / (1e9 * Float(count)), load * 0.999)
        }
        return 0
    }

    /// nil when the interface does not have the input.
    private func samples(_ index: Int) -> UnsafePointer<Float>? {
        index < min(inputs, input.channels) ? UnsafePointer(samples + index * Self.capacity) : nil
    }

    /// Copies the inputs to `samples`. Returns the number of frames, and in `lengths` the frames of each packet.
    private func read(_ urb: UnsafeMutablePointer<usbdevfs_urb>, _ lengths: inout SIMD8<UInt32>, started: Bool) -> Int {
        let packet = urb_packets(urb)!
        var count = 0
        for i in 0..<Self.packets {
            var frames = packet[i].status == 0 ? Int(packet[i].actual_length) / input.frameBytes : 0
            let source = UnsafeRawPointer(urb.pointee.buffer + i * input.maxPacket)
            frames = min(frames, Self.capacity - count)
            for channel in 0..<min(inputs, input.channels) {
                let target = samples + channel * Self.capacity + count
                for frame in 0..<frames {
                    let sample = source + frame * input.frameBytes + channel * input.sampleBytes
                    // 24 bits are the high bits of the 32.
                    let value = input.sampleBytes == 4 ? sample.loadUnaligned(as: Int32.self)
                        : Int32(sample.load(as: UInt8.self)) << 8 | Int32(sample.load(fromByteOffset: 1, as: UInt8.self)) << 16 | Int32(sample.load(fromByteOffset: 2, as: Int8.self)) << 24
                    target[frame] = Float(value) / 2_147_483_648
                }
            }
            if frames == 0, started {
                // Silence in place of a lost packet keeps the output in time.
                lost &+= 1
                frames = Self.sampleRate / 8000
                for channel in 0..<inputs {
                    for frame in 0..<frames { samples[channel * Self.capacity + count + frame] = 0 }
                }
            }
            lengths[i] = UInt32(frames)
            count += frames
        }
        return count
    }

    private func write(_ urb: UnsafeMutablePointer<usbdevfs_urb>, _ count: Int) {
        let target = UnsafeMutableRawPointer(urb.pointee.buffer!)
        // The outputs after the second one stay silent.
        if output.channels > 2 { target.initializeMemory(as: UInt8.self, repeating: 0, count: count * output.frameBytes) }
        for i in 0..<count {
            // Smoothing removes the stepping noise of a moving slider.
            smoothedVolume += (volume - smoothedVolume) * 0.002
            let frame = target + i * output.frameBytes
            store(Self.integer(left[i] * smoothedVolume), frame)
            if output.channels > 1 { store(Self.integer(right[i] * smoothedVolume), frame + output.sampleBytes) }
        }
    }

    @inline(__always)
    private func store(_ sample: Int32, _ target: UnsafeMutableRawPointer) {
        if output.sampleBytes == 4 {
            target.storeBytes(of: sample, as: Int32.self)
        } else {
            for byte in 0..<3 { target.storeBytes(of: UInt8(truncatingIfNeeded: sample >> (8 * (byte + 1))), toByteOffset: byte, as: UInt8.self) }
        }
    }

    /// Gives a block to the recording. The left side of the mix comes last, so its number of samples is the number that every queue has.
    private func record(_ count: Int) {
        if recordingWanted != recording {
            recording = recordingWanted
            // The recording does not read yet at this moment. The queue of the drums is always full before a recording.
            if recording { mixer.drumRecording.skip() }
            // The drums of this block are in the queue already, so the recording starts with the next block.
            return
        }
        guard recording else { return }
        // All tracks lose the same block, so they stay in time with each other.
        guard mixRecording.0.room >= count, mixRecording.1.room >= count, inputRecording.allSatisfy({ $0.room >= count }), mixer.drumRecording.room > 0 else {
            recordingLost += count
            return
        }
        for channel in 0..<min(inputs, input.channels) {
            for i in 0..<count { inputRecording[channel].write(samples[channel * Self.capacity + i]) }
        }
        for i in 0..<count { mixRecording.1.write(right[i]) }
        for i in 0..<count { mixRecording.0.write(left[i]) }
    }

    /// Tracks of a recording: the left and the right side of the mix, 4 inputs and the drums.
    static let recordingTracks = 7

    /// Copies the next `capacity` frames of a recording to `target`, one track after the other. Only the last part has fewer frames. Returns the number of frames, 0 when there are not enough yet, and -1 after the end. One thread calls it while a recording runs.
    func readRecording(_ target: UnsafeMutablePointer<Float>, capacity: Int) -> Int {
        // Read before the queue, so no block between the two gets lost.
        let ended = !recordingWanted && (!recording || finished)
        guard ended || mixRecording.0.count >= capacity else { return 0 }
        let count = mixRecording.0.read(into: target, count: capacity)
        guard count > 0 else { return ended ? -1 : 0 }
        let queues = [mixRecording.1] + inputRecording + [mixer.drumRecording]
        for (index, queue) in queues.enumerated() {
            let track = target + (index + 1) * capacity
            let filled = queue.read(into: track, count: count)
            for i in filled..<count { track[i] = 0 }
        }
        return count
    }

    /// The largest Float below 2^31 is 2147483520. A larger value or a value that is not a number would stop the app.
    private static func integer(_ sample: Float) -> Int32 {
        sample.isFinite ? Int32(max(-1, min(1, sample)) * 2_147_483_520) : 0
    }

    /// `lengths` are the frames of each packet.
    private func submit(_ urb: UnsafeMutablePointer<usbdevfs_urb>, _ lengths: SIMD8<UInt32>, _ file: Int32) -> Int32 {
        for i in 0..<Self.packets { urb_packets(urb)[i].length = lengths[i] * UInt32(output.frameBytes) }
        return urb_submit(file, urb)
    }
}
