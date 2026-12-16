import CoreMIDI
import DSP
import Observation

/// Reads the hits of a USB MIDI drum pad and sends them to the drums of the mixer. It listens to every MIDI device and connects a device that is plugged in later.
@Observable
final class DrumPad {
    /// Names of the MIDI devices that the app listens to. Empty when no device is connected.
    private(set) var devices: [String] = []
    /// The mixer of each audio start takes its hits from here.
    @ObservationIgnored let hits = DrumHits()
    @ObservationIgnored private var client = MIDIClientRef()
    @ObservationIgnored private var port = MIDIPortRef()
    @ObservationIgnored private var connected: Set<MIDIEndpointRef> = []

    init() {
        MIDIClientCreateWithBlock("MobileLogicPro" as CFString, &client) { [weak self] _ in
            DispatchQueue.main.async { self?.connect() }
        }
        let hits = self.hits
        // The block runs on a MIDI thread, so it only adds to the queue of the audio thread.
        MIDIInputPortCreateWithProtocol(client, "Drums" as CFString, ._1_0, &port) { list, _ in
            for packet in list.unsafeSequence() {
                let count = Int(packet.pointee.wordCount)
                withUnsafeBytes(of: packet.pointee.words) { raw in
                    for word in raw.bindMemory(to: UInt32.self).prefix(count) {
                        // A MIDI 1.0 message in a UMP word: type 2 in bits 28 to 31, then the group, the status, the note and the velocity.
                        guard word >> 28 == 2, (word >> 16) & 0xF0 == 0x90 else { continue }
                        hits.add(note: UInt8((word >> 8) & 0x7F), velocity: UInt8(word & 0x7F))
                    }
                }
            }
        }
        connect()
    }

    /// Connects every MIDI source of a USB or Bluetooth device that is not connected yet, and updates `devices`. iOS also lists sources that are not instruments: the network session ("Network Session 1") and the sources of other apps. The app skips them.
    private func connect() {
        var names: [String] = []
        var present: Set<MIDIEndpointRef> = []
        for index in 0..<MIDIGetNumberOfSources() {
            let source = MIDIGetSource(index)
            guard Self.isInstrument(source) else { continue }
            present.insert(source)
            if !connected.contains(source), MIDIPortConnectSource(port, source, nil) == noErr {
                connected.insert(source)
            }
            var name: Unmanaged<CFString>?
            if MIDIObjectGetStringProperty(source, kMIDIPropertyDisplayName, &name) == noErr, let name {
                names.append(name.takeRetainedValue() as String)
            }
        }
        for source in connected.subtracting(present) { MIDIPortDisconnectSource(port, source) }
        connected.formIntersection(present)
        devices = names
    }

    /// true for a source of a MIDI device with a USB or Bluetooth driver. A source of another app has no device.
    private static func isInstrument(_ source: MIDIEndpointRef) -> Bool {
        var entity = MIDIEntityRef()
        var device = MIDIDeviceRef()
        var driver: Unmanaged<CFString>?
        guard MIDIEndpointGetEntity(source, &entity) == noErr, MIDIEntityGetDevice(entity, &device) == noErr,
              MIDIObjectGetStringProperty(device, kMIDIPropertyDriverOwner, &driver) == noErr, let driver else { return false }
        let owner = driver.takeRetainedValue() as String
        return owner.contains("USB") || owner.contains("Bluetooth")
    }
}
