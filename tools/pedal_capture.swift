import CoreBluetooth
import Foundation

// Connects to the pedal, lists the services and characteristics that it offers, and prints every value that it sends. The only thing it writes to the pedal is the request to send notifications.
// The pedal has no characteristic that notifies. So the script also reads each readable characteristic two times per second and prints the changes. It also offers the service of the guitar (AB11) on this computer and prints what the connected device writes to it.
// Without an argument it connects to the connectable device with the strongest signal that is not an Apple device. An argument selects one device by its name or by the start of its identifier.
// The argument "pairing" tests the pairing mode of the pedal: the script notes the devices that are present, then connects to the first device that becomes connectable after the pedal enters pairing mode.
final class Capture: NSObject, CBCentralManagerDelegate, CBPeripheralDelegate, CBPeripheralManagerDelegate {
    var central: CBCentralManager!
    var server: CBPeripheralManager!
    /// The characteristics that the script reads two times per second, with the last value of each one.
    var polled: [CBUUID: Data] = [:]
    var found: [UUID: (peripheral: CBPeripheral, name: String, rssi: Int)] = [:]
    var pedal: CBPeripheral?
    var connected = Date()
    let wanted = CommandLine.arguments.dropFirst().first
    var pairing: Bool { wanted == "pairing" }
    /// Pairing test: the devices seen before the pedal enters pairing mode, and if each one was connectable.
    var before: [UUID: Bool] = [:]
    var watching = false
    var adverts: [UUID: String] = [:]

    override init() {
        super.init()
        central = CBCentralManager(delegate: self, queue: nil)
        server = CBPeripheralManager(delegate: self, queue: nil)
    }

