import Foundation

/// Finds the fundamental frequency of a monophonic signal with the YIN algorithm (de Cheveigne and Kawahara, 2002). It works on a copy of the signal reduced to about 16 kHz to save CPU.
public final class PitchDetector {
    private static let lowest: Float = 70
    private static let highest: Float = 1000
    private static let threshold: Float = 0.15
    private static let silence: Float = 1e-5

    private let decimation: Int
    private let rate: Float
    private let window: Int
    private let minLag: Int
    private let maxLag: Int
    private let size: Int
    private let hop: Int
    private let ring: UnsafeMutablePointer<Float>
    private let frame: UnsafeMutablePointer<Float>
    private let difference: UnsafeMutablePointer<Float>
    private var writeIndex = 0
    private var decimationCount = 0
    private var decimationSum: Float = 0
    private var hopCount = 0

    /// Seconds between two estimates.
    public let hopSeconds: Float
    /// Latest estimate in Hz. 0 means no pitch: silence, noise or a consonant.
    public private(set) var frequency: Float = 0

    public init(sampleRate: Float) {
        decimation = max(1, Int((sampleRate / 16000).rounded()))
        rate = sampleRate / Float(decimation)
        window = Int(0.025 * rate)
        minLag = Int(rate / Self.highest)
        maxLag = Int(rate / Self.lowest)
        size = window + maxLag + 1
        hop = Int(0.005 * rate)
        hopSeconds = Float(hop) / rate
        ring = .allocate(capacity: size)
        frame = .allocate(capacity: size)
        difference = .allocate(capacity: maxLag + 2)
        ring.initialize(repeating: 0, count: size)
        frame.initialize(repeating: 0, count: size)
        difference.initialize(repeating: 0, count: maxLag + 2)
    }

    deinit {
        ring.deallocate(); frame.deallocate(); difference.deallocate()
    }

    /// Adds one sample. Returns true when `frequency` has a new estimate.
    @inline(__always)
    public func push(_ x: Float) -> Bool {
        decimationSum += x
        decimationCount += 1
        guard decimationCount == decimation else { return false }
        ring[writeIndex] = decimationSum / Float(decimation)
        writeIndex = writeIndex + 1 == size ? 0 : writeIndex + 1
        decimationSum = 0
        decimationCount = 0
        hopCount += 1
        guard hopCount == hop else { return false }
        hopCount = 0
        frequency = estimate()
        return true
    }

    private func estimate() -> Float {
        var energy: Float = 0
        for i in 0..<size {
            let index = writeIndex + i
            frame[i] = ring[index >= size ? index - size : index]
            energy += frame[i] * frame[i]
        }
        guard energy / Float(size) > Self.silence else { return 0 }

        // Cumulative mean normalized difference: near 0 at a lag equal to the period.
        var runningSum: Float = 0
        difference[0] = 1
        let samples = UnsafeRawPointer(frame)
        let size = MemoryLayout<Float>.size
        for lag in 1...(maxLag + 1) {
            // 8 differences per sum and two sums that do not depend on each other: the processor does them at the same time.
            var sum0 = SIMD8<Float>.zero, sum1 = sum0
            var j = 0
            while j + 16 <= window {
                let delta0 = samples.loadUnaligned(fromByteOffset: j * size, as: SIMD8<Float>.self) - samples.loadUnaligned(fromByteOffset: (j + lag) * size, as: SIMD8<Float>.self)
                let delta1 = samples.loadUnaligned(fromByteOffset: (j + 8) * size, as: SIMD8<Float>.self) - samples.loadUnaligned(fromByteOffset: (j + 8 + lag) * size, as: SIMD8<Float>.self)
                sum0 += delta0 * delta0
                sum1 += delta1 * delta1
                j += 16
            }
            var sum = (sum0 + sum1).sum()
            while j < window {
                let delta = frame[j] - frame[j + lag]
                sum += delta * delta
                j += 1
            }
            runningSum += sum
            difference[lag] = runningSum > 0 ? sum * Float(lag) / runningSum : 1
        }

        var lag = minLag
        while lag <= maxLag, difference[lag] >= Self.threshold { lag += 1 }
        guard lag <= maxLag else { return 0 }
        while lag < maxLag, difference[lag + 1] < difference[lag] { lag += 1 }

        // Parabolic interpolation gives a period with sub-sample precision.
        let before = difference[lag - 1], at = difference[lag], after = difference[lag + 1]
        let curve = before - 2 * at + after
        let offset = curve > 0 ? 0.5 * (before - after) / curve : 0
        return rate / (Float(lag) + offset)
    }
}
