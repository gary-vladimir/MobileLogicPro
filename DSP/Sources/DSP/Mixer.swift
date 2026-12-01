/// Complete signal path: two channel strips with their effects, one shared reverb, a limiter and the stereo output.
public final class Mixer {
    public let first: ChannelStrip
    public let second: ChannelStrip
    /// false sends input 1 to the first channel strip and input 2 to the second. true sends input 2 to the first and input 1 to the second.
    public var swapped = false
    /// false sends the same signal to both outputs, so one speaker cable carries the full mix.
    public var stereo = false
    /// Gain applied by the limiter. Below 1 means the mix is too loud.
    public var limiterGain: Float { limiter.gain }

    private let reverb: Reverb
    private var limiter = Limiter()

    public init(sampleRate: Float) {
        first = ChannelStrip(sampleRate: sampleRate)
        second = ChannelStrip(sampleRate: sampleRate)
        second.instrument = .acousticGuitar
        reverb = Reverb(sampleRate: sampleRate)
        limiter.set(sampleRate: sampleRate)
    }

    /// Safe on the audio thread: no allocation and no locks. A nil input is silence.
    public func process(input1: UnsafePointer<Float>?, input2: UnsafePointer<Float>?, left: UnsafeMutablePointer<Float>, right: UnsafeMutablePointer<Float>, count: Int) {
        let firstIn = swapped ? input2 : input1
        let secondIn = swapped ? input1 : input2
        for i in 0..<count {
            let a = first.process(firstIn?[i] ?? 0)
            let b = second.process(secondIn?[i] ?? 0)
            let dry = a + b
            let wet = reverb.process(a * first.reverbSend + b * second.reverbSend)
            var l = dry + (stereo ? wet.left : 0.5 * (wet.left + wet.right))
            var r = stereo ? dry + wet.right : l
            limiter.process(&l, &r)
            left[i] = l
            right[i] = r
        }
    }
}
