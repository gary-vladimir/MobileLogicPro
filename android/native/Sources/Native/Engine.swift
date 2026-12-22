import CAAudio
import DSP

private func nanoseconds() -> Int64 {
    var time = timespec()
    clock_gettime(CLOCK_MONOTONIC, &time)
    return Int64(time.tv_sec) * 1_000_000_000 + Int64(time.tv_nsec)
}

/// Runs the mixer between one input stream and one output stream of the USB audio interface. The callback of the output stream is the audio thread: it reads the input, processes it and writes the output.
///
/// The main thread writes `volume` and reads the counts. Each is one machine word, so a read never sees a partial write.
final class Engine {
    static let sampleRate: Int32 = 48000
    /// Returned by `start` when Android opened another device or sample rate than the app asked for.
    static let wrongDevice: Int32 = -1

    let mixer = Mixer(sampleRate: Float(sampleRate))
    var volume: Float = 0
    /// true after the interface is disconnected.
    fileprivate(set) var lost = false
    /// Share of the available time that the processing needs, where 1 means that the sound has gaps.
    private(set) var load: Float = 0
    private var shortReads: Int32 = 0

    private var input: OpaquePointer?
    private var output: OpaquePointer?
    private var smoothedVolume: Float = 0
    /// Callbacks that throw away the input after the start, so no old input adds latency.
    private var callbacksToDrain = 30

    private static let capacity = 1024
    private let interleaved = UnsafeMutablePointer<Float>.allocate(capacity: 2 * capacity)
    private let first = UnsafeMutablePointer<Float>.allocate(capacity: capacity)
    private let left = UnsafeMutablePointer<Float>.allocate(capacity: capacity)
    private let right = UnsafeMutablePointer<Float>.allocate(capacity: capacity)

    deinit {
        stop()
        interleaved.deallocate()
        first.deallocate()
        left.deallocate()
        right.deallocate()
    }

    /// Returns 0, `wrongDevice` or an AAudio error.
    func start(inputDevice: Int32, outputDevice: Int32) -> Int32 {
        var result = open(inputDevice, output: false, &input)
        if result == 0 { result = open(outputDevice, output: true, &output) }
        for stream in [input, output] {
            if result == 0, let stream { result = AAudioStream_requestStart(stream) }
        }
        if result != 0 { stop() }
        return result
    }

    func stop() {
        // The output goes first: its callback reads the input stream.
        for stream in [output, input] {
            guard let stream else { continue }
            AAudioStream_requestStop(stream)
            AAudioStream_close(stream)
        }
        output = nil
        input = nil
    }

    private func open(_ device: Int32, output isOutput: Bool, _ stream: inout OpaquePointer?) -> Int32 {
        var builder: OpaquePointer?
        var result = AAudio_createStreamBuilder(&builder)
        guard result == 0, let builder else { return result }
        defer { AAudioStreamBuilder_delete(builder) }
        AAudioStreamBuilder_setDeviceId(builder, device)
        AAudioStreamBuilder_setSampleRate(builder, Self.sampleRate)
        AAudioStreamBuilder_setChannelCount(builder, 2)
        AAudioStreamBuilder_setFormat(builder, aaudio_format_t(AAUDIO_FORMAT_PCM_FLOAT))
        AAudioStreamBuilder_setPerformanceMode(builder, aaudio_performance_mode_t(AAUDIO_PERFORMANCE_MODE_LOW_LATENCY))
        AAudioStreamBuilder_setSharingMode(builder, aaudio_sharing_mode_t(AAUDIO_SHARING_MODE_EXCLUSIVE))
        let user = Unmanaged.passUnretained(self).toOpaque()
        AAudioStreamBuilder_setErrorCallback(builder, { _, user, _ in
            Unmanaged<Engine>.fromOpaque(user!).takeUnretainedValue().lost = true
        }, user)
        if isOutput {
            AAudioStreamBuilder_setDirection(builder, aaudio_direction_t(AAUDIO_DIRECTION_OUTPUT))
            AAudioStreamBuilder_setDataCallback(builder, { _, user, data, frames in
                Unmanaged<Engine>.fromOpaque(user!).takeUnretainedValue().render(data.assumingMemoryBound(to: Float.self), Int(frames))
                return aaudio_data_callback_result_t(AAUDIO_CALLBACK_RESULT_CONTINUE)
            }, user)
        } else {
            AAudioStreamBuilder_setDirection(builder, aaudio_direction_t(AAUDIO_DIRECTION_INPUT))
            // Turns off the voice processing of the phone.
            AAudioStreamBuilder_setInputPreset(builder, aaudio_input_preset_t(AAUDIO_INPUT_PRESET_UNPROCESSED))
        }
        result = AAudioStreamBuilder_openStream(builder, &stream)
        guard result == 0, let stream else { return result }
        // The built-in microphone and a loudspeaker make loud feedback, so another device than the interface is an error.
        guard AAudioStream_getDeviceId(stream) == device, AAudioStream_getSampleRate(stream) == Self.sampleRate else { return Self.wrongDevice }
        if isOutput { AAudioStream_setBufferSizeInFrames(stream, 2 * AAudioStream_getFramesPerBurst(stream)) }
        return 0
    }

