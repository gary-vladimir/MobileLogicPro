import Foundation
import Synchronization

/// Hits of a MIDI drum pad on their way to the audio thread. One thread calls `add` and one thread calls `next`. Neither allocates or waits.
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

/// One drum sound: velocity layers (recordings at one playing strength, soft first), each with round robins (several recordings of the same strength, which play in turn).
public struct DrumSound: Sendable {
    public let layers: [[[Float]]]

    public init(layers: [[[Float]]]) {
        self.layers = layers.map { $0.filter { !$0.isEmpty } }.filter { !$0.isEmpty }
    }

    /// The sound played `semitones` higher or lower, which also makes it shorter or longer.
    public func tuned(_ semitones: Float) -> DrumSound {
        guard semitones != 0 else { return self }
        let ratio = powf(2, semitones / 12)
        return DrumSound(layers: layers.map { $0.map { DrumSound.resample($0, from: 48000 * ratio, to: 48000) } })
    }
}

/// The sounds of the pads, in the order of `Drums.notes`. The app makes a kit on the main thread, and the audio thread only reads it.
public final class DrumKit: @unchecked Sendable {
    /// pad, layer, round robin. Fixed memory, so the audio thread reads it without reference counting.
    let pads: [[[UnsafeMutableBufferPointer<Float>]]]

    /// A pad without a sound is silent.
    public init(pads: [DrumSound?]) {
        self.pads = Drums.notes.indices.map { index in
            let sound = pads.indices.contains(index) ? pads[index] : nil
            return (sound?.layers ?? []).map { $0.map { hit in
                let buffer = UnsafeMutableBufferPointer<Float>.allocate(capacity: hit.count)
                _ = buffer.initialize(from: hit)
                return buffer
            } }
        }
    }

    deinit {
        for pad in pads { for layer in pad { for hit in layer { hit.deallocate() } } }
    }
}

/// Drum sampler for a MIDI drum pad. The app writes `level`, `reverbSend`, `sensitivity` and the pad levels, and calls `load` and `collect`. The audio thread does everything else.
public final class Drums {
    /// General MIDI notes of the 9 pads (kick, snare, closed hi-hat, three toms, crash, ride, second crash), then the hi-hat pedal and the open hi-hat. With a hi-hat pedal, the hi-hat pad sends 46 while the pedal is up and 42 while it is down. The kick pedal sends the note of the kick pad.
    public static let notes: [UInt8] = [36, 38, 42, 43, 45, 48, 49, 51, 57, 44, 46]
    private static let openHat = notes.firstIndex(of: 46)!
    /// Linear gain, 1 is unity.
    public var level: Float = 1
    public var reverbSend: Float = 0.08
    /// Multiplies the velocity of each hit. Above 1 a softer hit reaches the loud layers.
    public var sensitivity: Float = 1
    /// Hits from the screen. The screen is a second thread that adds hits, so it has its own queue.
    public let taps = DrumHits()

    private let hits: DrumHits
    /// The pad sends velocity 104 at most.
    private let fullVelocity: Float = 104
    /// A second hit of the same pad in this time is a false trigger of the pad: 50 ms.
    private let retriggerFrames: Int
    /// A voice that stops fades out in this time, so it does not click: 5 ms.
    private let fadeFrames: Float
    private var lastHit: [Int]
    private var clock = 0
    /// The next round robin of each pad.
    private var turn: [Int]

    /// Linear gain of each pad. The UI thread writes it.
    private let padLevels: UnsafeMutablePointer<Float>
    /// Number of hits of each pad and the velocity of the last one. The audio thread writes them, and the screen shows the hits.
    private let hitCounts: UnsafeMutablePointer<Int>
    private let hitVelocities: UnsafeMutablePointer<Int>

    /// The kit that plays. Only the audio thread changes it. It is a retained reference that never ends on the audio thread: a kit that the audio thread stops using goes to `retired`, and `collect` releases it on the main thread.
    private var kit: Unmanaged<DrumKit>
    private let pending = Atomic<Int>(0)
    private let retired = Atomic<Int>(0)

    private struct Voice {
        var pad = -1
        var samples: UnsafeMutablePointer<Float>?
        var count = 0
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

    /// Without a kit the pads play sounds made from sine waves and noise.
    public init(sampleRate: Float, hits: DrumHits = DrumHits(), kit: DrumKit? = nil) {
        self.hits = hits
        self.kit = .passRetained(kit ?? DrumKit(pads: Drums.notes.map { DrumSound.placeholder(note: $0, sampleRate: sampleRate) }))
        retriggerFrames = Int(0.05 * sampleRate)
        fadeFrames = 0.005 * sampleRate
        lastHit = [Int](repeating: -Int(sampleRate), count: Drums.notes.count)
        turn = [Int](repeating: 0, count: Drums.notes.count)
        padLevels = .allocate(capacity: Drums.notes.count)
        padLevels.initialize(repeating: 1, count: Drums.notes.count)
        hitCounts = .allocate(capacity: Drums.notes.count)
        hitCounts.initialize(repeating: 0, count: Drums.notes.count)
        hitVelocities = .allocate(capacity: Drums.notes.count)
        hitVelocities.initialize(repeating: 0, count: Drums.notes.count)
        // Hits from before the start do not play.
        while hits.next() != nil {}
    }

