/// Slow wave from -1 to 1 with a shape close to a sine. It moves a parameter of an effect.
struct Oscillator {
    private var phase: Float = 0
    private var step: Float = 0

    mutating func set(frequency: Float, sampleRate: Float) { step = frequency / sampleRate }

    @inline(__always)
    mutating func next() -> Float {
        phase += step
        if phase >= 1 { phase -= 1 }
        let triangle = 1 - 4 * abs(phase - 0.5)
        return triangle * (1.5 - 0.5 * triangle * triangle)
    }
}

/// Chorus effect: adds a copy of the input whose delay moves slowly between 13 ms and 17 ms. The movement changes the pitch of the copy by a few cents (1 cent is 1/100 of a semitone), so one voice or guitar sounds like two.
public final class Chorus {
    private static let size = 4096
    private static let mask = size - 1

    private let buffer = UnsafeMutablePointer<Float>.allocate(capacity: size)
    private let sampleRate: Float
    private var oscillator = Oscillator()
    private var writeIndex = 0

    public init(sampleRate: Float) {
        self.sampleRate = sampleRate
        buffer.initialize(repeating: 0, count: Self.size)
        oscillator.set(frequency: 0.8, sampleRate: sampleRate)
    }

    deinit { buffer.deallocate() }

    /// `amount` is the level of the copy, 0 to 1.
    @inline(__always)
    public func process(_ x: Float, amount: Float) -> Float {
        buffer[writeIndex & Self.mask] = x
        let lag = (0.015 + 0.002 * oscillator.next()) * sampleRate
        let whole = Int(lag)
        let fraction = lag - Float(whole)
        let i = writeIndex - whole
        let copy = buffer[i & Self.mask] * (1 - fraction) + buffer[(i - 1) & Self.mask] * fraction
        writeIndex += 1
        return x + amount * copy
    }
}

/// Tremolo effect: moves the volume down and up 5 times per second.
public struct Tremolo {
    private var oscillator = Oscillator()

    public init() {}

    public mutating func set(sampleRate: Float) { oscillator.set(frequency: 5, sampleRate: sampleRate) }

    /// `depth` is 0 to 1. At 1 the volume falls to silence in each cycle.
    @inline(__always)
    public mutating func process(_ x: Float, depth: Float) -> Float {
        x * (1 - depth * (0.5 + 0.5 * oscillator.next()))
    }
}
