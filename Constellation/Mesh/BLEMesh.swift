import CoreBluetooth
import Foundation

/// BLE transport (SPEC §6.4). Every phone is both peripheral (advertises, receives writes into `inbox`,
/// serves its ephemeral id on `hello`) and central (connects to neighbours and writes packets to them).
/// Sending happens only in the central role; each phone connects to the other, so both directions work.
/// Frames: [msgId 2][index 1][count 1][chunk] so packets larger than the MTU (NI tokens) still fit.
@MainActor
final class BLEMesh: NSObject {
    static let serviceUUID = CBUUID(string: "0B1EFA72-F3CB-465D-94C1-7EEBFFD26D0A")
    static let inboxUUID = CBUUID(string: "60AD73C6-D2F2-45B6-BFD9-D413DFE6C07E")
    static let helloUUID = CBUUID(string: "7380CCF1-0B19-4197-BD0D-E86C67FD235B")

    // Calibration knobs.
    static let minConnectRSSI = -92
    static let reconnectInterval: TimeInterval = 15
    static let maxPeers = 6

    /// Raw packet bytes from a neighbour.
    var onPacket: ((Data) -> Void)?
    /// A neighbour is connected and ready to receive (send it the outbox).
    var onLinkUp: ((UUID) -> Void)?
    /// Smoothed RSSI for a neighbour, keyed by its ephemeral sender id.
    var onRSSI: ((Data, Double) -> Void)?
    var onPeersChanged: ((Int) -> Void)?

    /// Our current ephemeral id, served on `hello`.
    var helloValue = Data(count: 8)

    private var central: CBCentralManager!
    private var peripheralManager: CBPeripheralManager!
    private var inbox: CBMutableCharacteristic!

    private struct Peer {
        var peripheral: CBPeripheral
        var inbox: CBCharacteristic?
        var hello: Data?
        var rssi: Double?
        var ready: Bool { inbox != nil && hello != nil }
    }
    private var peers: [UUID: Peer] = [:]
    private var lastAttempt: [UUID: Date] = [:]
    private var reassembly: [String: (parts: [Int: Data], count: Int, at: Date)] = [:]
    private var nextMsgId: UInt16 = .random(in: 0 ... .max)
    private var rssiTimer: Timer?
    private(set) var isRunning = false

    var connectedCount: Int { peers.values.filter(\.ready).count }

    func start() {
        guard !isRunning else { return }
        isRunning = true
        central = CBCentralManager(delegate: self, queue: nil)
        peripheralManager = CBPeripheralManager(delegate: self, queue: nil)
        rssiTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.pollRSSI() }
        }
    }

    /// Sends to every ready neighbour.
    func broadcast(_ data: Data) {
        for id in peers.keys { send(data, to: id) }
    }

    func send(_ data: Data, to id: UUID) {
        guard let peer = peers[id], let ch = peer.inbox, peer.peripheral.state == .connected else { return }
        let chunk = max(20, peer.peripheral.maximumWriteValueLength(for: .withoutResponse) - 4)
        let count = max(1, Int(ceil(Double(data.count) / Double(chunk))))
        guard count < 256 else { return }
        nextMsgId &+= 1
        for i in 0 ..< count {
            var frame = Data()
            frame.append(UInt8(nextMsgId >> 8)); frame.append(UInt8(nextMsgId & 0xFF))
            frame.append(UInt8(i)); frame.append(UInt8(count))
            frame.append(data.subdata(in: i * chunk ..< min(data.count, (i + 1) * chunk)))
            peer.peripheral.writeValue(frame, for: ch, type: .withResponse)
        }
    }

    // MARK: - Private

    private func startScanning() {
        guard central.state == .poweredOn else { return }
        central.scanForPeripherals(withServices: [Self.serviceUUID],
                                   options: [CBCentralManagerScanOptionAllowDuplicatesKey: true])
    }

    private func pollRSSI() {
        for p in peers.values where p.peripheral.state == .connected { p.peripheral.readRSSI() }
        let cutoff = Date.now.addingTimeInterval(-15)
        reassembly = reassembly.filter { $0.value.at > cutoff }
    }

    private func receive(frame: Data, from central: UUID) {
        guard frame.count >= 4 else { return }
        let b = [UInt8](frame.prefix(4))
        let msgId = UInt16(b[0]) << 8 | UInt16(b[1])
        let index = Int(b[2]), count = Int(b[3])
        let body = frame.dropFirst(4)
        if count <= 1 { onPacket?(Data(body)); return }
        let key = "\(central.uuidString)-\(msgId)"
        var entry = reassembly[key] ?? ([:], count, .now)
        entry.parts[index] = Data(body)
        if entry.parts.count == count {
            reassembly[key] = nil
            onPacket?((0 ..< count).reduce(into: Data()) { $0.append(entry.parts[$1] ?? Data()) })
        } else {
            reassembly[key] = entry
        }
    }

    private func peersChanged() { onPeersChanged?(connectedCount) }
}

