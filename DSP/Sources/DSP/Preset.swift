/// Tone of a channel strip: EQ and compressor settings.
public struct Preset: Sendable {
    public let name: String
    let highPass: Float
    let lowShelf: (frequency: Float, gainDB: Float)
    let peak: (frequency: Float, gainDB: Float)
    let highShelf: (frequency: Float, gainDB: Float)
    let compressor: (thresholdDB: Float, ratio: Float, makeupDB: Float)

    static let flat = Preset(name: "Flat", highPass: 20, lowShelf: (200, 0), peak: (1000, 0), highShelf: (8000, 0), compressor: (0, 1, 0))

    public static let voice = [
        Preset(name: "Clean Natural", highPass: 90, lowShelf: (200, -2), peak: (3000, 2), highShelf: (10000, 2), compressor: (-18, 3, 3)),
        Preset(name: "Warm", highPass: 80, lowShelf: (200, 2), peak: (2500, -1.5), highShelf: (9000, -1), compressor: (-18, 3, 3)),
        Preset(name: "Bright", highPass: 110, lowShelf: (250, -3), peak: (4500, 3), highShelf: (10000, 4), compressor: (-20, 4, 4)),
        flat,
    ]

    /// The peak cut near 1 to 2 kHz reduces the harsh sound of an under-saddle pickup.
    public static let guitar = [
        Preset(name: "Natural", highPass: 80, lowShelf: (180, -2), peak: (1200, -3), highShelf: (8000, 2), compressor: (-16, 2.5, 2)),
        Preset(name: "Warm", highPass: 70, lowShelf: (150, 2), peak: (2000, -4), highShelf: (7000, -2), compressor: (-16, 2.5, 2)),
        Preset(name: "Bright", highPass: 100, lowShelf: (200, -4), peak: (3500, 2), highShelf: (8000, 4), compressor: (-16, 3, 2)),
        flat,
    ]
}
