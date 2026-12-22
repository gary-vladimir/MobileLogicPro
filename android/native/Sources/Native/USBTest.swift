import CAAudio
import DSP

/// Measures the UMC202HD without the sound driver of the phone. It talks to the interface through the USB file of Android.
///
/// The input and the output have the same clock, so each input transfer of 1 ms starts one output transfer with the same number of frames.
struct USBTest {
    static let sampleRate = 48000
    /// Packets in one transfer. The interface sends 8 packets in 1 ms.
    private static let packets = 8
    private static let maxPacket = 200
    /// Two channels of 32 bits.
    private static let frameBytes = 8
    private static let inputTransfers = 8

    var frames = 0
    /// Packets with an error or without sound.
    var lostInput = 0
    var lostOutput = 0
    /// Times that the output had nothing to play, and times that the input had no free transfer.
    var outputGaps = 0
    var inputGaps = 0
    var peakInput: Float = 0
    var meanLoad = 0.0
    var peakLoad = 0.0
    var seconds = 0.0
    /// Frames from the output to the input through a cable, one value for each click.
    var delays: [Int] = []

    /// Runs on its own thread. `depth` is the number of output transfers of 1 ms that wait in the queue. `clicks` plays two clicks each second; without it the output is silent.
    static func run(fd: Int32, clock: Int32, depth: Int, seconds: Int, clicks: Bool) -> String {
        // The two fast cores of the Moto G72.
        pin_to_cores(0b1100_0000)
        for interface in UInt32(0)...2 {
            let result = usb_claim(fd, interface)
            if result < 0 { return "claim \(interface): error \(result)" }
        }
        defer {
            for interface in (UInt32(0)...2).reversed() { usb_release(fd, interface) }
        }
        for interface in UInt32(1)...2 { _ = usb_alternate(fd, interface, 0) }
        var rate = UInt32(sampleRate)
        var result = usb_control(fd, 0x21, 1, 0x0100, clock << 8, &rate, 4)
        if result < 0 { return "set sample rate: error \(result)" }
        rate = 0
        result = usb_control(fd, 0xA1, 1, 0x0100, clock << 8, &rate, 4)
        if rate != UInt32(sampleRate) { return "sample rate \(rate), result \(result)" }
        for interface in UInt32(1)...2 {
            result = usb_alternate(fd, interface, 1)
            if result < 0 { return "start \(interface): error \(result)" }
        }
        defer { for interface in UInt32(1)...2 { _ = usb_alternate(fd, interface, 0) } }

        var test = USBTest()
        let error = test.stream(fd: fd, depth: depth, seconds: seconds, clicks: clicks)
        return test.report(depth: depth) + (error.map { ", \($0)" } ?? "")
    }

