import CAndroid
import DSP

/// The functions of `Native.kt`, which has their documentation. The first two parameters are the Java environment and the Kotlin object.
private nonisolated(unsafe) var engine: Engine?
/// The hits of the drum pad. Each engine takes them from here.
private let drumHits = DrumHits()
private nonisolated(unsafe) let library = DrumLibrary()

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_instruments")
public func instruments(environment: UnsafeMutablePointer<JNIEnv?>, _: OpaquePointer?) -> jstring? {
    let lines = Instrument.allCases.map { instrument in
        let has = [instrument.hasBody, instrument.hasEnhance, instrument.hasDrive, instrument.hasEffects, instrument.hasTremolo, instrument.hasPitch].map { $0 ? "1" : "0" }.joined()
        let presets = instrument.presets.map { "\($0.name)=\($0.drive.map { "\($0)" } ?? "")" }
        return ([instrument.name, has] + presets).joined(separator: ";")
    }
    return java_string(environment, lines.joined(separator: "\n"))
}

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_delayPresets")
public func delayPresets(environment: UnsafeMutablePointer<JNIEnv?>, _: OpaquePointer?) -> jstring? {
    java_string(environment, DelayPreset.all.map { "\($0.name);\($0.mix);\($0.tempo.map { "\($0)" } ?? "")" }.joined(separator: "\n"))
}

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_scales")
public func scales(environment: UnsafeMutablePointer<JNIEnv?>, _: OpaquePointer?) -> jstring? {
    java_string(environment, Scale.presets.map { "\($0.name);\($0.scale.mask)" }.joined(separator: "\n"))
}

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_noteNames")
public func noteNames(environment: UnsafeMutablePointer<JNIEnv?>, _: OpaquePointer?, key: Int32, scale: Int32) -> jstring? {
    java_string(environment, Tuning.noteNames(key: Int(key), scale: Scale(mask: UInt16(truncatingIfNeeded: scale))).joined(separator: ";"))
}

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_makeKit")
public func makeKit(environment: UnsafeMutablePointer<JNIEnv?>, _: OpaquePointer?, assets: jobject, sounds: jstring, key: Int32, tempo: Float) -> Int64 {
    guard let manager = AAssetManager_fromJava(environment, assets), let characters = string_open(environment, sounds) else { return 0 }
    let list = String(cString: characters)
    string_close(environment, sounds, characters)
    let kit = library.kit(list.split(separator: ";"), key: Int(key), tempo: tempo, assets: manager)
    return Int64(Int(bitPattern: Unmanaged.passRetained(kit).toOpaque()))
}