// MARK: - Central role

extension BLEMesh: @MainActor CBCentralManagerDelegate {
    func centralManagerDidUpdateState(_ central: CBCentralManager) {
        if central.state == .poweredOn { startScanning() } else { peers.removeAll(); peersChanged() }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        let id = peripheral.identifier
        guard peers[id] == nil, RSSI.intValue > Self.minConnectRSSI, RSSI.intValue != 127,
              peers.count < Self.maxPeers,
              Date.now.timeIntervalSince(lastAttempt[id] ?? .distantPast) > Self.reconnectInterval
        else { return }
        lastAttempt[id] = .now
        peers[id] = Peer(peripheral: peripheral)
        central.connect(peripheral)
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        peripheral.delegate = self
        peripheral.discoverServices([Self.serviceUUID])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        peers[peripheral.identifier] = nil
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        peers[peripheral.identifier] = nil
        peersChanged()
    }
}

extension BLEMesh: @MainActor CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard let s = peripheral.services?.first(where: { $0.uuid == Self.serviceUUID }) else {
            central.cancelPeripheralConnection(peripheral); return
        }
        peripheral.discoverCharacteristics([Self.inboxUUID, Self.helloUUID], for: s)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        let id = peripheral.identifier
        for c in service.characteristics ?? [] {
            if c.uuid == Self.inboxUUID { peers[id]?.inbox = c }
            if c.uuid == Self.helloUUID { peripheral.readValue(for: c) }
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        let id = peripheral.identifier
        guard characteristic.uuid == Self.helloUUID, let v = characteristic.value, v.count == 8 else { return }
        let wasReady = peers[id]?.ready ?? false
        peers[id]?.hello = v
        if !wasReady, peers[id]?.ready == true {
            peersChanged()
            onLinkUp?(id)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didReadRSSI RSSI: NSNumber, error: Error?) {
        let id = peripheral.identifier
        guard error == nil, RSSI.intValue != 127, let hello = peers[id]?.hello else { return }
        let r = RSSI.doubleValue
        let smoothed = peers[id]?.rssi.map { $0 * 0.7 + r * 0.3 } ?? r   // moving average knob
        peers[id]?.rssi = smoothed
        onRSSI?(hello, smoothed)
        // The neighbour rotates its id hourly: re-read occasionally.
        if Int.random(in: 0 ..< 60) == 0, let c = peripheral.services?.first?.characteristics?
            .first(where: { $0.uuid == Self.helloUUID }) { peripheral.readValue(for: c) }
    }
}

// MARK: - Peripheral role

extension BLEMesh: @MainActor CBPeripheralManagerDelegate {
    func peripheralManagerDidUpdateState(_ peripheral: CBPeripheralManager) {
        guard peripheral.state == .poweredOn else { return }
        inbox = CBMutableCharacteristic(type: Self.inboxUUID, properties: [.write, .writeWithoutResponse],
                                        value: nil, permissions: [.writeable])
        let hello = CBMutableCharacteristic(type: Self.helloUUID, properties: [.read], value: nil, permissions: [.readable])
        let service = CBMutableService(type: Self.serviceUUID, primary: true)
        service.characteristics = [inbox, hello]
        peripheral.removeAllServices()
        peripheral.add(service)
    }

    func peripheralManager(_ peripheral: CBPeripheralManager, didAdd service: CBService, error: Error?) {
        guard error == nil else { return }
        peripheral.startAdvertising([CBAdvertisementDataServiceUUIDsKey: [Self.serviceUUID]])
    }

    func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveWrite requests: [CBATTRequest]) {
        for r in requests { if let v = r.value { receive(frame: v, from: r.central.identifier) } }
        if let first = requests.first { peripheral.respond(to: first, withResult: .success) }
    }

    func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveRead request: CBATTRequest) {
        guard request.offset <= helloValue.count else { peripheral.respond(to: request, withResult: .invalidOffset); return }
        request.value = helloValue.subdata(in: request.offset ..< helloValue.count)
        peripheral.respond(to: request, withResult: .success)
    }
}
