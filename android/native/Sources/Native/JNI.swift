import CAndroid
import DSP

/// The functions of `Native.kt`. Kotlin calls them on the main thread, except `run`. The first two parameters are the Java environment and the Kotlin object.
private nonisolated(unsafe) var engine: Engine?

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_prepare")
public func prepare(_: OpaquePointer?, _: OpaquePointer?) { engine = Engine() }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_run")
public func run(_: OpaquePointer?, _: OpaquePointer?, file: Int32, clock: Int32) -> Int32 { engine?.run(file: file, clock: clock) ?? 0 }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_stop")
public func stop(_: OpaquePointer?, _: OpaquePointer?) { engine?.running = false }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_setVolume")
public func setVolume(_: OpaquePointer?, _: OpaquePointer?, volume: Float) { engine?.volume = volume }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_instruments")
public func instruments(environment: UnsafeMutablePointer<JNIEnv?>, _: OpaquePointer?) -> jstring? {
    let lines = Instrument.allCases.map { instrument in
        let has = [instrument.hasBody, instrument.hasEnhance, instrument.hasDrive, instrument.hasEffects, instrument.hasTremolo].map { $0 ? "1" : "0" }.joined()
        let presets = instrument.presets.map { "\($0.name)=\($0.drive.map { "\($0)" } ?? "")" }
        return ([instrument.name, has] + presets).joined(separator: ";")
    }
    return java_string(environment, lines.joined(separator: "\n"))
}

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_setStrip")
public func setStrip(_: OpaquePointer?, _: OpaquePointer?, strip: Int32, instrument: Int32, preset: Int32, gain: Float, muted: Bool, enabled: Bool, reverb: Float, body: Float, enhance: Bool, drive: Float, chorus: Float, tremolo: Float) {
    guard let strip = engine?.mixer.strips[Int(strip)] else { return }
    strip.instrument = Instrument(rawValue: Int(instrument)) ?? .voice
    strip.presetIndex = Int(preset)
    strip.gain = gain
    strip.muted = muted
    strip.enabled = enabled
    strip.reverbSend = reverb
    strip.body = body
    strip.enhance = enhance
    strip.drive = drive
    strip.chorus = chorus
    strip.tremolo = tremolo
}

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_level")
public func level(_: OpaquePointer?, _: OpaquePointer?, strip: Int32) -> Float { engine?.mixer.strips[Int(strip)].level ?? 0 }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_load")
public func load(_: OpaquePointer?, _: OpaquePointer?) -> Float { engine?.load ?? 0 }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_gaps")
public func gaps(_: OpaquePointer?, _: OpaquePointer?) -> Int32 { engine?.gaps ?? 0 }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_lost")
public func lost(_: OpaquePointer?, _: OpaquePointer?) -> Int32 { engine?.lost ?? 0 }
