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
    public var reverbSend: Float = 0.15

    private let hits: DrumHits
    /// One sound for each note in `notes`.
    private let sounds: [[Float]]
    /// The pad sends velocity 104 at most.
    private let fullVelocity: Float = 104
    /// A second hit of the same pad in this time is a false trigger of the pad: 50 ms.
    private let retriggerFrames: Int
    private var lastHit: [Int]
    private var clock = 0

    private struct Voice {
        var sound = -1
        var position = 0
        var gain: Float = 0
    }

    private var voices = [Voice](repeating: Voice(), count: 16)
    private var nextVoice = 0

    public init(sampleRate: Float, hits: DrumHits = DrumHits()) {
        self.hits = hits
        // Each sound has its loudest sample at `peaks`, so the pads sound balanced.
        let peaks: [Float] = [1, 0.9, 0.5, 0.9, 0.9, 0.9, 0.6, 0.5, 0.6]
        sounds = zip(Drums.notes, peaks).map { note, peak in
            let sound = Drums.synthesize(note: note, sampleRate: sampleRate)
            let scale = peak / (sound.map(abs).max() ?? 1)
            return sound.map { $0 * scale }
        }
        retriggerFrames = Int(0.05 * sampleRate)
        lastHit = [Int](repeating: -Int(sampleRate), count: Drums.notes.count)
        // Hits from before the start do not play.
        while hits.next() != nil {}
    }

    /// Called on the audio thread once for each block.
    public func handleHits() {
        while let hit = hits.next() {
            guard let sound = Drums.notes.firstIndex(of: hit.note), hit.velocity > 0,
                  clock - lastHit[sound] >= retriggerFrames else { continue }
            lastHit[sound] = clock
            let v = min(Float(hit.velocity) / fullVelocity, 1)
            voices[nextVoice] = Voice(sound: sound, position: 0, gain: v * v)
            nextVoice = (nextVoice + 1) % voices.count
        }
    }

    /// The next sample of all sounds that play, before `level`.
    @inline(__always)
    public func process() -> Float {
        clock &+= 1
        var sum: Float = 0
        for i in voices.indices where voices[i].sound >= 0 {
            let sound = sounds[voices[i].sound]
            sum += sound[voices[i].position] * voices[i].gain
            voices[i].position += 1
            if voices[i].position == sound.count { voices[i].sound = -1 }
        }
        return sum * level
    }

    /// Sounds made from sine waves and noise. Placeholders until the app has recorded samples.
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
