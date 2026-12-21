/// Made by tools/mic_profile.py from two recordings of the same singing: a studio microphone and a karaoke microphone. Do not edit.
enum MicProfile {
    /// Center frequency of each band in Hz: third octaves from 125 Hz to 12.7 kHz.
    static let frequencies: [Float] = [125, 157.49, 198.425, 250, 314.98, 396.85, 500, 629.961, 793.701, 1000, 1259.92, 1587.4, 2000, 2519.84, 3174.8, 4000, 5039.68, 6349.6, 8000, 10079.4, 12699.2]
    /// Q of the filters of the bands: a third octave.
    static let q: Float = 4.31847
    /// Gain of each band in dB that gives the karaoke microphone the tone of the studio microphone.
    static let gains: [Float] = [-5.95053, -3.39092, -0.689567, -0.0807194, 2.88374, 1.02204, 0.0521472, 0.802504, 2.19458, -1.02755, 1.75922, -2.10812, 0.107326, 1.59702, -0.0508501, -2.2168, -3.99933, -6.3257, 1.64075, 6.8388, 5.56181]
    /// Power of the hiss in each band, relative to the power of the hiss above `hissFrequency`.
    static let hiss: [Float] = [0.0303881, 0.0234498, 0.0236576, 0.0215202, 0.0209024, 0.020045, 0.0224859, 0.0198005, 0.020442, 0.0228558, 0.0263487, 0.0325421, 0.0387154, 0.0481331, 0.0601604, 0.0821674, 0.101446, 0.111959, 0.108802, 0.102841, 0.1284]
    /// Seconds over which each band measures its level.
    static let envelopeTimes: [Float] = [0.0690956, 0.0548412, 0.0435275, 0.0345478, 0.0274206, 0.0217637, 0.0172739, 0.0137103, 0.0108819, 0.00863695, 0.00685515, 0.00544094, 0.005, 0.005, 0.005, 0.005, 0.005, 0.005, 0.005, 0.005, 0.005]
    /// The karaoke microphone has no voice below `highPass` and above `lowPass`, in Hz.
    static let highPass: Float = 100
    static let lowPass: Float = 12000
    /// Above this frequency in Hz the karaoke microphone gives hiss alone. Its level, measured over `hissTime` seconds, gives the level of the hiss in each band.
    static let hissFrequency: Float = 15000
    static let hissTime: Float = 1.0
    /// A band whose level is less than `threshold` dB above its hiss gets `slope` dB quieter for each dB below, to at most `floor` dB.
    static let threshold: Float = 8.3
    static let slope: Float = 4.0
    static let floor: Float = -24.0
    /// Seconds for a band to open and to close.
    static let attack: Float = 0.002
    static let release: Float = 0.08
    /// Linear gain that keeps the loudness of the voice.
    static let outputGain: Float = 0.956558
    /// Seconds that the karaoke microphone comes later than the studio microphone: the time of its wireless link.
    static let delay: Float = 0.0271042
}
