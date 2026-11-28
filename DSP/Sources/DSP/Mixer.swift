/// Complete signal path: two channel strips with their effects, one shared reverb, a limiter and the stereo output.
public final class Mixer {
    public let voice: ChannelStrip
    public let guitar: ChannelStrip
    /// false sends the same signal to both outputs, so one speaker cable carries the full mix.
    public var stereo = false
    /// Gain applied by the limiter. Below 1 means the mix is too loud.
    public var limiterGain: Float { limiter.gain }

    private let reverb: Reverb
    private var limiter = Limiter()

    public init(sampleRate: Float) {
        voice = ChannelStrip(presets: Preset.voice, sampleRate: sampleRate, pitchCorrector: true)
        guitar = ChannelStrip(presets: Preset.guitar, sampleRate: sampleRate, pitchCorrector: false)
        reverb = Reverb(sampleRate: sampleRate)
        limiter.set(sampleRate: sampleRate)
    }

    /// Safe on the audio thread: no allocation and no locks. A nil input is silence.
    public func process(voice voiceIn: UnsafePointer<Float>?, guitar guitarIn: UnsafePointer<Float>?, left: UnsafeMutablePointer<Float>, right: UnsafeMutablePointer<Float>, count: Int) {
        for i in 0..<count {
            let v = voiceIn.map { voice.process($0[i]) } ?? 0
            let g = guitarIn.map { guitar.process($0[i]) } ?? 0
            let dry = v + g
            let wet = reverb.process(v * voice.reverbSend + g * guitar.reverbSend)
            var l = dry + (stereo ? wet.left : 0.5 * (wet.left + wet.right))
            var r = stereo ? dry + wet.right : l
            limiter.process(&l, &r)
            left[i] = l
            right[i] = r
        }
    }
}
