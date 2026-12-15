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

    /// Connects every MIDI source that is not connected yet and updates `devices`.
    private func connect() {
        var names: [String] = []
        var present: Set<MIDIEndpointRef> = []
        for index in 0..<MIDIGetNumberOfSources() {
            let source = MIDIGetSource(index)
            present.insert(source)
            if !connected.contains(source), MIDIPortConnectSource(port, source, nil) == noErr {
                connected.insert(source)
            }
            var name: Unmanaged<CFString>?
            if MIDIObjectGetStringProperty(source, kMIDIPropertyDisplayName, &name) == noErr, let name {
                names.append(name.takeRetainedValue() as String)
            }
        }
        connected.formIntersection(present)
        devices = names
    }
}
