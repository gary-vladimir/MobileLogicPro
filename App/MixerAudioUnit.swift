import AVFoundation
import DSP

/// Audio unit that runs the DSP mixer inside AVAudioEngine. It takes up to four inputs of the interface. The output is always stereo.
final class MixerAudioUnit: AUAudioUnit {
    static let description = AudioComponentDescription(
        componentType: kAudioUnitType_Effect,
        componentSubType: fourCharCode("mixr"),
        componentManufacturer: fourCharCode("MLPr"),
        componentFlags: 0,
        componentFlagsMask: 0
    )

    static func register() {
        AUAudioUnit.registerSubclass(MixerAudioUnit.self, as: description, name: "MobileLogicPro: Mixer", version: 1)
    }

    /// Set before the engine starts. The audio thread reads it.
    var mixer: Mixer? {
        get { state.mixer }
        set { state.mixer = newValue }
    }

    /// Share of the available time that the mixer needs to process a block, where 1 means that the sound has gaps. It is the highest value of the last blocks and falls to half in about 0.4 seconds.
    var load: Float { state.load }

    /// Number of blocks since the start that came too late or took longer than their duration. Each one is a short gap in the sound.
    var gaps: Int { state.gaps }

    /// Memory shared with the render block. The render block must not capture `self`.
    private final class State {
        var mixer: Mixer?
        var load: Float = 0
        var gaps = 0
        /// The sample time that the next block has when no audio is skipped.
        var expected: Double = 0
        /// The last block took longer than its duration.
        var overloaded = false
        /// Seconds for one unit of `mach_absolute_time`.
        let secondsPerTick: Double

        init() {
            var timebase = mach_timebase_info_data_t()
            mach_timebase_info(&timebase)
            secondsPerTick = Double(timebase.numer) / Double(timebase.denom) / 1e9
        }

        var channels = 0
        var capacity = 0
        var input: UnsafeMutablePointer<Float>?
        var output: UnsafeMutablePointer<Float>?
        var inputList: UnsafeMutableAudioBufferListPointer?

        func allocate(channels: Int, capacity: Int) {
            release()
            self.channels = channels
            self.capacity = capacity
            input = .allocate(capacity: channels * capacity)
            output = .allocate(capacity: 2 * capacity)
            inputList = AudioBufferList.allocate(maximumBuffers: channels)
        }

        func release() {
            input?.deallocate()
            output?.deallocate()
            if let inputList { free(inputList.unsafeMutablePointer) }
            input = nil
            output = nil
            inputList = nil
        }

        deinit { release() }
    }

    private let state = State()
    private var inputBusArray: AUAudioUnitBusArray!
    private var outputBusArray: AUAudioUnitBusArray!

    override init(componentDescription: AudioComponentDescription, options: AudioComponentInstantiationOptions = []) throws {
        try super.init(componentDescription: componentDescription, options: options)
        let format = AVAudioFormat(standardFormatWithSampleRate: 48000, channels: 2)!
        inputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .input, busses: [try AUAudioUnitBus(format: format)])
        outputBusArray = AUAudioUnitBusArray(audioUnit: self, busType: .output, busses: [try AUAudioUnitBus(format: format)])
        maximumFramesToRender = 4096
    }

    override var inputBusses: AUAudioUnitBusArray { inputBusArray }
    override var outputBusses: AUAudioUnitBusArray { outputBusArray }

    /// Pairs of input and output channel counts: 1 to 4 channels in, stereo out.
    override var channelCapabilities: [NSNumber]? { [1, 2, 2, 2, 3, 2, 4, 2] }

    override func allocateRenderResources() throws {
        try super.allocateRenderResources()
        state.allocate(channels: Int(inputBusArray[0].format.channelCount), capacity: Int(maximumFramesToRender))
    }

    override func deallocateRenderResources() {
        super.deallocateRenderResources()
        state.release()
    }

    override var internalRenderBlock: AUInternalRenderBlock {
        let state = self.state
        return { _, timestamp, frameCount, _, outputData, _, pullInput in
            let frames = Int(frameCount)
            guard let pullInput, let mixer = state.mixer, let input = state.input, let output = state.output,
                  let inputList = state.inputList, frames <= state.capacity else { return kAudioUnitErr_Uninitialized }

            let byteSize = UInt32(frames * MemoryLayout<Float>.size)
            for channel in 0..<state.channels {
                inputList[channel] = AudioBuffer(mNumberChannels: 1, mDataByteSize: byteSize, mData: input + channel * state.capacity)
            }
            var flags = AudioUnitRenderActionFlags()
            let status = pullInput(&flags, timestamp, frameCount, 0, inputList.unsafeMutablePointer)
            guard status == noErr else { return status }

            let outputs = UnsafeMutableAudioBufferListPointer(outputData)
            guard outputs.count == 2 else { return kAudioUnitErr_FormatNotSupported }
            for channel in 0..<2 where outputs[channel].mData == nil {
                outputs[channel].mData = UnsafeMutableRawPointer(output + channel * state.capacity)
            }
            // The upstream node may replace the buffer pointers, so read them back from the list.
            func samples(_ channel: Int) -> UnsafePointer<Float>? {
                guard channel < state.channels, let data = inputList[channel].mData else { return nil }
                return UnsafePointer(data.assumingMemoryBound(to: Float.self))
            }
            // The system skips audio when a block is not ready in time. The sample time of the next block then does not follow.
            let time = timestamp.pointee
            let timed = time.mFlags.contains(.sampleTimeValid)
            let skipped = timed && state.expected > 0 && abs(time.mSampleTime - state.expected) >= 1
            if timed { state.expected = time.mSampleTime + Double(frames) }
            let start = mach_absolute_time()
            mixer.process(
                input1: samples(0),
                input2: samples(1),
                input3: samples(2),
                input4: samples(3),
                left: outputs[0].mData!.assumingMemoryBound(to: Float.self),
                right: outputs[1].mData!.assumingMemoryBound(to: Float.self),
                count: frames
            )
            // Time for the block divided by the duration of the block.
            let load = Float(Double(mach_absolute_time() - start) * state.secondsPerTick * Double(mixer.looper.sampleRate) / Double(max(frames, 1)))
            state.load = max(load, state.load * 0.995)
            // A block that takes too long makes the skip of the next block, so the two count as one gap.
            if load >= 1 || (skipped && !state.overloaded) { state.gaps &+= 1 }
            state.overloaded = load >= 1
            return noErr
        }
    }
}

private func fourCharCode(_ text: String) -> FourCharCode {
    text.utf8.reduce(0) { $0 << 8 | FourCharCode($1) }
}
