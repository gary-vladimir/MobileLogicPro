import CoreBluetooth
import DSP
import Observation

/// Connects to the loop pedal and reports each press of a pedal button.
/// The pedal is a Bluetooth Low Energy peripheral. Its characteristic holds one byte: bit 0 is 1 while button 1 is down, bit 1 is for button 2, bit 2 for button 3 and bit 3 for button 4. The pedal notifies each change of the byte.
@Observable
final class Pedal: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate {
    private(set) var connected = false
    /// Called on the main thread when a button goes down.
    @ObservationIgnored var onPress: ((Looper.Button) -> Void)?

    private static let service = CBUUID(string: "F0A68958-AE3F-473D-B2F9-6DF09E5867B3")
    private static let buttons = CBUUID(string: "F208F8FD-B08B-4C5B-BFEA-BB5F9EA2490E")
    @ObservationIgnored private var central: CBCentralManager!
    @ObservationIgnored private var peripheral: CBPeripheral?
    /// The last byte from the pedal. A bit that changes from 0 to 1 is a press.
    @ObservationIgnored private var mask: UInt8 = 0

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
        central.connect(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        central.connect(peripheral)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        for service in peripheral.services ?? [] {
            peripheral.discoverCharacteristics([Self.buttons], for: service)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        for characteristic in service.characteristics ?? [] {
            peripheral.setNotifyValue(true, for: characteristic)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        connected = characteristic.isNotifying
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard let value = characteristic.value?.first else { return }
        let pressed = value & ~mask
        mask = value
        for button in Looper.Button.allCases where pressed & (1 << button.rawValue) != 0 {
            onPress?(button)
        }
    }
}
