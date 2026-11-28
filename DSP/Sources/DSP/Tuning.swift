import Foundation

/// Set of notes that pitch correction may move the voice to.
public enum Scale: Int, CaseIterable, Sendable {
    case major, minor, chromatic

    public var name: String {
        switch self {
        case .major: "Major"
        case .minor: "Minor"
        case .chromatic: "Chromatic"
        }
    }

    /// Bit `i` is set when the note `i` semitones above the key belongs to the scale.
    var mask: UInt16 {
        switch self {
        case .major: 0b1010_1011_0101
        case .minor: 0b0101_1010_1101
        case .chromatic: 0b1111_1111_1111
        }
    }
}

/// Conversions between frequency and MIDI note numbers (69 is A4, 440 Hz; one unit is one semitone).
public enum Tuning {
    public static let noteNames = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]

    public static func note(frequency: Float) -> Float { 69 + 12 * log2f(frequency / 440) }

    public static func frequency(note: Float) -> Float { 440 * powf(2, (note - 69) / 12) }

    /// Name with octave, for example "A3" for note 57.
    public static func name(note: Int) -> String { "\(noteNames[((note % 12) + 12) % 12])\(note / 12 - 1)" }

    /// `key` is 0 for C up to 11 for B.
    public static func contains(_ note: Int, key: Int, scale: Scale) -> Bool {
        scale.mask & (1 << (((note - key) % 12 + 12) % 12)) != 0
    }

    /// The note that is `steps` scale notes above `note`, or below it when `steps` is negative. 2 steps is a third, 4 steps is a fifth.
    public static func step(_ note: Int, by steps: Int, key: Int, scale: Scale) -> Int {
        var result = note
        for _ in 0..<abs(steps) {
            repeat { result += steps.signum() } while !contains(result, key: key, scale: scale)
        }
        return result
    }

    /// Nearest note of the scale. Every note is at most one semitone away from a scale note.
    public static func snap(_ note: Float, key: Int, scale: Scale) -> Float {
        let nearest = Int(note.rounded())
        var best = Float(nearest)
        var bestDistance = Float.infinity
        for candidate in (nearest - 2)...(nearest + 2) where contains(candidate, key: key, scale: scale) {
            let distance = abs(Float(candidate) - note)
            if distance < bestDistance {
                best = Float(candidate)
                bestDistance = distance
            }
        }
        return best
    }
}