    /// Runs on the audio thread: no allocation and no locks.
    private func render(_ data: UnsafeMutablePointer<Float>, _ frames: Int) {
        guard let input else { return data.update(repeating: 0, count: 2 * frames) }
        let start = nanoseconds()
        if callbacksToDrain > 0 {
            callbacksToDrain -= 1
            while AAudioStream_read(input, interleaved, Int32(Self.capacity), 0) > 0 {}
            data.update(repeating: 0, count: 2 * frames)
            return
        }
        var done = 0
        while done < frames {
            let count = min(frames - done, Self.capacity)
            let read = max(0, Int(AAudioStream_read(input, interleaved, Int32(count), 0)))
            if read < count { shortReads &+= 1 }
            for i in 0..<count { first[i] = i < read ? interleaved[2 * i] : 0 }
            mixer.process(input1: first, input2: nil, left: left, right: right, count: count)
            for i in 0..<count {
                // Smoothing removes the stepping noise of a moving slider.
                smoothedVolume += (volume - smoothedVolume) * 0.002
                data[2 * (done + i)] = left[i] * smoothedVolume
                data[2 * (done + i) + 1] = right[i] * smoothedVolume
            }
            done += count
        }
        load = max(Float(nanoseconds() - start) * Float(Self.sampleRate) / (1e9 * Float(frames)), load * 0.995)
    }

    /// Blocks where the input or the output was not ready in time.
    var gaps: Int32 { output.map { shortReads + AAudioStream_getXRunCount($0) } ?? 0 }

    /// Frames of one hardware block.
    var burst: Int32 { output.map { AAudioStream_getFramesPerBurst($0) } ?? 0 }

    /// true when both streams use the shortest path of Android, without its mixer.
    var exclusive: Bool {
        [input, output].allSatisfy { $0.map { AAudioStream_getSharingMode($0) == aaudio_sharing_mode_t(AAUDIO_SHARING_MODE_EXCLUSIVE) } ?? false }
    }

    /// Milliseconds from the input to the output, from the timestamps of Android. 0 when Android has no timestamp. The converters of the interface can add more.
    var latency: Float {
        guard let input, let output else { return 0 }
        func age(_ stream: OpaquePointer, _ frames: Int64) -> Double? {
            var frame: Int64 = 0
            var time: Int64 = 0
            guard AAudioStream_getTimestamp(stream, CLOCK_MONOTONIC, &frame, &time) == 0 else { return nil }
            return Double(nanoseconds() - time) / 1e6 - Double(frames - frame) * 1000 / Double(Self.sampleRate)
        }
        guard let read = age(input, AAudioStream_getFramesRead(input)), let written = age(output, AAudioStream_getFramesWritten(output)) else { return 0 }
        return Float(read - written)
    }
}
