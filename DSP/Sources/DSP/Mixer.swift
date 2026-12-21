/// Complete signal path: four channel strips with their effects, the drums of a MIDI drum pad, the loop, one shared reverb, a limiter and the stereo output. An interface with two inputs uses the first two channel strips.
public final class Mixer {
    public let first: ChannelStrip
    public let second: ChannelStrip
    public let third: ChannelStrip
    public let fourth: ChannelStrip
    /// The four channel strips in their order on the screen.
    public let strips: [ChannelStrip]
    public let looper: Looper
    public let drums: Drums
    /// The drums as the mix plays them, for the recording of the drums. A full queue drops the drums, so the recording empties it with `skip` at its start.
    public let drumRecording: SampleQueue
    /// false keeps the drums out of the loop.
    public var drumsLooped = true
    /// false sends input 1 to the first channel strip and input 2 to the second. true sends input 2 to the first and input 1 to the second. Input 3 and input 4 always go to the third and the fourth.
    public var swapped = false
    /// false sends the same signal to both outputs, so one speaker cable carries the full mix.
    public var stereo = false
    /// Gain applied by the limiter. Below 1 means the mix is too loud.
    public var limiterGain: Float { limiter.gain }
    /// Number of frames since the start where the limiter lowered the gain by more than 2 %, the amount that turns the LIMIT light on.
    public private(set) var limitedFrames = 0

    private let reverb: Reverb
    private var limiter = Limiter()
    /// Frames that the karaoke microphone comes later than the other inputs.
    private let micDelay: Int
    /// The loop sums of the other inputs, three values for each frame. They wait here for the karaoke microphone while the loop records it, so the loop gets all inputs in time with each other.
    private let waiting: UnsafeMutablePointer<Float>
    private let waitingMask: Int
    private var waitingFrame = 0

    /// `loopSeconds` is the audio that the loop memory holds. With 0 the loop cannot record. `drumHits` brings the hits of a drum pad, and `drumKit` holds the first drum sounds (see `Drums`).
    public init(sampleRate: Float, loopSeconds: Float = 0, drumHits: DrumHits = DrumHits(), drumKit: DrumKit? = nil) {
        drums = Drums(sampleRate: sampleRate, hits: drumHits, kit: drumKit)
        drumRecording = SampleQueue(capacity: Int(2 * sampleRate))
        looper = Looper(sampleRate: sampleRate, seconds: loopSeconds)
        first = ChannelStrip(sampleRate: sampleRate)
        second = ChannelStrip(sampleRate: sampleRate)
        third = ChannelStrip(sampleRate: sampleRate)
        fourth = ChannelStrip(sampleRate: sampleRate)
        second.instrument = .acousticGuitar
        fourth.instrument = .acousticGuitar
        strips = [first, second, third, fourth]
        reverb = Reverb(sampleRate: sampleRate)
        limiter.set(sampleRate: sampleRate)
        micDelay = Int((MicProfile.delay * sampleRate).rounded())
        var frames = 1
        while frames <= micDelay { frames *= 2 }
        waitingMask = frames - 1
        waiting = .allocate(capacity: 3 * frames)
        waiting.initialize(repeating: 0, count: 3 * frames)
    }

    deinit {
        waiting.deallocate()
    }

    /// The sums of one frame over the channel strips.
    private struct Frame {
        /// The mix of the channel strips and their reverb send.
        var signal: Float = 0
        var send: Float = 0
        /// The same for the channel strips that the loop records, and their inputs before the channel strips, where the looper finds the notes.
        var loopSignal: Float = 0
        var loopSend: Float = 0
        var loopInput: Float = 0
        /// The same for the karaoke microphone, which is not in the sums above.
        var lateSignal: Float = 0
        var lateSend: Float = 0
        var lateInput: Float = 0
    }

    /// Runs one channel strip for one sample and adds it to the sums. A nil input is a strip that is off or has no input.
    @inline(__always)
    private func run(_ strip: ChannelStrip, _ input: UnsafePointer<Float>?, _ index: Int, _ frame: inout Frame) {
        guard let input else { return }
        let signal = strip.process(input[index])
        let send = signal * strip.reverbSend
        frame.signal += signal
        frame.send += send
        if strip.looped, strip.enhancing {
            frame.lateSignal += signal
            frame.lateSend += send
            frame.lateInput += input[index]
        } else if strip.looped {
            frame.loopSignal += signal
            frame.loopSend += send
            frame.loopInput += input[index]
        }
    }

    /// Safe on the audio thread: no allocation and no locks. A nil input is silence. A channel strip runs only when its input is not nil and the strip is enabled, so an input that is missing or off needs no processing.
    public func process(input1: UnsafePointer<Float>?, input2: UnsafePointer<Float>?, input3: UnsafePointer<Float>? = nil, input4: UnsafePointer<Float>? = nil, left: UnsafeMutablePointer<Float>, right: UnsafeMutablePointer<Float>, count: Int) {
        let firstIn = first.enabled ? (swapped ? input2 : input1) : nil
        let secondIn = second.enabled ? (swapped ? input1 : input2) : nil
        let thirdIn = third.enabled ? input3 : nil
        let fourthIn = fourth.enabled ? input4 : nil
        let late = first.looped && first.enhancing || second.looped && second.enhancing || third.looped && third.enhancing || fourth.looped && fourth.enhancing
        let delay = late ? micDelay : 0
        looper.inputDelay = delay
        looper.handlePresses()
        drums.handleHits()
        for i in 0..<count {
            var frame = Frame()
            run(first, firstIn, i, &frame)
            run(second, secondIn, i, &frame)
            run(third, thirdIn, i, &frame)
            run(fourth, fourthIn, i, &frame)
            let drum = drums.process()
            drumRecording.write(drum)
            if drumsLooped {
                frame.loopSignal += drum
                frame.loopSend += drum * drums.reverbSend
                frame.loopInput += drum
            }
            let slot = 3 * (waitingFrame & waitingMask)
            waiting[slot] = frame.loopSignal
            waiting[slot + 1] = frame.loopSend
            waiting[slot + 2] = frame.loopInput
            let read = 3 * ((waitingFrame - delay) & waitingMask)
            waitingFrame &+= 1
            let loop = looper.process(signal: waiting[read] + frame.lateSignal, send: waiting[read + 1] + frame.lateSend, input: waiting[read + 2] + frame.lateInput)
            let dry = frame.signal + drum + loop.signal
            let wet = reverb.process(frame.send + drum * drums.reverbSend + loop.send)
            var l = dry + (stereo ? wet.left : 0.5 * (wet.left + wet.right))
            var r = stereo ? dry + wet.right : l
            limiter.process(&l, &r)
            if limiter.gain < 0.98 { limitedFrames &+= 1 }
            left[i] = l
            right[i] = r
        }
    }
}