    func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager) {
        guard peripheral.state == .poweredOn else { return }
        let service = CBMutableService(type: CBUUID(string: "AB11"), primary: true)
        service.characteristics = [
            CBMutableCharacteristic(type: CBUUID(string: "AB12"), properties: [.read, .write, .writeWithoutResponse], value: nil, permissions: [.readable, .writeable]),
            CBMutableCharacteristic(type: CBUUID(string: "AB13"), properties: [.notify], value: nil, permissions: [.readable]),
        ]
        peripheral.add(service)
    }

    func peripheralManager(_ peripheral: CBPeripheralManager, central: CBCentral, didSubscribeTo characteristic: CBCharacteristic) {
        print("\(time()) A device subscribes to \(characteristic.uuid.uuidString) of this computer")
    }

    func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveRead request: CBATTRequest) {
        print("\(time()) A device reads \(request.characteristic.uuid.uuidString) of this computer")
        request.value = Data()
        peripheral.respond(to: request, withResult: .success)
    }

    func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveWrite requests: [CBATTRequest]) {
        for request in requests {
            print("\(time()) A device writes \(request.characteristic.uuid.uuidString) of this computer = \(hex(request.value ?? Data()))")
        }
        if let first = requests.first { peripheral.respond(to: first, withResult: .success) }
    }

    func hex(_ value: Data) -> String {
        value.count > 16 && value.allSatisfy { $0 == 0 } ? "\(value.count) bytes, all 00" : value.map { String(format: "%02x", $0) }.joined(separator: " ")
    }

    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        guard central.state == .poweredOn else {
            print("Bluetooth state: \(central.state.rawValue) (3 = no permission, 4 = off, 5 = on)")
            if central.state != .unknown && central.state != .resetting { exit(1) }
            return
        }
        central.scanForPeripherals(withServices: nil, options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
        print("Scanning for 8 seconds.")
        guard pairing else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 8) { self.pick() }
            return
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 8) {
            self.watching = true
            print("Hold buttons 2 and 3 of the pedal until its lights flash. Keep the pedal next to this computer. Watching for 40 seconds.")
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 48) {
            guard self.pedal == nil else { return }
            print("No device became connectable.")
            exit(1)
        }
    }

    /// Pairing test: prints each change in what a device advertises, and connects to the first device that is connectable now and was not connectable before.
    func watch(_ peripheral: CBPeripheral, _ advertisementData: [String: Any], connectable: Bool, rssi: Int) {
        guard watching else {
            before[peripheral.identifier] = before[peripheral.identifier] == true || connectable
            return
        }
        let content = advertisementData.filter { $0.key != "kCBAdvDataTimestamp" && !$0.key.hasPrefix("kCBAdvDataRx") }.sorted { $0.key < $1.key }
            .map { "\($0.key)=\(($0.value as? Data).map { $0.map { String(format: "%02x", $0) }.joined() } ?? "\($0.value)")" }
            .joined(separator: ", ")
        if adverts[peripheral.identifier] != content {
            adverts[peripheral.identifier] = content
            print("\(rssi) dBm | \(peripheral.identifier.uuidString.prefix(8)) \(before[peripheral.identifier] == nil ? "new" : "known") | \(content)")
        }
        guard connectable, before[peripheral.identifier] != true, pedal == nil else { return }
        central.stopScan()
        connect(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral, advertisementData: [String: Any], rssi: NSNumber) {
        let maker = advertisementData[CBAdvertisementDataManufacturerDataKey] as? Data ?? Data()
        let connectable = (advertisementData[CBAdvertisementDataIsConnectable] as? NSNumber)?.boolValue ?? false
        // 4c 00 is the company number of Apple. An RSSI of 127 means that the value is not available.
        guard !maker.starts(with: [0x4c, 0x00]), rssi.intValue < 0 else { return }
        guard !pairing else {
            watch(peripheral, advertisementData, connectable: connectable, rssi: rssi.intValue)
            return
        }
        // A device that the argument selects by its identifier is a candidate even when it does not advertise as connectable.
        guard connectable || peripheral.identifier.uuidString.hasPrefix(wanted ?? "-") else { return }
        let name = advertisementData[CBAdvertisementDataLocalNameKey] as? String ?? peripheral.name ?? found[peripheral.identifier]?.name ?? "(no name)"
        found[peripheral.identifier] = (peripheral, name, max(rssi.intValue, found[peripheral.identifier]?.rssi ?? -200))
    }

    func pick() {
        central.stopScan()
        let candidates = found.values.sorted { $0.rssi > $1.rssi }
        for candidate in candidates {
            print("\(candidate.rssi) dBm | \(candidate.name) | \(candidate.peripheral.identifier)")
        }
        let matches = candidates.filter { wanted == nil || $0.name == wanted || $0.peripheral.identifier.uuidString.hasPrefix(wanted ?? "") }
        guard let choice = matches.first?.peripheral else {
            print("No device to connect to.")
            exit(1)
        }
        connect(choice)
    }

    func connect(_ choice: CBPeripheral) {
        pedal = choice
        print("Connecting to \(choice.identifier).")
        central.connect(choice)
        DispatchQueue.main.asyncAfter(deadline: .now() + 30) {
            guard choice.state != .connected else { return }
            print("No connection after 30 seconds.")
            exit(1)
        }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        connected = Date()
        print("Connected. Name: \(peripheral.name ?? "(no name)")")
        peripheral.delegate = self
        peripheral.discoverServices(nil)
        DispatchQueue.main.asyncAfter(deadline: .now() + 5) {
            print("\nPress button 1, 2, 3 and 4 of the pedal, one press each, and wait 3 seconds between presses. Then hold button 1 for 2 seconds. The capture stops after 60 seconds.\n")
        }
        DispatchQueue.main.asyncAfter(deadline: .now() + 65) {
            print("End of the capture.")
            exit(0)
        }
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        print("Connection failed: \(error?.localizedDescription ?? "no reason given")")
        exit(1)
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        print("\(time()) The device disconnected: \(error?.localizedDescription ?? "no reason given")")
        exit(1)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        for service in peripheral.services ?? [] {
            peripheral.discoverCharacteristics(nil, for: service)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        print("Service \(service.uuid.uuidString) (\(service.uuid))")
        for characteristic in service.characteristics ?? [] {
            let properties = characteristic.properties
            let names = [(CBCharacteristicProperties.read, "read"), (.write, "write"), (.writeWithoutResponse, "write without response"), (.notify, "notify"), (.indicate, "indicate")]
                .filter { properties.contains($0.0) }.map(\.1).joined(separator: ", ")
            print("  Characteristic \(characteristic.uuid.uuidString): \(names)")
            if properties.contains(.read) { peripheral.readValue(for: characteristic) }
            // 180A is the standard service with the description of the device. Its values do not change.
            if properties.contains(.read), service.uuid != CBUUID(string: "180A") {
                polled[characteristic.uuid] = Data([0xff])
                Timer.scheduledTimer(withTimeInterval: 0.5, repeats: true) { _ in peripheral.readValue(for: characteristic) }
            }
            if properties.contains(.notify) || properties.contains(.indicate) { peripheral.setNotifyValue(true, for: characteristic) }
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateNotificationStateFor characteristic: CBCharacteristic, error: Error?) {
        if let error { print("  No notifications from \(characteristic.uuid.uuidString): \(error.localizedDescription)") }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        if let error {
            print("\(time()) \(characteristic.uuid.uuidString) error: \(error.localizedDescription)")
            return
        }
        let value = characteristic.value ?? Data()
        if let last = polled[characteristic.uuid] {
            guard last != value else { return }
            polled[characteristic.uuid] = value
        }
        let text = value.allSatisfy { $0 >= 32 && $0 < 127 } && !value.isEmpty ? " \"\(String(decoding: value, as: UTF8.self))\"" : ""
        print("\(time()) \(characteristic.uuid.uuidString) = \(hex(value))\(text)")
    }

    func time() -> String {
        String(format: "%6.2f s", Date().timeIntervalSince(connected))
    }
}

print(CommandLine.arguments.dropFirst().first == "pairing"
    ? "Turn the guitar off. Turn the pedal on and put it next to this computer. Do not press its buttons yet. Then press Enter."
    : "Turn on the device to connect to. Then press Enter.")
_ = readLine()
let capture = Capture()
RunLoop.main.run()
