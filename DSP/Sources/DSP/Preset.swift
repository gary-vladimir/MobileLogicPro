/// Kind of sound source on an input. It selects the presets and the effects of a channel strip.
public enum Instrument: Int, CaseIterable, Sendable {
    /// New cases go at the end: the settings store the raw value.
    case voice, acousticGuitar, electricGuitar, piano, ukulele, track

    public var name: String {
        switch self {
        case .voice: "Voice"
        case .acousticGuitar: "Acoustic guitar"
        case .electricGuitar: "Electric guitar"
        case .piano: "Piano"
        case .ukulele: "Ukulele"
        case .track: "Track"
        }
    }

    public var presets: [Preset] {
        switch self {
        case .voice: Preset.voice
        case .acousticGuitar: Preset.acousticGuitar
        case .electricGuitar: Preset.electricGuitar
        case .piano: Preset.piano
        case .ukulele: Preset.ukulele
        case .track: [Preset.flat]
        }
    }

    /// Pitch correction and harmony need one note at a time, so only the voice has them.
    public var hasPitch: Bool { self == .voice }
    /// The Body filter is measured from an acoustic guitar.
    public var hasBody: Bool { self == .acousticGuitar }
    /// Mic enhance is measured from a voice.
    public var hasEnhance: Bool { self == .voice }
    public var hasDrive: Bool { self == .acousticGuitar || self == .electricGuitar }
    /// Track is for any other instrument, for example a drum pad: it has Level and Reverb, and no other effect.
    public var hasEffects: Bool { self != .track }
    public var hasTremolo: Bool { hasEffects && self != .voice }
}

/// Tone of a channel strip: EQ and compressor settings, and for an electric guitar the amplifier.
public struct Preset: Sendable {
    public let name: String
    let highPass: Float
    let lowShelf: (frequency: Float, gainDB: Float)
    let peak: (frequency: Float, gainDB: Float)
    let highShelf: (frequency: Float, gainDB: Float)
    let compressor: (thresholdDB: Float, ratio: Float, makeupDB: Float)
    /// Adds the filter of a guitar speaker cabinet after the drive. An electric guitar that is connected without an amplifier sounds thin and harsh without it.
    let cabinet: Bool
    /// Amount of drive that fits the preset, 0 to 1. nil means that the preset does not change the drive.
    public let drive: Float?

    init(name: String, highPass: Float, lowShelf: (Float, Float), peak: (Float, Float), highShelf: (Float, Float), compressor: (Float, Float, Float), cabinet: Bool = false, drive: Float? = nil) {
        self.name = name
        self.highPass = highPass
        self.lowShelf = lowShelf
        self.peak = peak
        self.highShelf = highShelf
        self.compressor = compressor
        self.cabinet = cabinet
        self.drive = drive
    }

    static let flat = Preset(name: "Flat", highPass: 20, lowShelf: (200, 0), peak: (1000, 0), highShelf: (8000, 0), compressor: (0, 1, 0))

    public static let voice = [
        Preset(name: "Natural", highPass: 90, lowShelf: (200, -2), peak: (3000, 2), highShelf: (10000, 2), compressor: (-18, 3, 3)),
        Preset(name: "Warm", highPass: 80, lowShelf: (200, 2), peak: (2500, -1.5), highShelf: (9000, -1), compressor: (-18, 3, 3)),
        Preset(name: "Bright", highPass: 110, lowShelf: (250, -3), peak: (4500, 3), highShelf: (10000, 4), compressor: (-20, 4, 4)),
        flat,
    ]

    /// The peak cut near 1 to 2 kHz reduces the harsh sound of an under-saddle pickup.
    public static let acousticGuitar = [
        Preset(name: "Natural", highPass: 80, lowShelf: (180, -2), peak: (1200, -3), highShelf: (8000, 2), compressor: (-16, 2.5, 2)),
        Preset(name: "Warm", highPass: 70, lowShelf: (150, 2), peak: (2000, -4), highShelf: (7000, -2), compressor: (-16, 2.5, 2)),
        Preset(name: "Bright", highPass: 100, lowShelf: (200, -4), peak: (3500, 2), highShelf: (8000, 4), compressor: (-16, 3, 2)),
        flat,
    ]

    /// Amplifier sounds for a guitar that is connected without an amplifier. The EQ comes before the drive: less bass and more middle keep the distorted sound clear. Flat is for a guitar that comes from an amplifier simulator or from pedals.
    public static let electricGuitar = [
        Preset(name: "Clean", highPass: 80, lowShelf: (200, 0), peak: (2500, 2), highShelf: (6000, 3), compressor: (-18, 3, 3), cabinet: true, drive: 0),
        Preset(name: "Crunch", highPass: 100, lowShelf: (200, -3), peak: (800, 3), highShelf: (6000, 0), compressor: (0, 1, 0), cabinet: true, drive: 0.35),
        Preset(name: "Lead", highPass: 120, lowShelf: (200, -4), peak: (1000, 5), highShelf: (6000, 0), compressor: (0, 1, 0), cabinet: true, drive: 0.75),
        flat,
    ]

    public static let piano = [
        Preset(name: "Natural", highPass: 40, lowShelf: (150, -1), peak: (2500, 1), highShelf: (9000, 1.5), compressor: (-16, 2, 1.5)),
        Preset(name: "Warm", highPass: 40, lowShelf: (150, 2), peak: (3000, -2), highShelf: (8000, -2), compressor: (-16, 2, 1.5)),
        Preset(name: "Bright", highPass: 60, lowShelf: (200, -2), peak: (4000, 2), highShelf: (9000, 4), compressor: (-16, 2.5, 2)),
        flat,
    ]

    /// A ukulele sounds higher than a guitar, so the high-pass filter is higher. The peak cut near 1.5 kHz reduces the harsh sound of an under-saddle pickup.
    public static let ukulele = [
        Preset(name: "Natural", highPass: 100, lowShelf: (250, -2), peak: (1500, -3), highShelf: (8000, 2), compressor: (-16, 2.5, 2)),
        Preset(name: "Warm", highPass: 90, lowShelf: (250, 2), peak: (2500, -4), highShelf: (7000, -2), compressor: (-16, 2.5, 2)),
        Preset(name: "Bright", highPass: 120, lowShelf: (300, -3), peak: (4000, 2), highShelf: (9000, 3), compressor: (-16, 3, 2)),
        flat,
    ]
}
