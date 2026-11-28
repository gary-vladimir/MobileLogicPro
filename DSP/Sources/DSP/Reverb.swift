import Foundation

/// Freeverb room reverb by Jezar: 8 parallel comb filters then 4 series allpass filters per side. Mono in, stereo wet signal out.
public final class Reverb {
    private static let combLengths = [1116, 1188, 1277, 1356, 1422, 1491, 1557, 1617]
    private static let allpassLengths = [556, 441, 341, 225]
    private static let stereoSpread = 23
    private static let lineCount = 2 * (combLengths.count + allpassLengths.count)

    private let feedback: Float = 0.84
    private let damping: Float = 0.2
    private var memory: UnsafeMutablePointer<Float>?
    private let start = UnsafeMutablePointer<Int>.allocate(capacity: lineCount)
    private let length = UnsafeMutablePointer<Int>.allocate(capacity: lineCount)
    private let position = UnsafeMutablePointer<Int>.allocate(capacity: lineCount)
    private let lowPass = UnsafeMutablePointer<Float>.allocate(capacity: lineCount)

    public init() {}

    deinit {
        memory?.deallocate()
        start.deallocate(); length.deallocate(); position.deallocate(); lowPass.deallocate()
    }

    /// Allocates the delay lines. Call before `process` and never from the audio thread.
    public func prepare(sampleRate: Float) {
        let scale = sampleRate / 44100
        var total = 0
        var line = 0
        for side in 0..<2 {
            for base in Self.combLengths + Self.allpassLengths {
                start[line] = total
                length[line] = Int(Float(base + side * Self.stereoSpread) * scale)
                position[line] = 0
                lowPass[line] = 0
                total += length[line]
                line += 1
            }
        }
        memory?.deallocate()
        memory = .allocate(capacity: total)
        memory!.initialize(repeating: 0, count: total)
    }

    @inline(__always)
    public func process(_ x: Float) -> (left: Float, right: Float) {
        guard let memory else { return (0, 0) }
        let input = x * 0.015
        let combs = Self.combLengths.count, perSide = Self.lineCount / 2
        var out: (Float, Float) = (0, 0)
        for side in 0..<2 {
            var sum: Float = 0
            let first = side * perSide
            for line in first..<(first + combs) {
                let cell = memory + start[line] + position[line]
                let delayed = cell.pointee
                lowPass[line] = delayed * (1 - damping) + lowPass[line] * damping
                cell.pointee = input + lowPass[line] * feedback
                position[line] = position[line] + 1 == length[line] ? 0 : position[line] + 1
                sum += delayed
            }
            for line in (first + combs)..<(first + perSide) {
                let cell = memory + start[line] + position[line]
                let delayed = cell.pointee
                cell.pointee = sum + delayed * 0.5
                position[line] = position[line] + 1 == length[line] ? 0 : position[line] + 1
                sum = delayed - sum
            }
            if side == 0 { out.0 = sum * 3 } else { out.1 = sum * 3 }
        }
        return out
    }
}
