import Foundation

/// Set of notes that pitch correction may move the voice to.
public struct Scale: Equatable, Sendable {
    /// Bit `i` is set when the note `i` semitones above the key belongs to the scale.
    public let mask: UInt16

    /// A scale needs one note or more, so a mask without notes gives the chromatic scale.
    public init(mask: UInt16) { self.mask = mask & 0xFFF == 0 ? 0xFFF : mask & 0xFFF }

    /// `notes` are semitones above the key.
    init(_ notes: [Int]) { self.init(mask: notes.reduce(0) { $0 | 1 << UInt16($1) }) }

    public static let major = Scale([0, 2, 4, 5, 7, 9, 11])
    public static let minor = Scale([0, 2, 3, 5, 7, 8, 10])
    public static let chromatic = Scale(mask: 0xFFF)
    public static let harmonicMinor = Scale([0, 2, 3, 5, 7, 8, 11])
    public static let majorPentatonic = Scale([0, 2, 4, 7, 9])
    public static let minorPentatonic = Scale([0, 3, 5, 7, 10])

    /// The scales with a name. The app stores the index of a scale, so a new scale goes at the end.
    public static let presets: [(name: String, scale: Scale)] = [
        ("Major", major), ("Minor", minor), ("Chromatic", chromatic),
        ("Harmonic minor", harmonicMinor), ("Major pentatonic", majorPentatonic), ("Minor pentatonic", minorPentatonic),
    ]

    public var name: String { Self.presets.first { $0.scale == self }?.name ?? "Custom" }

    /// `interval` is semitones above the key, 0 to 11.
    public func contains(interval: Int) -> Bool { mask & (1 << UInt16(interval)) != 0 }

    public func toggling(interval: Int) -> Scale { Scale(mask: mask ^ (1 << UInt16(interval))) }

    /// True when the scale has the minor third and not the major third.
    public var isMinor: Bool { contains(interval: 3) && !contains(interval: 4) }

    /// The scale that the harmony voice uses. A third or a fifth needs a scale with 7 notes, so every other scale gives the major scale or the minor scale.
    var harmony: Scale { mask.nonzeroBitCount == 7 ? self : isMinor ? .minor : .major }
}

/// Conversions between frequency and MIDI note numbers (69 is A4, 440 Hz; one unit is one semitone).
public enum Tuning {
    private static let sharpNames = ["C", "C#", "D", "D#", "E", "F", "F#", "G", "G#", "A", "A#", "B"]
    private static let flatNames = ["C", "Db", "D", "Eb", "E", "F", "Gb", "G", "Ab", "A", "Bb", "B"]

    /// Names of the 12 notes from C in a song with this key and scale. A key that musicians write with flats gives flat names, for example Eb major and C minor. Every other key gives sharp names.
    public static func noteNames(key: Int, scale: Scale) -> [String] {
        let flatKeys = scale.isMinor ? [0, 2, 3, 5, 7, 10] : [1, 3, 5, 8, 10]
        return flatKeys.contains(key) ? flatNames : sharpNames
    }

    public static func note(frequency: Float) -> Float { 69 + 12 * log2f(frequency / 440) }

    public static func frequency(note: Float) -> Float { 440 * powf(2, (note - 69) / 12) }

    /// Name with octave, for example "A3" for note 57.
    public static func name(note: Int, key: Int, scale: Scale) -> String { "\(noteNames(key: key, scale: scale)[((note % 12) + 12) % 12])\(note / 12 - 1)" }

    /// `key` is 0 for C up to 11 for B.
    public static func contains(_ note: Int, key: Int, scale: Scale) -> Bool {
        scale.contains(interval: ((note - key) % 12 + 12) % 12)
    }

    /// The note that is `steps` scale notes above `note`, or below it when `steps` is negative. 2 steps is a third, 4 steps is a fifth.
    public static func step(_ note: Int, by steps: Int, key: Int, scale: Scale) -> Int {
        var result = note
        for _ in 0..<abs(steps) {
            repeat { result += steps.signum() } while !contains(result, key: key, scale: scale)
        }
        return result
    }

    /// Nearest note of the scale. A scale has one note or more, so a scale note is at most 6 semitones away.
    public static func snap(_ note: Float, key: Int, scale: Scale) -> Float {
        let nearest = Int(note.rounded())
        var best = Float(nearest)
        var bestDistance = Float.infinity
        for candidate in (nearest - 6)...(nearest + 6) where contains(candidate, key: key, scale: scale) {
            let distance = abs(Float(candidate) - note)
            if distance < bestDistance {
                best = Float(candidate)
                bestDistance = distance
            }
        }
        return best
    }
}
