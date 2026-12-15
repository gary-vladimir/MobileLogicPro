import Foundation
import Synchronization

/// Hits of a MIDI drum pad on their way from the MIDI thread to the audio thread. One thread calls `add` and one thread calls `next`. Neither allocates or waits.
public final class DrumHits: @unchecked Sendable {
    private static let capacity = 64
    /// Each slot holds the note in bits 8 to 15 and the velocity in bits 0 to 7.
    private let slots: UnsafeMutablePointer<Int>
    private let written = Atomic<Int>(0)
    private let read = Atomic<Int>(0)

    public init() {
        slots = .allocate(capacity: Self.capacity)
        slots.initialize(repeating: 0, count: Self.capacity)
    }

    deinit { slots.deallocate() }

    /// A note on. A full queue drops the hit.
    public func add(note: UInt8, velocity: UInt8) {
        let index = written.load(ordering: .relaxed)
        guard index - read.load(ordering: .acquiring) < Self.capacity else { return }
        slots[index % Self.capacity] = Int(note) << 8 | Int(velocity)
        written.store(index + 1, ordering: .releasing)
    }

    /// The oldest hit that the audio thread has not taken.
    public func next() -> (note: UInt8, velocity: UInt8)? {
        let index = read.load(ordering: .relaxed)
        guard index != written.load(ordering: .acquiring) else { return nil }
        let value = slots[index % Self.capacity]
        read.store(index + 1, ordering: .releasing)
        return (UInt8(value >> 8 & 0xFF), UInt8(value & 0xFF))
    }
}

/// Drum sampler for a MIDI drum pad. The sounds follow the General MIDI drum notes. The app writes `level` and `reverbSend`. The audio thread does everything else.
public final class Drums {
    /// General MIDI notes that have a sound: kick, snare, closed hi-hat, three toms, crash, ride, second crash.
    public static let notes: [UInt8] = [36, 38, 42, 43, 45, 48, 49, 51, 57]
    /// Linear gain, 1 is unity.
    public var level: Float = 1
    public var reverbSend: Float = 0.08

    private let hits: DrumHits
    /// One sound for each note in `notes`.
    private let sounds: [[Float]]
    /// The pad sends velocity 104 at most.
    private let fullVelocity: Float = 104
    /// A second hit of the same pad in this time is a false trigger of the pad: 50 ms.
    private let retriggerFrames: Int
    /// A voice that stops fades out in this time, so it does not click: 5 ms.
    private let fadeFrames: Float
    private var lastHit: [Int]
    private var clock = 0

    private struct Voice {
        var sound = -1
        var position = 0
        var gain: Float = 0
        /// Gain that the voice loses per sample. Above 0 while the voice fades out.
        var fade: Float = 0
        /// The value of `clock` at the hit.
        var start = 0
    }

    private var voices = [Voice](repeating: Voice(), count: 32)
    /// Number of voices that play, so silence needs no work.
    private var playing = 0

    /// `samples` holds recorded sounds for some notes, at `sampleRate`, with their level set. The other notes play synthesized sounds.
    public init(sampleRate: Float, hits: DrumHits = DrumHits(), samples: [UInt8: [Float]] = [:]) {
        self.hits = hits
        // Each synthesized sound has its loudest sample at `peaks`, so the pads sound balanced.
        let peaks: [Float] = [1, 0.9, 0.5, 0.9, 0.9, 0.9, 0.6, 0.5, 0.6]
        sounds = zip(Drums.notes, peaks).map { note, peak in
            if let sample = samples[note], !sample.isEmpty { return sample }
            let sound = Drums.synthesize(note: note, sampleRate: sampleRate)
            let scale = peak / (sound.map(abs).max() ?? 1)
            return sound.map { $0 * scale }
        }
        retriggerFrames = Int(0.05 * sampleRate)
        fadeFrames = 0.005 * sampleRate
        lastHit = [Int](repeating: -Int(sampleRate), count: Drums.notes.count)
        // Hits from before the start do not play.
        while hits.next() != nil {}
    }

    /// Called on the audio thread once for each block. A pad plays 2 voices at most, like a real drum: a hit fades out all voices of its pad except the newest one.
    public func handleHits() {
        while let hit = hits.next() {
            guard let sound = Drums.notes.firstIndex(of: hit.note), hit.velocity > 0,
                  clock - lastHit[sound] >= retriggerFrames else { continue }
            lastHit[sound] = clock
            var newest = -1
            for i in voices.indices where voices[i].sound == sound && voices[i].fade == 0 {
                if newest >= 0, voices[newest].start > voices[i].start {
                    voices[i].fade = voices[i].gain / fadeFrames
                } else {
                    if newest >= 0 { voices[newest].fade = voices[newest].gain / fadeFrames }
                    newest = i
                }
            }
            // A free voice, or else the oldest one.
            var slot = 0
            for i in voices.indices {
                if voices[i].sound < 0 { slot = i; break }
                if voices[i].start < voices[slot].start { slot = i }
            }
            if voices[slot].sound < 0 { playing += 1 }
            let v = min(Float(hit.velocity) / fullVelocity, 1)
            voices[slot] = Voice(sound: sound, gain: v * v, start: clock)
        }
    }

