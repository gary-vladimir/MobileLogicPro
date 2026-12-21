import Foundation
import Testing
@testable import DSP

/// The signal above 4 kHz: an 8th-order Butterworth high-pass filter, which removes the notes of the test voice.
private func treble(_ x: [Float]) -> [Float] {
    var filters = [0.5098, 0.6013, 0.9000, 2.5629].map { q in
        var filter = Biquad()
        filter.set(.highPass, frequency: 4000, q: Float(q), sampleRate: sampleRate)
        return filter
    }
    return x.map { sample in filters.indices.reduce(sample) { filters[$1].process($0) } }
}

private func enhanced(_ input: [Float]) -> [Float] {
    let enhance = MicEnhance(sampleRate: sampleRate)
    return input.map { enhance.process($0, on: true) }
}

/// White noise near the level of the hiss of the karaoke microphone, 4 seconds: the level of the hiss needs about 2 seconds to settle.
private let hiss = noise(frames: Int(4 * sampleRate), amplitude: 0.002)

@Test func micEnhanceRemovesHiss() {
    #expect(dB(rms(enhanced(hiss)) / rms(hiss)) < -20)
}

@Test func micEnhanceKeepsTheVoiceAndRemovesTheHissAroundIt() {
    let voice = voiceLike(213, seconds: 4, amplitude: 0.1)
    let clean = enhanced(voice)
    let noisy = enhanced(zip(voice, hiss).map(+))
    // The bands with a note of the voice stay open, so each note keeps the level that it has without hiss. A closed band next to a note lowers the note a little.
    for harmonic in 1...6 {
        let frequency = 213 * Float(harmonic)
        #expect(abs(dB(amplitude(of: frequency, in: noisy) / amplitude(of: frequency, in: clean))) < 1.5)
    }
    // Above the notes the bands close: the hiss above 4 kHz goes down while the voice sings.
    #expect(dB(rms(treble(noisy)) / rms(treble(hiss))) < -20)
}

/// The largest step between two samples of a 150 Hz sine at amplitude 0.5.
private let steepest = 0.5 * 2 * Float.pi * 150 / sampleRate

@Test(arguments: [true, false]) func micEnhanceSwitchMakesNoClick(on: Bool) {
    let enhance = MicEnhance(sampleRate: sampleRate)
    var output: [Float] = []
    for (n, x) in sine(150, seconds: 1).enumerated() {
        // Frame 24080 is at a peak of the sine, where a hard switch makes the largest step.
        output.append(enhance.process(x, on: n < 24080 ? !on : on))
    }
    let jumps = zip(output[23000...], output[23001...]).map { abs($1 - $0) }
    #expect(jumps.max()! < steepest * 1.5)
}

/// The recording of the karaoke microphone that `MicProfile` is made from. Git ignores the `measure` folder, so the test below runs only where the file is.
private let recording = URL(fileURLWithPath: #filePath).deletingLastPathComponent().appendingPathComponent("../../../measure/voice/karaoke.wav").standardized

/// Checks Mic enhance on the real recording, and writes `measure/voice/enhanced.wav` to listen to.
@Test(.enabled(if: FileManager.default.fileExists(atPath: recording.path)))
func micEnhanceRemovesTheHissOfTheRecording() throws {
    let input = try readWAV(recording)
    let output = enhanced(input)
    try writeWAV(output, to: recording.deletingLastPathComponent().appendingPathComponent("enhanced.wav"))
    // Levels of 20 ms frames.
    func levels(_ x: [Float]) -> [Float] {
        stride(from: 0, to: x.count - 960, by: 960).map { start in 10 * log10f(x[start..<start + 960].reduce(0) { $0 + $1 * $1 } / 960 + 1e-20) }
    }

    func power(_ levels: [Float], _ frames: [Int]) -> Float {
        10 * log10f(frames.map { powf(10, levels[$0] / 10) }.reduce(0, +) / Float(frames.count))
    }
    let level = levels(input)
    let floor = level.sorted()[level.count / 10]
    // Digital silence at the start of the recording is not hiss.
    let quiet = level.map { $0 < floor + 3 && $0 > floor - 10 }
    // Pauses with 200 ms of quiet before them: the hiss alone.
    let pauses = quiet.indices.filter { i in i >= 10 && (i - 10...i).allSatisfy { quiet[$0] } }
    let singing = level.indices.filter { level[$0] > floor + 25 }
    // Above 4 kHz the hiss of the microphone is louder than the sounds of the room, which the microphone also hears.
    let hissChange = power(levels(treble(output)), pauses) - power(levels(treble(input)), pauses)
    let voiceChange = power(levels(output), singing) - power(level, singing)
    print("MIC hiss above 4 kHz in pauses: \(String(format: "%+.1f", hissChange)) dB, level of the singing: \(String(format: "%+.1f", voiceChange)) dB")
    #expect(hissChange < -14)
    #expect(abs(voiceChange) < 1.5)
}

/// Reads a mono WAV file with 16-bit or 32-bit float samples.
private func readWAV(_ url: URL) throws -> [Float] {
    let data = try Data(contentsOf: url)
    func number(_ offset: Int, _ size: Int) -> Int { (0..<size).reduce(0) { $0 | Int(data[offset + $1]) << (8 * $1) } }
    var offset = 12, format = 1
    while offset + 8 <= data.count {
        let id = String(decoding: data[offset..<offset + 4], as: UTF8.self), size = number(offset + 4, 4)
        if id == "fmt " { format = number(offset + 8, 2) }
        if id == "data" {
            let body = data[(offset + 8)..<min(offset + 8 + size, data.count)]
            return body.withUnsafeBytes { raw in
                format == 3
                    ? (0..<raw.count / 4).map { raw.loadUnaligned(fromByteOffset: 4 * $0, as: Float.self) }
                    : (0..<raw.count / 2).map { Float(raw.loadUnaligned(fromByteOffset: 2 * $0, as: Int16.self)) / 32768 }
            }
        }
        offset += 8 + size + size % 2
    }
    throw CocoaError(.fileReadCorruptFile)
}

/// Writes a mono WAV file at 48 kHz with 32-bit float samples.
private func writeWAV(_ samples: [Float], to url: URL) throws {
    var data = Data()
    func append(_ value: some FixedWidthInteger) { withUnsafeBytes(of: value.littleEndian) { data.append(contentsOf: $0) } }
    data.append(contentsOf: Array("RIFF".utf8)); append(UInt32(36 + 4 * samples.count)); data.append(contentsOf: Array("WAVEfmt ".utf8))
    append(UInt32(16)); append(UInt16(3)); append(UInt16(1)); append(UInt32(48000)); append(UInt32(4 * 48000)); append(UInt16(4)); append(UInt16(32))
    data.append(contentsOf: Array("data".utf8)); append(UInt32(4 * samples.count))
    samples.withUnsafeBytes { data.append(contentsOf: $0) }
    try data.write(to: url)
}