private func takeKit(_ kit: Int64) -> DrumKit? {
    UnsafeRawPointer(bitPattern: Int(kit)).map { Unmanaged<DrumKit>.fromOpaque($0).takeRetainedValue() }
}

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_useKit")
public func useKit(_: OpaquePointer?, _: OpaquePointer?, kit: Int64) {
    guard let kit = takeKit(kit) else { return }
    engine?.mixer.drums.load(kit)
}

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_prepare")
public func prepare(_: OpaquePointer?, _: OpaquePointer?, inputs: Int32, kit: Int64) {
    // The old engine goes first: the loop memory of each one is 115 MB.
    engine = nil
    engine = Engine(inputs: Int(inputs), drumHits: drumHits, drumKit: takeKit(kit))
}

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_run")
public func run(_: OpaquePointer?, _: OpaquePointer?, file: Int32, clock: Int32, control: Int32,
                inputInterface: Int32, inputAlternate: Int32, inputEndpoint: Int32, inputPacket: Int32, inputChannels: Int32, inputBytes: Int32,
                outputInterface: Int32, outputAlternate: Int32, outputEndpoint: Int32, outputPacket: Int32, outputChannels: Int32, outputBytes: Int32) -> Int32 {
    let input = Stream(interface: UInt32(inputInterface), alternate: UInt32(inputAlternate), endpoint: inputEndpoint, maxPacket: Int(inputPacket), channels: Int(inputChannels), sampleBytes: Int(inputBytes))
    let output = Stream(interface: UInt32(outputInterface), alternate: UInt32(outputAlternate), endpoint: outputEndpoint, maxPacket: Int(outputPacket), channels: Int(outputChannels), sampleBytes: Int(outputBytes))
    return engine?.run(file: file, clock: clock, control: UInt32(control), input: input, output: output) ?? 0
}

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_stop")
public func stop(_: OpaquePointer?, _: OpaquePointer?) { engine?.running = false }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_setStrip")
public func setStrip(_: OpaquePointer?, _: OpaquePointer?, strip: Int32, instrument: Int32, preset: Int32, gain: Float, muted: Bool, enabled: Bool, reverb: Float, looped: Bool,
                     body: Float, enhance: Bool, drive: Float, chorus: Float, tremolo: Float, delay: Float, delayPreset: Int32, tempo: Float,
                     correction: Bool, strength: Float, retuneTime: Float, harmonySteps: Int32, harmonyLevel: Float, key: Int32, scale: Int32, noKey: Bool) {
    guard let strip = engine?.mixer.strips[Int(strip)] else { return }
    strip.instrument = Instrument(rawValue: Int(instrument)) ?? .voice
    strip.presetIndex = Int(preset)
    strip.gain = gain
    strip.muted = muted
    strip.enabled = enabled
    strip.reverbSend = reverb
    strip.looped = looped
    strip.body = body
    strip.enhance = enhance
    strip.drive = drive
    strip.chorus = chorus
    strip.tremolo = tremolo
    strip.delay = delay
    strip.delayPreset = Int(delayPreset)
    strip.tempo = tempo
    strip.pitchCorrection = correction
    strip.corrector.key = Int(key)
    strip.corrector.scale = Scale(mask: UInt16(truncatingIfNeeded: scale))
    strip.corrector.noKey = noKey
    strip.corrector.strength = strength
    strip.corrector.retuneTime = retuneTime
    strip.corrector.harmonySteps = Int(harmonySteps)
    strip.corrector.harmonyLevel = harmonyLevel
}

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_setMix")
public func setMix(_: OpaquePointer?, _: OpaquePointer?, volume: Float, stereo: Bool, swapped: Bool, loopLevel: Float, loopSnap: Bool,
                   drumLevel: Float, drumReverb: Float, drumSensitivity: Float, drumsLooped: Bool) {
    guard let engine else { return }
    let mixer = engine.mixer
    engine.volume = volume
    mixer.stereo = stereo
    mixer.swapped = swapped
    mixer.looper.level = loopLevel
    mixer.looper.snap = loopSnap
    mixer.drums.level = drumLevel
    mixer.drums.reverbSend = drumReverb
    mixer.drums.sensitivity = drumSensitivity
    mixer.drumsLooped = drumsLooped
}

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_setPadLevel")
public func setPadLevel(_: OpaquePointer?, _: OpaquePointer?, pad: Int32, level: Float) { engine?.mixer.drums.setLevel(level, pad: Int(pad)) }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_press")
public func press(_: OpaquePointer?, _: OpaquePointer?, button: Int32) {
    guard let button = Looper.Button(rawValue: Int(button)) else { return }
    engine?.mixer.looper.press(button)
}

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_tap")
public func tap(_: OpaquePointer?, _: OpaquePointer?, pad: Int32, velocity: Int32) {
    engine?.mixer.drums.taps.add(note: Drums.notes[Int(pad)], velocity: UInt8(velocity))
}

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_hit")
public func hit(_: OpaquePointer?, _: OpaquePointer?, note: Int32, velocity: Int32) {
    drumHits.add(note: UInt8(note & 0x7F), velocity: UInt8(velocity & 0x7F))
}

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_read")
public func read(environment: UnsafeMutablePointer<JNIEnv?>, _: OpaquePointer?, target: jdoubleArray) {
    guard let engine else { return }
    let mixer = engine.mixer
    let looper = mixer.looper
    mixer.drums.collect()
    let hits = Drums.notes.indices.map { mixer.drums.hits(pad: $0) }
    var values: [Double] = [
        Double(engine.load), Double(engine.gaps), Double(engine.lost), Double(mixer.limiterGain), Double(mixer.limitedFrames),
        Double(looper.state.rawValue), Double(looper.length), Double(looper.position), Double(looper.layers), Double(looper.active),
        Double(looper.startMove), Double(looper.endMove), Double(looper.taken), Double(looper.capacity), looper.canOverdub ? 1 : 0, Double(looper.lastSize),
    ]
    values += mixer.strips.map { Double($0.level) }
    values += mixer.strips.map { Double($0.clips) }
    values += mixer.strips.map { Double($0.corrector.note) }
    values += mixer.strips.map { Double($0.corrector.target) }
    values += hits.map { Double($0.count) }
    values += hits.map { Double($0.velocity) }
    values.append(Double(engine.recordingLost))
    write_doubles(environment, target, values, Int32(values.count))
}

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_record")
public func record(_: OpaquePointer?, _: OpaquePointer?, on: Bool) { engine?.recordingWanted = on }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_readRecording")
public func readRecording(environment: UnsafeMutablePointer<JNIEnv?>, _: OpaquePointer?, target: jshortArray, capacity: Int32) -> Int32 {
    guard let engine else { return -1 }
    let capacity = Int(capacity)
    let total = Engine.recordingTracks * capacity
    return withUnsafeTemporaryAllocation(of: Float.self, capacity: total) { samples in
        let count = engine.readRecording(samples.baseAddress!, capacity: capacity)
        guard count > 0 else { return Int32(count) }
        for track in 0..<Engine.recordingTracks {
            let values = (0..<count).map { index in
                let sample = samples[track * capacity + index]
                return sample.isFinite ? Int16(max(-1, min(1, sample)) * 32767) : 0
            }
            write_shorts(environment, target, Int32(track * capacity), values, Int32(count))
        }
        return Int32(count)
    }
}
