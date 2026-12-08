/// Makes the cable signal of an acoustic guitar sound like a microphone in front of the guitar. The pickup under the saddle does not hear the resonance of the guitar body. `BodyFilter.taps` holds that resonance, measured from one guitar, and this class filters the signal with it. It adds no latency.
public final class Body {
    private let count = BodyFilter.taps.count
    /// The taps in reverse order, so the filter reads the taps and the history in the same direction.
    private let taps: UnsafeMutablePointer<Float>
    /// The last `count` input samples, written two times one after the other. So the samples from the oldest to the newest are always one block.
    private let history: UnsafeMutablePointer<Float>
    private var index = 0

    public init() {
        precondition(count % 32 == 0)
        taps = .allocate(capacity: count)
        history = .allocate(capacity: 2 * count)
        for (i, tap) in BodyFilter.taps.enumerated() { taps[count - 1 - i] = tap }
        history.initialize(repeating: 0, count: 2 * count)
    }

    deinit {
        taps.deallocate(); history.deallocate()
    }

    /// `amount` is the share of the microphone sound, 0 to 1. At 0 the output is the input, at 1 it is the microphone sound alone.
    @inline(__always)
    public func process(_ x: Float, amount: Float) -> Float {
        // The history takes every sample, so it holds no old audio when the amount rises above 0.
        history[index] = x
        history[index + count] = x
        index = index + 1 == count ? 0 : index + 1
        guard amount > 0 else { return x }
        let samples = UnsafeRawPointer(history + index), taps = UnsafeRawPointer(self.taps)
        // 8 products per sum: the processor does them at the same time. Four sums that do not depend on each other: the processor does not wait for one addition before it starts the next.
        var sum0 = SIMD8<Float>.zero, sum1 = sum0, sum2 = sum0, sum3 = sum0
        var offset = 0
        let step = MemoryLayout<SIMD8<Float>>.size
        let end = count * MemoryLayout<Float>.size
        while offset < end {
            sum0 += samples.loadUnaligned(fromByteOffset: offset, as: SIMD8<Float>.self) * taps.loadUnaligned(fromByteOffset: offset, as: SIMD8<Float>.self)
            sum1 += samples.loadUnaligned(fromByteOffset: offset + step, as: SIMD8<Float>.self) * taps.loadUnaligned(fromByteOffset: offset + step, as: SIMD8<Float>.self)
            sum2 += samples.loadUnaligned(fromByteOffset: offset + 2 * step, as: SIMD8<Float>.self) * taps.loadUnaligned(fromByteOffset: offset + 2 * step, as: SIMD8<Float>.self)
            sum3 += samples.loadUnaligned(fromByteOffset: offset + 3 * step, as: SIMD8<Float>.self) * taps.loadUnaligned(fromByteOffset: offset + 3 * step, as: SIMD8<Float>.self)
            offset += 4 * step
        }
        return x + (((sum0 + sum1) + (sum2 + sum3)).sum() - x) * amount
    }
}
