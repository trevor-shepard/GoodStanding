import Foundation
import CoreBluetooth

final class BLEManager: NSObject, ObservableObject {
    static let serviceUUID = CBUUID(string: "9E39B7F7-5E62-49E7-9B08-9C8D5E6A7CFA")
    static let characteristicUUID = CBUUID(string: "6D7C1E23-9B57-4E4D-AF2B-2C22B1D0D3A5")

    @Published var status: String = "Idle"
    @Published var discoveredNames: [String] = []

    private let store: HandshakeStore
    private lazy var centralQueue = DispatchQueue(label: "central.queue")
    private lazy var peripheralQueue = DispatchQueue(label: "peripheral.queue")

    private var central: CBCentralManager!
    private var discovered: [UUID: CBPeripheral] = [:]
    private var connecting: Set<UUID> = []

    private var peripheral: CBPeripheralManager!
    private var handshakeCharacteristic: CBMutableCharacteristic?

    init(store: HandshakeStore) {
        self.store = store
        super.init()
        central = CBCentralManager(delegate: self, queue: centralQueue)
        peripheral = CBPeripheralManager(delegate: self, queue: peripheralQueue)
    }

    func start() {
        setStatus("Starting…")
        centralQueue.async { [weak self] in
            guard let self else { return }
            if self.central.state == .poweredOn { self.startScanning() }
        }
        peripheralQueue.async { [weak self] in
            guard let self else { return }
            if self.peripheral.state == .poweredOn { self.startAdvertising() }
        }
    }

    func stop() {
        central.stopScan()
        peripheral.stopAdvertising()
        setStatus("Stopped")
    }

    private func setStatus(_ s: String) {
        DispatchQueue.main.async { self.status = s }
    }

    // MARK: Central
    private func startScanning() {
        central.stopScan()
        central.scanForPeripherals(withServices: [Self.serviceUUID],
                                   options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
        setStatus("Scanning…")
    }

    private func connect(_ p: CBPeripheral) {
        guard !connecting.contains(p.identifier) else { return }
        connecting.insert(p.identifier)
        p.delegate = self
        central.connect(p, options: nil)
    }

    private func writeHandshake(to p: CBPeripheral, characteristic ch: CBCharacteristic) {
        let payload = HandshakePayload(userId: store.localUserId, timestamp: Date())
        guard let data = try? JSONEncoder().encode(payload) else { return }
        p.writeValue(data, for: ch, type: .withResponse)
    }

    // MARK: Peripheral
    private func startAdvertising() {
        let props: CBCharacteristicProperties = [.write, .writeWithoutResponse]
        let perms: CBAttributePermissions = [.writeable]
        let char = CBMutableCharacteristic(type: Self.characteristicUUID,
                                           properties: props,
                                           value: nil,
                                           permissions: perms)
        let service = CBMutableService(type: Self.serviceUUID, primary: true)
        service.characteristics = [char]
        handshakeCharacteristic = char

        peripheral.removeAllServices()
        peripheral.add(service)
        setStatus("Preparing peripheral…")
    }
}

// MARK: - Central delegates
extension BLEManager: CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        switch central.state {
        case .poweredOn: startScanning()
        case .poweredOff: setStatus("Bluetooth OFF")
        case .unauthorized: setStatus("Bluetooth unauthorized")
        case .unsupported: setStatus("Bluetooth unsupported")
        case .resetting: setStatus("Bluetooth resetting…")
        case .unknown: fallthrough @unknown default: setStatus("Bluetooth unknown")
        }
    }

    func centralManager(_ central: CBCentralManager,
                        didDiscover p: CBPeripheral,
                        advertisementData: [String : Any],
                        rssi RSSI: NSNumber) {
        discovered[p.identifier] = p
        let name = p.name ?? (advertisementData[CBAdvertisementDataLocalNameKey] as? String) ?? p.identifier.uuidString
        DispatchQueue.main.async {
            if !self.discoveredNames.contains(name) { self.discoveredNames.append(name) }
        }
        connect(p)
    }

    func centralManager(_ central: CBCentralManager, didConnect p: CBPeripheral) {
        p.discoverServices([Self.serviceUUID])
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral p: CBPeripheral, error: Error?) {
        connecting.remove(p.identifier)
    }
}

extension BLEManager: CBPeripheralDelegate {
    func peripheral(_ p: CBPeripheral, didDiscoverServices error: Error?) {
        guard error == nil else { return }
        p.services?.forEach { s in
            if s.uuid == Self.serviceUUID {
                p.discoverCharacteristics([Self.characteristicUUID], for: s)
            }
        }
    }

    func peripheral(_ p: CBPeripheral,
                    didDiscoverCharacteristicsFor s: CBService,
                    error: Error?) {
        guard error == nil else { return }
        s.characteristics?.forEach { ch in
            if ch.uuid == Self.characteristicUUID {
                writeHandshake(to: p, characteristic: ch)
            }
        }
    }

    func peripheral(_ p: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        setStatus(error == nil ? "Handshake sent ✅" : "Handshake failed")
    }
}

// MARK: - Peripheral delegates
extension BLEManager: CBPeripheralManagerDelegate {
    func peripheralManagerDidUpdateState(_ pm: CBPeripheralManager) {
        switch pm.state {
        case .poweredOn:
            if handshakeCharacteristic == nil { startAdvertising() }
        case .poweredOff: setStatus("Peripheral OFF")
        case .unauthorized: setStatus("Peripheral unauthorized")
        case .unsupported: setStatus("Peripheral unsupported")
        case .resetting: setStatus("Peripheral resetting…")
        case .unknown: fallthrough @unknown default: setStatus("Peripheral unknown")
        }
    }

    func peripheralManager(_ pm: CBPeripheralManager, didAdd service: CBService, error: Error?) {
        guard error == nil else { setStatus("Service add failed"); return }
        pm.startAdvertising([
            CBAdvertisementDataServiceUUIDsKey: [Self.serviceUUID],
            CBAdvertisementDataLocalNameKey: "ProximityLink"
        ])
        setStatus("Advertising + Scanning")
    }

    func peripheralManager(_ pm: CBPeripheralManager, didReceiveWrite requests: [CBATTRequest]) {
        for req in requests where req.characteristic.uuid == Self.characteristicUUID {
            if let value = req.value,
               let payload = try? JSONDecoder().decode(HandshakePayload.self, from: value) {
                let h = Handshake(userId: payload.userId, timestamp: payload.timestamp)
                DispatchQueue.main.async { self.store.add(h) }
            }
            pm.respond(to: req, withResult: .success)
        }
    }
}