    private mutating func stream(fd: Int32, depth: Int, seconds: Int, clicks: Bool) -> String? {
        let bytes = Self.packets * Self.maxPacket
        let inputs = (0..<Self.inputTransfers).map { _ in urb_create(0x82, Int32(Self.packets), Int32(bytes))! }
        let outputs = (0..<depth + Self.inputTransfers).map { _ in urb_create(0x01, Int32(Self.packets), Int32(bytes))! }
        var free = outputs
        free.reserveCapacity(outputs.count)
        delays.reserveCapacity(2 * seconds + 2)
        var inputsQueued = 0
        var outputsQueued = 0
        defer {
            for urb in inputs + outputs { urb_discard(fd, urb) }
            while inputsQueued + outputsQueued > 0, let urb = urb_reap(fd) {
                if urb.pointee.endpoint == 0x82 { inputsQueued -= 1 } else { outputsQueued -= 1 }
            }
            // Memory that the kernel can still write to must stay.
            if inputsQueued + outputsQueued == 0 { for urb in inputs + outputs { urb_free(urb) } }
        }

        let mixer = Mixer(sampleRate: Float(Self.sampleRate))
        let capacity = bytes / Self.frameBytes
        let samples = UnsafeMutablePointer<Float>.allocate(capacity: 3 * capacity)
        defer { samples.deallocate() }
        let left = samples + capacity
        let right = samples + 2 * capacity

        for urb in inputs {
            for i in 0..<Self.packets { urb_packets(urb)[i].length = UInt32(Self.maxPacket) }
            let result = urb_submit(fd, urb)
            if result < 0 { return "input: error \(result)" }
            inputsQueued += 1
        }

        let begin = nanoseconds()
        var first: Int64 = 0
        var busy: Int64 = 0
        var blocks = 0
        var clickFrame = -1
        var strongest: Float = 0
        var strongestFrame = 0
        while nanoseconds() - begin < Int64(seconds) * 1_000_000_000 {
            guard let urb = urb_reap(fd) else { return "no answer from the interface" }
            let packet = urb_packets(urb)!
            if urb.pointee.endpoint != 0x82 {
                outputsQueued -= 1
                for i in 0..<Self.packets where packet[i].status != 0 { lostOutput += 1 }
                free.append(urb)
                continue
            }
            let start = nanoseconds()
            inputsQueued -= 1
            if inputsQueued == 0 { inputGaps += 1 }

            var lengths = (0, 0, 0, 0, 0, 0, 0, 0)
            var count = 0
            withUnsafeMutableBytes(of: &lengths) { raw in
                let lengths = raw.bindMemory(to: Int.self)
                for i in 0..<Self.packets {
                    let source = (urb.pointee.buffer + i * Self.maxPacket).assumingMemoryBound(to: Int32.self)
                    let received = packet[i].status == 0 ? Int(packet[i].actual_length) / Self.frameBytes : 0
                    // The interface sends nothing in its first milliseconds.
                    if received == 0, frames > 0 { lostInput += 1 }
                    for frame in 0..<received { samples[count + frame] = Float(Int32(littleEndian: source[2 * frame])) / 2_147_483_648 }
                    lengths[i] = received
                    count += received
                }
            }
            let resubmitted = urb_submit(fd, urb)
            if resubmitted < 0 { return "input: error \(resubmitted)" }
            inputsQueued += 1
            if count == 0 { continue }
            if first == 0 { first = start }

            mixer.process(input1: samples, input2: nil, left: left, right: right, count: count)
            for i in 0..<count { peakInput = max(peakInput, abs(samples[i])) }

            if clicks {
                for i in 0..<count {
                    let frame = frames + i
                    if frame % (Self.sampleRate / 2) == 0 {
                        // The first click comes while the transfers start.
                        if clickFrame > 0, strongest > 0.01 { delays.append(strongestFrame - clickFrame) }
                        clickFrame = frame
                        strongest = 0
                    }
                    if clickFrame >= 0, abs(samples[i]) > strongest {
                        strongest = abs(samples[i])
                        strongestFrame = frame
                    }
                }
            }

            if outputsQueued == 0 {
                if blocks > 0 { outputGaps += 1 }
                for _ in 0..<depth {
                    guard let silent = free.popLast() else { break }
                    silent.pointee.buffer.initializeMemory(as: UInt8.self, repeating: 0, count: bytes)
                    for i in 0..<Self.packets { urb_packets(silent)[i].length = UInt32(Self.sampleRate / 8000 * Self.frameBytes) }
                    let result = urb_submit(fd, silent)
                    if result < 0 { return "output: error \(result)" }
                    outputsQueued += 1
                }
            }
            guard let next = free.popLast() else { return "output queue is full" }
            let target = next.pointee.buffer.assumingMemoryBound(to: Int32.self)
            for i in 0..<count {
                // A click of 2 samples at a quarter of the full level.
                let value: Int32 = clicks && (frames + i) % (Self.sampleRate / 2) < 2 ? 1 << 29 : 0
                target[2 * i] = value.littleEndian
                target[2 * i + 1] = value.littleEndian
            }
            withUnsafeBytes(of: &lengths) { raw in
                let lengths = raw.bindMemory(to: Int.self)
                for i in 0..<Self.packets { urb_packets(next)[i].length = UInt32(lengths[i] * Self.frameBytes) }
            }
            let submitted = urb_submit(fd, next)
            if submitted < 0 { return "output: error \(submitted)" }
            outputsQueued += 1

            frames += count
            blocks += 1
            let time = nanoseconds() - start
            busy += time
            peakLoad = max(peakLoad, Double(time) / 1e6)
            meanLoad = Double(busy) / 1e6 / Double(blocks)
            self.seconds = Double(nanoseconds() - first) / 1e9
        }
        return nil
    }

    private func report(depth: Int) -> String {
        let rate = seconds > 0 ? Int(Double(frames) / seconds) : 0
        var text = "queue \(depth) ms: \(rate) frames/s, lost in \(lostInput) out \(lostOutput), gaps in \(inputGaps) out \(outputGaps), load \(Int(100 * meanLoad)) % peak \(Int(100 * peakLoad)) %, input peak \(Int(1000 * peakInput))/1000"
        if !delays.isEmpty {
            let sorted = delays.sorted()
            func ms(_ frames: Int) -> Double { Double(frames * 10_000 / Self.sampleRate) / 10 }
            text += ", delay \(ms(sorted[sorted.count / 2])) ms (\(ms(sorted[0])) to \(ms(sorted[sorted.count - 1])), \(sorted.count) clicks)"
        }
        return text
    }
}
