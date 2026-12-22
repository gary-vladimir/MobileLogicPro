/// The functions of `Native.kt`. Kotlin calls them on the main thread only. The first two parameters are the Java environment and the Kotlin object.
private nonisolated(unsafe) var engine: Engine?

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_start")
public func start(_: OpaquePointer?, _: OpaquePointer?, inputDevice: Int32, outputDevice: Int32) -> Int32 {
    engine = nil
    let new = Engine()
    let result = new.start(inputDevice: inputDevice, outputDevice: outputDevice)
    if result == 0 { engine = new }
    return result
}

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_stop")
public func stop(_: OpaquePointer?, _: OpaquePointer?) { engine = nil }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_setVolume")
public func setVolume(_: OpaquePointer?, _: OpaquePointer?, volume: Float) { engine?.volume = volume }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_lost")
public func lost(_: OpaquePointer?, _: OpaquePointer?) -> UInt8 { engine?.lost == true ? 1 : 0 }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_level")
public func level(_: OpaquePointer?, _: OpaquePointer?) -> Float { engine?.mixer.first.level ?? 0 }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_load")
public func load(_: OpaquePointer?, _: OpaquePointer?) -> Float { engine?.load ?? 0 }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_gaps")
public func gaps(_: OpaquePointer?, _: OpaquePointer?) -> Int32 { engine?.gaps ?? 0 }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_burst")
public func burst(_: OpaquePointer?, _: OpaquePointer?) -> Int32 { engine?.burst ?? 0 }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_exclusive")
public func exclusive(_: OpaquePointer?, _: OpaquePointer?) -> UInt8 { engine?.exclusive == true ? 1 : 0 }

@_cdecl("Java_com_garynunez_mobilelogicpro_Native_latency")
public func latency(_: OpaquePointer?, _: OpaquePointer?) -> Float { engine?.latency ?? 0 }
