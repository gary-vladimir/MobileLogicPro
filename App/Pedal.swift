import CoreBluetooth
import DSP
import Observation

/// Connects to the loop pedal and reports each press and each hold of a pedal button.
/// The pedal is a Bluetooth Low Energy peripheral. Its characteristic holds one byte: bit 0 is 1 while button 1 is down, bit 1 is for button 2, bit 2 for button 3 and bit 3 for button 4. The pedal notifies each change of the byte.
/// A second characteristic takes 12 bytes: the red, green and blue level of each of the four lights of the pedal. The app writes it to show the state of the loop.
@Observable
final class Pedal: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    private(set) var connected = false
    /// Called on the main thread for a press. A button without a hold action is a press when it goes down. A button with a hold action is a press when it comes up within `pressTime`, so a hold is not also a press.
    @ObservationIgnored var onPress: ((Looper.Button) -> Void)?
    /// Called on the main thread when a button with a hold action stays down for `holdTime`. A release between `pressTime` and `holdTime` does nothing, so a hold that is too short does not erase the loop.
    @ObservationIgnored var onHold: ((Looper.Button) -> Void)?
    @ObservationIgnored var hasHold: (Looper.Button) -> Bool = { _ in false }
    static let pressTime: TimeInterval = 0.5
    static let holdTime: TimeInterval = 2

    private static let service = CBUUID(string: "F0A68958-AE3F-473D-B2F9-6DF09E5867B3")
    private static let buttons = CBUUID(string: "F208F8FD-B08B-4C5B-BFEA-BB5F9EA2490E")
    private static let lights = CBUUID(string: "A5455726-2343-4D75-8F31-043EE400870C")
    @ObservationIgnored private var central: CBCentralManager!
    @ObservationIgnored private var peripheral: CBPeripheral?
    /// The last byte from the pedal. A bit that changes from 0 to 1 is a press.
    @ObservationIgnored private var mask: UInt8 = 0
    /// The characteristic of the lights. A pedal without lights does not have it.
    @ObservationIgnored private var lights: CBCharacteristic?
    /// The colours that the pedal shows now.
    @ObservationIgnored private var shown: [UInt8] = []
    /// The moment each button with a hold action went down. A button leaves it when it comes up and when its hold starts.
    @ObservationIgnored private var down: [Looper.Button: Date] = [:]
    /// Until `until` the lights show the result of a hold.
    @ObservationIgnored private var flash: (on: Bool, until: Date)?

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: .main)
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        connected = false
        guard central.state == .poweredOn else { return }
        if let peripheral {
            central.connect(peripheral)
        } else {
            central.scanForPeripherals(withServices: [Self.service])
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi RSSI: NSNumber) {
        central.stopScan()
        self.peripheral = peripheral
        peripheral.delegate = self
        central.connect(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        peripheral.discoverServices([Self.service])
    }

    // A connection request has no time limit. So after the pedal goes off, the app connects again when the pedal comes back.
    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        connected = false
        mask = 0
        down = [:]
        lights = nil
        shown = []
        central.connect(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        central.connect(peripheral)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        for service in peripheral.services ?? [] {
            peripheral.discoverCharacteristics([Self.buttons, Self.lights], for: service)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        for characteristic in service.characteristics ?? [] {
            if characteristic.uuid == Self.buttons {
                peripheral.setNotifyValue(true, for: characteristic)
            } else if characteristic.uuid == Self.lights {
                lights = characteristic
            }
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        connected = characteristic.isNotifying
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard characteristic.uuid == Self.buttons, let value = characteristic.value?.first else { return }
        receive(value)
    }

    private func receive(_ value: UInt8) {
        let changed = value ^ mask
        mask = value
        let now = Date.now
        for button in Looper.Button.allCases where changed & (1 << button.rawValue) != 0 {
            if value & (1 << button.rawValue) != 0 {
                guard hasHold(button) else {
                    onPress?(button)
                    continue
                }
                down[button] = now
                DispatchQueue.main.asyncAfter(deadline: .now() + Self.holdTime) { [weak self] in
                    guard let self, self.down[button] == now else { return }
                    self.down[button] = nil
                    self.onHold?(button)
                }
            } else if let since = down.removeValue(forKey: button) {
                // The timer of a hold can fire up to a tenth of its time late, so a release after `holdTime` is a hold too.
                let held = now.timeIntervalSince(since)
                if held < Self.pressTime { onPress?(button) }
                if held >= Self.holdTime { onHold?(button) }
            }
        }
    }

    /// For 1 second all four lights show the new state of the control that a hold switched: magenta for on, dark for off.
    func flash(_ on: Bool) {
        flash = (on, .now + 1)
    }

    /// Shows the state of the loop on the four lights of the pedal. `nil` means that the audio is off. `part` is the quarter of the loop that plays, 0 to 3. `on` is false in the dark half of a blink.
    func show(_ state: Looper.State?, part: Int = 0, on: Bool = true) {
        var colours = Self.colours(for: state, part: part, on: on)
        if let flash, flash.until > .now {
            colours = (0..<4).flatMap { _ in flash.on ? [64, 0, 64] : [0, 0, 0] }
        }
        guard colours != shown, let peripheral, let lights else { return }
        shown = colours
        peripheral.writeValue(Data(colours), for: lights, type: .withResponse)
    }

    /// Red, green and blue for each of the four lights. With the audio off only light 1 is on, white. An empty loop is white, a loop that waits for the first note blinks red, a recording is red and a stopped loop is blue. A loop that plays is green and an overdub is yellow: the light of the quarter of the loop that plays is bright and the other three are dim, so the lights show where the loop is.
    static func colours(for state: Looper.State?, part: Int, on: Bool) -> [UInt8] {
        func all(_ colour: [UInt8]) -> [UInt8] { colour + colour + colour + colour }
        switch state {
        case nil: return [16, 16, 16] + [UInt8](repeating: 0, count: 9)
        case .empty: return all([16, 16, 16])
        case .armed: return all(on ? [64, 0, 0] : [0, 0, 0])
        case .recording: return all([64, 0, 0])
        case .stopped: return all([0, 0, 64])
        case .playing: return (0..<4).flatMap { $0 == part ? [0, 64, 0] : [0, 6, 0] }
        case .overdubbing: return (0..<4).flatMap { $0 == part ? [56, 56, 0] : [6, 6, 0] }
        }
    }
}
