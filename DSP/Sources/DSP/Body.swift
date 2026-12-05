/// Makes the cable signal of an acoustic guitar sound like a microphone in front of the guitar. The pickup under the saddle does not hear the resonance of the guitar body. `BodyFilter.taps` holds that resonance, measured from one guitar, and this class filters the signal with it. It adds no latency.
public final class Body {
    private let count = BodyFilter.taps.count
    /// The taps in reverse order, so the filter reads the taps and the history in the same direction.
    private let taps: UnsafeMutablePointer<Float>
    /// The last `count` input samples, written two times one after the other. So the samples from the oldest to the newest are always one block.
    private let history: UnsafeMutablePointer<Float>
    private var index = 0

    public init() {
        precondition(count % 8 == 0)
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
        // 8 products per step: the processor does them at the same time.
        var sum = SIMD8<Float>.zero
        var offset = 0
        let end = count * MemoryLayout<Float>.size
        while offset < end {
            sum += samples.loadUnaligned(fromByteOffset: offset, as: SIMD8<Float>.self) * taps.loadUnaligned(fromByteOffset: offset, as: SIMD8<Float>.self)
            offset += MemoryLayout<SIMD8<Float>>.size
        }
        return x + (sum.sum() - x) * amount
    }
}
