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
    /// false sends input 1 to the first channel strip and input 2 to the second. true sends input 2 to the first and input 1 to the second. Input 3 and input 4 always go to the third and the fourth.
    public var swapped = false
    /// false sends the same signal to both outputs, so one speaker cable carries the full mix.
    public var stereo = false
    /// Gain applied by the limiter. Below 1 means the mix is too loud.
    public var limiterGain: Float { limiter.gain }

    private let reverb: Reverb
    private var limiter = Limiter()

    /// `loopSeconds` is the audio that the loop memory holds. With 0 the loop cannot record. `drumHits` brings the hits of a drum pad, and `drumSamples` holds the recorded drum sounds (see `Drums`).
    public init(sampleRate: Float, loopSeconds: Float = 0, drumHits: DrumHits = DrumHits(), drumSamples: [UInt8: [Float]] = [:]) {
        drums = Drums(sampleRate: sampleRate, hits: drumHits, samples: drumSamples)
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
    }

    /// Safe on the audio thread: no allocation and no locks. A nil input is silence. A channel strip runs only when its input is not nil and the strip is enabled, so an input that is missing or off needs no processing.
    public func process(input1: UnsafePointer<Float>?, input2: UnsafePointer<Float>?, input3: UnsafePointer<Float>? = nil, input4: UnsafePointer<Float>? = nil, left: UnsafeMutablePointer<Float>, right: UnsafeMutablePointer<Float>, count: Int) {
        let firstIn = first.enabled ? (swapped ? input2 : input1) : nil
        let secondIn = second.enabled ? (swapped ? input1 : input2) : nil
        let input3 = third.enabled ? input3 : nil
        let input4 = fourth.enabled ? input4 : nil
        looper.handlePresses()
        drums.handleHits()
        for i in 0..<count {
            let a = firstIn.map { first.process($0[i]) } ?? 0
            let b = secondIn.map { second.process($0[i]) } ?? 0
            var signal = a + b
            var send = a * first.reverbSend + b * second.reverbSend
            var loopSignal = (first.looped ? a : 0) + (second.looped ? b : 0)
            // The looper finds the notes in the inputs before the channel strips.
            var loopInput = (first.looped ? firstIn?[i] ?? 0 : 0) + (second.looped ? secondIn?[i] ?? 0 : 0)
            var loopSend = (first.looped ? a * first.reverbSend : 0) + (second.looped ? b * second.reverbSend : 0)
            if let input3 {
                let c = third.process(input3[i])
                signal += c
                send += c * third.reverbSend
                if third.looped {
                    loopInput += input3[i]
                    loopSignal += c
                    loopSend += c * third.reverbSend
                }
            }
            if let input4 {
                let d = fourth.process(input4[i])
                signal += d
                send += d * fourth.reverbSend
                if fourth.looped {
                    loopInput += input4[i]
                    loopSignal += d
                    loopSend += d * fourth.reverbSend
                }
            }
            let k = drums.process()
            signal += k
            send += k * drums.reverbSend
            let loop = looper.process(signal: loopSignal, send: loopSend, input: loopInput)
            let dry = signal + loop.signal
            let wet = reverb.process(send + loop.send)
            var l = dry + (stereo ? wet.left : 0.5 * (wet.left + wet.right))
            var r = stereo ? dry + wet.right : l
            limiter.process(&l, &r)
            left[i] = l
            right[i] = r
        }
    }
}