    /// The next sample of all sounds that play.
    @inline(__always)
    public func process() -> Float {
        clock &+= 1
        guard playing > 0 else { return 0 }
        var sum: Float = 0
        for i in voices.indices where voices[i].sound >= 0 {
            let sound = sounds[voices[i].sound]
            sum += sound[voices[i].position] * voices[i].gain
            voices[i].position += 1
            voices[i].gain -= voices[i].fade
            if voices[i].position == sound.count || voices[i].gain <= 0 {
                voices[i].sound = -1
                playing -= 1
            }
        }
        return sum * level
    }

    /// Converts a sound from `from` Hz to `to` Hz by linear interpolation.
    public static func resample(_ sound: [Float], from: Float, to: Float) -> [Float] {
        guard from != to, sound.count > 1 else { return sound }
        let step = from / to
        let count = Int(Float(sound.count - 1) / step) + 1
        return (0..<count).map { i in
            let x = Float(i) * step
            let j = min(Int(x), sound.count - 2)
            let t = x - Float(j)
            return sound[j] * (1 - t) + sound[j + 1] * t
        }
    }

    /// Reads a 16-bit PCM WAV file. A stereo file becomes mono. nil for another format.
    public static func readWAV(_ bytes: [UInt8]) -> (samples: [Float], sampleRate: Float)? {
        func u16(_ i: Int) -> Int { Int(bytes[i]) | Int(bytes[i + 1]) << 8 }
        func u32(_ i: Int) -> Int { u16(i) | u16(i + 2) << 16 }
        guard bytes.count > 12, bytes[0..<4].elementsEqual("RIFF".utf8), bytes[8..<12].elementsEqual("WAVE".utf8) else { return nil }
        var channels = 0, rate = 0, bits = 0
        var offset = 12
        while offset + 8 <= bytes.count {
            let size = u32(offset + 4)
            let body = offset + 8
            if bytes[offset..<offset + 4].elementsEqual("fmt ".utf8), body + 16 <= bytes.count {
                guard u16(body) == 1 else { return nil }
                channels = u16(body + 2)
                rate = u32(body + 4)
                bits = u16(body + 14)
            } else if bytes[offset..<offset + 4].elementsEqual("data".utf8) {
                guard bits == 16, channels > 0 else { return nil }
                let frames = min(size, bytes.count - body) / (2 * channels)
                let samples = (0..<frames).map { frame in
                    var sum: Float = 0
                    for c in 0..<channels { sum += Float(Int16(truncatingIfNeeded: u16(body + 2 * (frame * channels + c)))) }
                    return sum / Float(channels) / 32768
                }
                return (samples, Float(rate))
            }
            offset = body + size + size % 2
        }
        return nil
    }

    /// Sounds made from sine waves and noise, for a note without a recorded sound.
    static func synthesize(note: UInt8, sampleRate: Float) -> [Float] {
        var seed: UInt32 = UInt32(note) &* 2_654_435_761
        func noise() -> Float {
            seed = seed &* 1_664_525 &+ 1_013_904_223
            return Float(seed >> 8) / Float(1 << 23) - 1
        }
        func make(seconds: Float, _ sample: (Float) -> Float) -> [Float] {
            (0..<Int(seconds * sampleRate)).map { sample(Float($0) / sampleRate) }
        }
        /// A sine that falls from `start` Hz to `end` Hz.
        func drum(start: Float, end: Float, sweep: Float, decay: Float, seconds: Float) -> [Float] {
            var phase: Float = 0
            return make(seconds: seconds) { t in
                phase += 2 * .pi * (end + (start - end) * expf(-t / sweep)) / sampleRate
                return sinf(phase) * expf(-t / decay)
            }
        }
        func filteredNoise(highPass: Float, decay: Float, seconds: Float) -> [Float] {
            var filter = Biquad()
            filter.set(.highPass, frequency: highPass, sampleRate: sampleRate)
            return make(seconds: seconds) { t in filter.process(noise()) * expf(-t / decay) }
        }
        func mix(_ a: [Float], _ b: [Float], _ gainB: Float) -> [Float] {
            var out = a + [Float](repeating: 0, count: max(b.count - a.count, 0))
            for i in b.indices { out[i] += b[i] * gainB }
            return out
        }
        switch note {
        case 36: return mix(drum(start: 160, end: 50, sweep: 0.03, decay: 0.25, seconds: 0.8), filteredNoise(highPass: 2000, decay: 0.004, seconds: 0.02), 0.3)
        case 38: return mix(drum(start: 300, end: 185, sweep: 0.01, decay: 0.07, seconds: 0.4), filteredNoise(highPass: 1500, decay: 0.12, seconds: 0.6), 0.6)
        case 42: return filteredNoise(highPass: 7000, decay: 0.03, seconds: 0.2)
        case 43: return drum(start: 130, end: 85, sweep: 0.05, decay: 0.35, seconds: 1.2)
        case 45: return drum(start: 170, end: 110, sweep: 0.05, decay: 0.3, seconds: 1.0)
        case 48: return drum(start: 220, end: 150, sweep: 0.05, decay: 0.25, seconds: 0.9)
        case 49: return filteredNoise(highPass: 4000, decay: 0.6, seconds: 2.5)
        case 57: return filteredNoise(highPass: 3500, decay: 0.5, seconds: 2.0)
        default:
            // Ride: a bell of three tones over quiet noise.
            let bell = make(seconds: 1.5) { t in (sinf(2 * .pi * 3100 * t) + sinf(2 * .pi * 4370 * t) + sinf(2 * .pi * 5230 * t)) / 3 * expf(-t / 0.5) }
            return mix(bell, filteredNoise(highPass: 6000, decay: 0.4, seconds: 1.5), 0.3)
        }
    }
}
