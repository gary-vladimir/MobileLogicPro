import Foundation

/// Echo effect: a delay line with feedback. A low-pass filter in the feedback path makes each repeat darker than the one before, like a tape or analog delay pedal.
public final class Delay {
    /// Seconds between repeats.
    public var time: Float = 0.3
    /// Level of each repeat relative to the one before, 0 to 0.9.
    public var feedback: Float = 0.3
    /// Cutoff frequency of the low-pass filter, in Hz.
    public var tone: Float = 5000

    private let sampleRate: Float
    private let mask: Int
    private let buffer: UnsafeMutablePointer<Float>
    private var writeIndex = 0
    private var lag: Float
    private var appliedTone: Float = 0
    private var coefficient: Float = 0
    private var lowPass: Float = 0

    public init(sampleRate: Float) {
        self.sampleRate = sampleRate
        // Room for 2 seconds: a quarter note at 40 BPM lasts 1.5 seconds.
        var size = 1
        while Float(size) < 2 * sampleRate { size *= 2 }
        mask = size - 1
        buffer = .allocate(capacity: size)
        buffer.initialize(repeating: 0, count: size)
        lag = time * sampleRate
    }

    deinit { buffer.deallocate() }

    /// Returns the repeats only, without the input.
    @inline(__always)
    public func process(_ x: Float) -> Float {
        if appliedTone != tone {
            appliedTone = tone
            coefficient = 1 - expf(-2 * .pi * tone / sampleRate)
        }
        // The delay time glides to a new value, so a tempo change does not click.
        lag += (min(max(time * sampleRate, 1), Float(mask - 1)) - lag) * 0.0005
        let whole = Int(lag)
        let fraction = lag - Float(whole)
        let i = writeIndex - whole
        let y = buffer[i & mask] * (1 - fraction) + buffer[(i - 1) & mask] * fraction
        lowPass += (y - lowPass) * coefficient
        buffer[writeIndex & mask] = x + lowPass * min(max(feedback, 0), 0.9)
        writeIndex += 1
        return lowPass
    }
}

/// Settings of the delay for one style of echo.
public struct DelayPreset: Sendable {
    public let name: String
    /// Delay time in beats, where 1 is a quarter note. 0 means the fixed time `seconds`.
    let beats: Float
    let seconds: Float
    let feedback: Float
    let tone: Float
    /// Recommended level of the repeats relative to the input, 0 to 1.
    public let mix: Float
    /// Tempo of the song in beats per minute, for a preset made for one song.
    public let tempo: Float?

    /// Seconds between repeats at a tempo in beats per minute.
    public func time(tempo: Float) -> Float { beats > 0 ? beats * 60 / max(tempo, 1) : seconds }

    public static let all = [
        // One fast repeat, the rockabilly sound.
        DelayPreset(name: "Slapback", beats: 0, seconds: 0.11, feedback: 0, tone: 5000, mix: 0.5, tempo: nil),
        // Dark repeats on every beat, like a tape echo.
        DelayPreset(name: "Quarter", beats: 1, seconds: 0, feedback: 0.4, tone: 2500, mix: 0.3, tempo: nil),
        // A dotted eighth note is 3/4 of a beat. Eighth notes played into it turn into a stream of sixteenth notes.
        DelayPreset(name: "Dotted 8th", beats: 0.75, seconds: 0, feedback: 0.3, tone: 5000, mix: 0.4, tempo: nil),
        // Many soft repeats that fill the space behind slow chords.
        DelayPreset(name: "Ambient", beats: 0.75, seconds: 0, feedback: 0.6, tone: 2000, mix: 0.35, tempo: nil),
        // Dotted eighth at the tempo of the original recording, with the repeats almost as loud as the picked notes.
        DelayPreset(name: "Take It All", beats: 0.75, seconds: 0, feedback: 0.35, tone: 6000, mix: 0.5, tempo: 152),
        // The intro of "Welcome to the Jungle" by Guns N' Roses: the original delay unit was set to 318 ms with five to six repeats, as loud as the picked notes.
        DelayPreset(name: "Jungle", beats: 0, seconds: 0.318, feedback: 0.45, tone: 6000, mix: 0.5, tempo: nil),
    ]
}
