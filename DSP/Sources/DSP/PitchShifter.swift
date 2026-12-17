import Foundation

/// Changes pitch by reading a delay line faster or slower than it is written. When the read position gets too close to or too far from the write position, it jumps by exactly one period of the voice and crossfades, so the jump is inaudible. Added latency is 2 ms plus up to one period.
public final class PitchShifter {
    private static let size = 4096
    private static let mask = size - 1

    private let buffer = UnsafeMutablePointer<Float>.allocate(capacity: size)
    private let minLag: Float
    private var writeIndex = 0
    private var lag: Float
    private var fadingLag: Float = 0
    private var fade: Float = 1
    private var fadeStep: Float = 0

    public init(sampleRate: Float) {
        minLag = 0.002 * sampleRate
        lag = minLag
        buffer.initialize(repeating: 0, count: Self.size)
    }

    deinit { buffer.deallocate() }

    /// `ratio` is output pitch divided by input pitch. `period` is the input period in samples, or 0 when the input has no pitch.
    @inline(__always)
    public func process(_ x: Float, ratio: Float, period: Float) -> Float {
        buffer[writeIndex & Self.mask] = x
        let drift = ratio - 1
        lag -= drift
        if fade >= 1, period > 0 {
            if lag < minLag {
                startFade(jump: period, period: period)
            } else if lag > minLag + period {
                startFade(jump: -period, period: period)
            }
        }
        var y = read(lag)
        if fade < 1 {
            fadingLag -= drift
            y = fade * y + (1 - fade) * read(fadingLag)
            fade += fadeStep
        }
        writeIndex += 1
        return y
    }

    /// Takes one sample while the shifter is not in use, so the delay line holds no old audio at the next use.
    @inline(__always)
    public func rest(_ x: Float) {
        buffer[writeIndex & Self.mask] = x
        writeIndex += 1
    }

    private func startFade(jump: Float, period: Float) {
        fadingLag = lag
        lag += jump
        fade = 0
        fadeStep = 1 / min(max(period, 64), 512)
    }

    /// Cubic Hermite interpolation of the sample `lag` samples behind the write position.
    @inline(__always)
    private func read(_ lag: Float) -> Float {
        let clamped = min(max(lag, 2), Float(Self.size - 4))
        let whole = Int(clamped)
        let mu = 1 - (clamped - Float(whole))
        let i = writeIndex - whole - 1
        let ym1 = buffer[(i - 1) & Self.mask], y0 = buffer[i & Self.mask]
        let y1 = buffer[(i + 1) & Self.mask], y2 = buffer[(i + 2) & Self.mask]
        let c1 = 0.5 * (y1 - ym1)
        let c2 = ym1 - 2.5 * y0 + 2 * y1 - 0.5 * y2
        let c3 = 0.5 * (y2 - ym1) + 1.5 * (y0 - y1)
        return ((c3 * mu + c2) * mu + c1) * mu + y0
    }
}
