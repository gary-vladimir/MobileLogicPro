import CAndroid
import DSP

private func nanoseconds() -> Int64 {
    var time = timespec()
    clock_gettime(CLOCK_MONOTONIC, &time)
    return Int64(time.tv_sec) * 1_000_000_000 + Int64(time.tv_nsec)
}

/// Runs the mixer between the input and the output of the UMC202HD. It talks to the interface directly over USB, because the sound driver of the phone loses input samples and adds latency.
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
    private static let inputEndpoint: Int32 = 0x82
    private static let outputEndpoint: Int32 = 0x01
    /// Packets in one transfer. The interface sends 8 packets in 1 ms.
    private static let packets = 8
    private static let maxPacket = 200
    /// Two channels of 32 bits.
    private static let frameBytes = 8
    private static let transferBytes = packets * maxPacket
    /// Input transfers that wait for the interface. More of them add no latency.
    private static let inputTransfers = 16
    /// Output transfers of 1 ms in the queue. Fewer mean less latency and more risk of gaps.
    private static let queue = 4

    let mixer = Mixer(sampleRate: Float(sampleRate))
    var volume: Float = 0
    var running = true
    /// Share of the available time that the processing needs, where 1 means that the sound has gaps.
    private(set) var load: Float = 0
    /// Times that the audio thread came too late, so the output had nothing to play.
    private(set) var gaps: Int32 = 0
    /// Packets that did not arrive.
    private(set) var lost: Int32 = 0

    private var file: Int32 = 0
    private var callbacks = 0
    private var streaming = false
    private var finished = false
    private var streamResult: Int32 = 0
    private var smoothedVolume: Float = 0
    private let first = UnsafeMutablePointer<Float>.allocate(capacity: transferBytes / frameBytes)
    private let second = UnsafeMutablePointer<Float>.allocate(capacity: transferBytes / frameBytes)
    private let left = UnsafeMutablePointer<Float>.allocate(capacity: transferBytes / frameBytes)
    private let right = UnsafeMutablePointer<Float>.allocate(capacity: transferBytes / frameBytes)

    deinit {
        first.deallocate()
        second.deallocate()
        left.deallocate()
        right.deallocate()
    }

    /// Returns after `running` becomes false, with 0, or with an error. `file` is the USB file of Android and `clock` the number of the clock in the interface.
    func run(file: Int32, clock: Int32) -> Int32 {
        let interfaces = UInt32(0)...2
        let streams = UInt32(1)...2
        defer { for interface in interfaces.reversed() { usb_release(file, interface) } }
        for interface in interfaces {
            let result = usb_claim(file, interface)
            if result < 0 { return result }
        }
        for interface in streams { _ = usb_alternate(file, interface, 0) }
        var rate = UInt32(Self.sampleRate)
        _ = usb_control(file, 0x21, 1, 0x0100, clock << 8, &rate, 4)
        rate = 0
        _ = usb_control(file, 0xA1, 1, 0x0100, clock << 8, &rate, 4)
        if rate != UInt32(Self.sampleRate) { return Self.wrongRate }
        defer { for interface in streams { _ = usb_alternate(file, interface, 0) } }
        for interface in streams {
            let result = usb_alternate(file, interface, 1)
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
        // The two fast cores of the Moto G72. Android puts the thread on a slow core.
        pin_to_cores(0b1100_0000)
        streamResult = stream(file)
        finished = true
        return false
    }

    private func stream(_ file: Int32) -> Int32 {
        let inputs = (0..<Self.inputTransfers).map { _ in urb_create(Self.inputEndpoint, Int32(Self.packets), Int32(Self.transferBytes))! }
        let outputs = (0..<Self.queue + 3).map { _ in urb_create(Self.outputEndpoint, Int32(Self.packets), Int32(Self.transferBytes))! }
        var free = outputs
        var inputsQueued = 0
        var outputsQueued = 0
        defer {
            for urb in inputs + outputs { urb_discard(file, urb) }
            while inputsQueued + outputsQueued > 0, let urb = urb_reap(file) {
                if Int32(urb.pointee.endpoint) == Self.inputEndpoint { inputsQueued -= 1 } else { outputsQueued -= 1 }
            }
            // The kernel can still write to the memory of a transfer that did not come back.
            if inputsQueued + outputsQueued == 0 { for urb in inputs + outputs { urb_free(urb) } }
        }
        for urb in inputs {
            for i in 0..<Self.packets { urb_packets(urb)[i].length = UInt32(Self.maxPacket) }
            let result = urb_submit(file, urb)
            if result < 0 { return result }
            inputsQueued += 1
        }

        // No allocation and no locks from here.
        var lastBlock: Int64 = 0
        while running {
            guard let urb = urb_reap(file) else { return Self.noAnswer }
            if Int32(urb.pointee.endpoint) != Self.inputEndpoint {
                outputsQueued -= 1
                free.append(urb)
                continue
            }
            let start = nanoseconds()
            var lengths = SIMD8<UInt32>()
            let count = read(urb, &lengths, started: lastBlock != 0)
            let result = urb_submit(file, urb)
            if result < 0 { return result }
            // The interface sends nothing in its first milliseconds.
            if count == 0 { continue }

            mixer.process(input1: first, input2: second, left: left, right: right, count: count)

            if lastBlock != 0, start - lastBlock > Int64(Self.queue) * 1_000_000 { gaps &+= 1 }
            lastBlock = start
            if outputsQueued == 0 {
                for _ in 0..<Self.queue {
                    guard let silent = free.popLast() else { break }
                    silent.pointee.buffer.initializeMemory(as: UInt8.self, repeating: 0, count: Self.transferBytes)
                    let result = submit(silent, SIMD8(repeating: UInt32(Self.sampleRate / 8000 * Self.frameBytes)), file)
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

    /// Copies input 1 to `first` and input 2 to `second`. Returns the number of frames, and in `lengths` the bytes of each packet.
    private func read(_ urb: UnsafeMutablePointer<usbdevfs_urb>, _ lengths: inout SIMD8<UInt32>, started: Bool) -> Int {
        let packet = urb_packets(urb)!
        var count = 0
        for i in 0..<Self.packets {
            var frames = packet[i].status == 0 ? Int(packet[i].actual_length) / Self.frameBytes : 0
            let source = (urb.pointee.buffer + i * Self.maxPacket).assumingMemoryBound(to: Int32.self)
            for frame in 0..<frames {
                first[count + frame] = Float(source[2 * frame]) / 2_147_483_648
                second[count + frame] = Float(source[2 * frame + 1]) / 2_147_483_648
            }
            if frames == 0, started {
                // Silence in place of a lost packet keeps the output in time.
                lost &+= 1
                frames = Self.sampleRate / 8000
                for frame in 0..<frames {
                    first[count + frame] = 0
                    second[count + frame] = 0
                }
            }
            lengths[i] = UInt32(frames * Self.frameBytes)
            count += frames
        }
        return count
    }

    private func write(_ urb: UnsafeMutablePointer<usbdevfs_urb>, _ count: Int) {
        let target = urb.pointee.buffer.assumingMemoryBound(to: Int32.self)
        for i in 0..<count {
            // Smoothing removes the stepping noise of a moving slider.
            smoothedVolume += (volume - smoothedVolume) * 0.002
            target[2 * i] = Self.integer(left[i] * smoothedVolume)
            target[2 * i + 1] = Self.integer(right[i] * smoothedVolume)
        }
    }

    /// The largest Float below 2^31 is 2147483520. A larger value or a value that is not a number would stop the app.
    private static func integer(_ sample: Float) -> Int32 {
        sample.isFinite ? Int32(max(-1, min(1, sample)) * 2_147_483_520) : 0
    }

    private func submit(_ urb: UnsafeMutablePointer<usbdevfs_urb>, _ lengths: SIMD8<UInt32>, _ file: Int32) -> Int32 {
        for i in 0..<Self.packets { urb_packets(urb)[i].length = lengths[i] }
        return urb_submit(file, urb)
    }
}