    deinit {
        kit.release()
        collect()
        if let kit = Self.take(pending) { kit.release() }
        padLevels.deallocate()
        hitCounts.deallocate()
        hitVelocities.deallocate()
    }

    /// Main thread: the audio thread plays `kit` from its next block on. The sounds that play stop.
    public func load(_ kit: DrumKit) {
        collect()
        let value = Int(bitPattern: Unmanaged.passRetained(kit).toOpaque())
        let old = pending.exchange(value, ordering: .acquiringAndReleasing)
        if old != 0 { Unmanaged<DrumKit>.fromOpaque(UnsafeRawPointer(bitPattern: old)!).release() }
    }

    /// Main thread: releases the kit that the audio thread stopped using. Call it from time to time.
    public func collect() {
        Self.take(retired)?.release()
    }

    private static func take(_ slot: borrowing Atomic<Int>) -> Unmanaged<DrumKit>? {
        let value = slot.exchange(0, ordering: .acquiringAndReleasing)
        return value == 0 ? nil : Unmanaged.fromOpaque(UnsafeRawPointer(bitPattern: value)!)
    }

    /// Linear gain of the pad at index `pad` of `notes`.
    public func setLevel(_ level: Float, pad: Int) { padLevels[pad] = level }

    /// Number of hits of a pad since the start, and the velocity of the last one, 0 to 1.
    public func hits(pad: Int) -> (count: Int, velocity: Float) {
        (hitCounts[pad], Float(hitVelocities[pad]) / 127)
    }

    /// Called on the audio thread once for each block. A pad plays 2 voices at most, like a real drum: a hit fades out all voices of its pad except the newest one.
    public func handleHits() {
        // A new kit waits until the main thread has released the last one, so the audio thread never releases a kit.
        if retired.load(ordering: .acquiring) == 0, let new = Self.take(pending) {
            retired.store(Int(bitPattern: kit.toOpaque()), ordering: .releasing)
            kit = new
            for i in voices.indices { voices[i].pad = -1 }
            playing = 0
        }
        while let hit = hits.next() ?? taps.next() { play(hit) }
    }

    private func play(_ hit: (note: UInt8, velocity: UInt8)) {
        guard let pad = Drums.notes.firstIndex(of: hit.note), hit.velocity > 0,
              clock - lastHit[pad] >= retriggerFrames else { return }
        lastHit[pad] = clock
        hitVelocities[pad] = Int(hit.velocity)
        hitCounts[pad] &+= 1
        // A closed hi-hat and the pedal stop the open hi-hat, as on a real hi-hat.
        if hit.note == 42 || hit.note == 44 {
            for i in voices.indices where voices[i].pad == Self.openHat && voices[i].fade == 0 {
                voices[i].fade = voices[i].gain / fadeFrames
            }
        }
        let sound = kit._withUnsafeGuaranteedRef { $0.pads[pad] }
        guard !sound.isEmpty else { return }
        var newest = -1
        for i in voices.indices where voices[i].pad == pad && voices[i].fade == 0 {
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
            if voices[i].pad < 0 { slot = i; break }
            if voices[i].start < voices[slot].start { slot = i }
        }
        if voices[slot].pad < 0 { playing += 1 }
        let v = min(Float(hit.velocity) / fullVelocity * sensitivity, 1)
        let count = sound.count
        let layer = sound[min(Int(v * Float(count)), count - 1)]
        let hit = layer[turn[pad] % layer.count]
        // The layers carry most of the change in loudness, so the gain changes less when a sound has more layers.
        let gain = powf(v, 1 / Float(count))
        voices[slot] = Voice(pad: pad, samples: hit.baseAddress, count: hit.count, gain: gain, start: clock)
        turn[pad] &+= 1
    }

    /// The next sample of all sounds that play.
    @inline(__always)
    public func process() -> Float {
        clock &+= 1
        guard playing > 0 else { return 0 }
        var sum: Float = 0
        for i in voices.indices where voices[i].pad >= 0 {
            guard let samples = voices[i].samples else { continue }
            sum += samples[voices[i].position] * voices[i].gain * padLevels[voices[i].pad]
            voices[i].position += 1
            voices[i].gain -= voices[i].fade
            if voices[i].position == voices[i].count || voices[i].gain <= 0 {
                voices[i].pad = -1
                playing -= 1
            }
        }
        return sum * level
    }
}
