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

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_level")
public func level(_: OpaquePointer?, _: OpaquePointer?, strip: Int32) -> Float { engine?.mixer.strips[Int(strip)].level ?? 0 }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_load")
public func load(_: OpaquePointer?, _: OpaquePointer?) -> Float { engine?.load ?? 0 }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_gaps")
public func gaps(_: OpaquePointer?, _: OpaquePointer?) -> Int32 { engine?.gaps ?? 0 }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_lost")
public func lost(_: OpaquePointer?, _: OpaquePointer?) -> Int32 { engine?.lost ?? 0 }
