/// Finds the moments where a note starts, so a press of a loop button can move to the note that the player meant.
///
/// The detector follows the energy of the input with a fast filter (4 ms) and a slow filter (50 ms). The energy counts high frequencies more, because the attack of a plucked or strummed string is bright. A note starts when the fast level is 2.5 times the slow level and 4 times the noise of the input. The noise is the lowest slow level of the last 8 seconds, so the detector gives the same result at any input gain.
///
/// One strum gives several attacks, and the hand can make a soft noise before the note. So the detector takes all attacks within 100 ms as one note. The note starts where the level first reaches one eighth of its peak. This moment can move later while the note grows, so `note` is final 100 ms after the first attack.
///
/// A note that does not stand out from the sound before it is not found, for example a soft note that follows a loud one closely. That is intended: a press without a clear note keeps its own moment.
final class NoteDetector {
    /// Frame where the latest note starts.
    private(set) var note = Int.min / 2
    /// Number of notes found. It goes up by one with each new note.
    private(set) var notes = 0
    /// true while the input is not louder than its noise.
    private(set) var quiet = true

    private let fastStep: Float
    private let slowStep: Float
    private let span: Int
    private let second: Int
    private var fast: Float = 0
    private var slow: Float = 0
    private var previous: Float = 0
    /// The lowest slow level of each of the last 8 seconds, and of the second that runs.
    private let lows: UnsafeMutablePointer<Float>
    private var low = Float.greatestFiniteMagnitude
    private var lowIndex = 0
    private var lowFrames = 0
    private var warm: Int
    private var floor = Float.greatestFiniteMagnitude
    /// true while the attacks of one note arrive.
    private var growing = false
    /// false from a note until the level settles, so the same note does not count two times.
    private var ready = true
    private var first = 0
    private var peak: Float = 0
    private var base: Float = 0
    /// The frames where the level first reached `base`, 2 times `base`, 4 times `base` and so on.
    private let crossings: UnsafeMutablePointer<Int>
    private var levels = 0

    private static let ladder = 24
    private static let seconds = 8
    private static let brightness: Float = 100
    private static let ratio: Float = 2.5
    private static let overNoise: Float = 4
    private static let silence: Float = 1e-7

    init(sampleRate: Float) {
        fastStep = 1 / (0.004 * sampleRate)
        slowStep = 1 / (0.05 * sampleRate)
        span = Int(0.1 * sampleRate)
        second = Int(sampleRate)
        warm = Int(0.25 * sampleRate)
        lows = .allocate(capacity: Self.seconds)
        lows.initialize(repeating: .greatestFiniteMagnitude, count: Self.seconds)
        crossings = .allocate(capacity: Self.ladder)
        crossings.initialize(repeating: 0, count: Self.ladder)
    }

    deinit {
        lows.deallocate()
        crossings.deallocate()
    }

    /// Frames from the first attack of a note until `note` is final.
    var settleFrames: Int { span }

    @inline(__always)
    func process(_ input: Float, frame: Int) {
        let step = input - previous
        previous = input
        let energy = input * input + Self.brightness * step * step
        fast += (energy - fast) * fastStep
        slow += (energy - slow) * slowStep

        // The slow level starts at 0, so its first quarter of a second does not count for the noise.
        if warm > 0 {
            warm -= 1
        } else if slow < low {
            low = slow
            if low < floor { floor = low }
        }
        lowFrames += 1
        if lowFrames == second {
            lowFrames = 0
            lows[lowIndex] = low
            lowIndex = (lowIndex + 1) % Self.seconds
            low = .greatestFiniteMagnitude
            floor = .greatestFiniteMagnitude
            for index in 0..<Self.seconds where lows[index] < floor { floor = lows[index] }
        }
        let threshold = max(Self.silence, Self.overNoise * floor)
        quiet = fast <= threshold && slow <= threshold

        let rising = fast > threshold && fast > Self.ratio * slow
        if growing {
            if fast > peak {
                peak = fast
                var level = base
                for _ in 0..<levels { level *= 2 }
                while levels < Self.ladder, fast >= level {
                    crossings[levels] = frame
                    levels += 1
                    level *= 2
                }
                var index = 0
                level = base
                while index < levels - 1, level < peak * 0.125 {
                    index += 1
                    level *= 2
                }
                note = crossings[index]
            }
            if frame - first >= span {
                growing = false
                ready = false
            }
        } else if rising, ready {
            growing = true
            first = frame
            peak = fast
            base = fast
            crossings[0] = frame
            levels = 1
            note = frame
            notes &+= 1
        } else if !rising, fast < 0.5 * Self.ratio * slow || fast < threshold {
            ready = true
        }
    }
}
