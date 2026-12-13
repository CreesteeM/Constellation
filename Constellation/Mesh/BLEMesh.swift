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
    static let linkTimeout: TimeInterval = 8      // connect + discovery + hello must finish within this
    static let rescanInterval = 15                // seconds; scan without duplicates, restart to re-see peers
    static let maxInFlight = 24                   // frames awaiting a write response before we shed non-essential ones

    /// Raw packet bytes from a neighbour.
    var onPacket: ((Data) -> Void)?
    /// A neighbour is connected and ready to receive (send it the outbox).
    var onLinkUp: ((UUID) -> Void)?
    /// Smoothed RSSI for a neighbour, keyed by its ephemeral sender id.
    var onRSSI: ((Data, Double) -> Void)?
    var onPeersChanged: ((Int) -> Void)?
    var onBluetoothState: ((CBManagerState) -> Void)?
    private(set) var bluetoothState: CBManagerState = .unknown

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
        var inFlight = 0
        var ready: Bool { inbox != nil && hello != nil }
    }
    private var peers: [UUID: Peer] = [:]
    private var lastAttempt: [UUID: Date] = [:]
    private var reassembly: [String: (parts: [Int: Data], count: Int, at: Date)] = [:]
    private var nextMsgId: UInt16 = .random(in: 0 ... .max)
    private var rssiTimer: Timer?
    private var ticks = 0
    private(set) var isRunning = false

    var connectedCount: Int { peers.values.filter(\.ready).count }

    func start() {
        guard !isRunning else { return }
        isRunning = true
        // State restoration (SPEC §6.4): iOS relaunches us in the background for BLE events
        // after it killed the app, and hands back the connections it kept alive.
        central = CBCentralManager(delegate: self, queue: nil,
                                   options: [CBCentralManagerOptionRestoreIdentifierKey: "constellation.central"])
        peripheralManager = CBPeripheralManager(delegate: self, queue: nil,
                                                options: [CBPeripheralManagerOptionRestoreIdentifierKey: "constellation.peripheral"])
        rssiTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.pollRSSI() }
        }
    }

    /// Stops radio use when the person leaves their constellation.
    func stop() {
        isRunning = false
        rssiTimer?.invalidate()
        rssiTimer = nil

        let centralManager = central
        if let centralManager, centralManager.state == .poweredOn {
            centralManager.stopScan()
        }
        for peer in peers.values {
            peer.peripheral.delegate = nil
            if let centralManager, centralManager.state == .poweredOn {
                centralManager.cancelPeripheralConnection(peer.peripheral)
            }
        }
        peers.removeAll()
        lastAttempt.removeAll()
        reassembly.removeAll()

        if let peripheralManager, peripheralManager.state == .poweredOn {
            peripheralManager.stopAdvertising()
            peripheralManager.removeAllServices()
        }
        centralManager?.delegate = nil
        peripheralManager?.delegate = nil
        central = nil
        peripheralManager = nil
        inbox = nil
        bluetoothState = .unknown

        onPeersChanged?(0)
        onBluetoothState?(.unknown)
        onPacket = nil
        onLinkUp = nil
        onRSSI = nil
        onPeersChanged = nil
        onBluetoothState = nil
    }

    /// Sends to every ready neighbour. Non-essential data (strangers' relays) is shed on congested links.
    func broadcast(_ data: Data, essential: Bool = true) {
        for id in peers.keys { send(data, to: id, essential: essential) }
    }

    func send(_ data: Data, to id: UUID, essential: Bool = true) {
        guard let peer = peers[id], let ch = peer.inbox, peer.peripheral.state == .connected else { return }
        let chunk = max(20, peer.peripheral.maximumWriteValueLength(for: .withoutResponse) - 4)
        let count = max(1, Int(ceil(Double(data.count) / Double(chunk))))
        guard count < 256, essential || peer.inFlight < Self.maxInFlight else { return }
        peers[id]?.inFlight += count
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

    /// No duplicates: in a crowd, duplicate reports would flood the main thread with hundreds of
    /// callbacks a second. Restarting the scan lets peers we turned away be reported again.
    private func startScanning() {
        guard isRunning, let central, central.state == .poweredOn else { return }
        central.stopScan()
        central.scanForPeripherals(withServices: [Self.serviceUUID],
                                   options: [CBCentralManagerScanOptionAllowDuplicatesKey: false])
    }

    private func pollRSSI() {
        guard isRunning else { return }
        ticks += 1
        if ticks % Self.rescanInterval == 0 { startScanning() }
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
        guard isRunning else { return }
        bluetoothState = central.state
        onBluetoothState?(central.state)
        guard central.state == .poweredOn else { peers.removeAll(); peersChanged(); return }
        // Restored links: redo the GATT handshake on those still up, forget the rest.
        for (id, p) in peers where p.inbox == nil || p.hello == nil {
            if p.peripheral.state == .connected { p.peripheral.discoverServices([Self.serviceUUID]) }
            else if p.peripheral.state != .connecting { peers[id] = nil }
        }
        startScanning()
    }

    func centralManager(_ central: CBCentralManager, willRestoreState dict: [String: Any]) {
        guard isRunning else { return }
        for p in dict[CBCentralManagerRestoredStatePeripheralsKey] as? [CBPeripheral] ?? [] {
            p.delegate = self
            peers[p.identifier] = Peer(peripheral: p)
        }
    }

    func centralManager(_ central: CBCentralManager, didDiscover peripheral: CBPeripheral,
                        advertisementData: [String: Any], rssi RSSI: NSNumber) {
        guard isRunning else { return }
        let id = peripheral.identifier
        guard peers[id] == nil, RSSI.intValue > Self.minConnectRSSI, RSSI.intValue != 127,
              peers.count < Self.maxPeers,
              Date.now.timeIntervalSince(lastAttempt[id] ?? .distantPast) > Self.reconnectInterval
        else { return }
        lastAttempt[id] = .now
        peers[id] = Peer(peripheral: peripheral)
        central.connect(peripheral)
        // CoreBluetooth never times out a connect, and a peer can stall before `hello`:
        // without this, dead attempts fill all `maxPeers` slots in a churning crowd.
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(Self.linkTimeout))
            guard let self, let peer = self.peers[id], !peer.ready else { return }
            self.peers[id] = nil
            central.cancelPeripheralConnection(peripheral)
        }
    }

    func centralManager(_ central: CBCentralManager, didConnect peripheral: CBPeripheral) {
        guard isRunning else { return }
        peripheral.delegate = self
        peripheral.discoverServices([Self.serviceUUID])
    }

    func centralManager(_ central: CBCentralManager, didFailToConnect peripheral: CBPeripheral, error: Error?) {
        guard isRunning else { return }
        peers[peripheral.identifier] = nil
    }

    func centralManager(_ central: CBCentralManager, didDisconnectPeripheral peripheral: CBPeripheral, error: Error?) {
        guard isRunning else { return }
        peers[peripheral.identifier] = nil
        peersChanged()
    }
}

extension BLEMesh: @MainActor CBPeripheralDelegate {
    func peripheral(_ peripheral: CBPeripheral, didDiscoverServices error: Error?) {
        guard isRunning else { return }
        guard let s = peripheral.services?.first(where: { $0.uuid == Self.serviceUUID }) else {
            central.cancelPeripheralConnection(peripheral); return
        }
        peripheral.discoverCharacteristics([Self.inboxUUID, Self.helloUUID], for: s)
    }

    func peripheral(_ peripheral: CBPeripheral, didDiscoverCharacteristicsFor service: CBService, error: Error?) {
        guard isRunning else { return }
        let id = peripheral.identifier
        for c in service.characteristics ?? [] {
            if c.uuid == Self.inboxUUID { peers[id]?.inbox = c }
            if c.uuid == Self.helloUUID { peripheral.readValue(for: c) }
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didUpdateValueFor characteristic: CBCharacteristic, error: Error?) {
        guard isRunning else { return }
        let id = peripheral.identifier
        guard characteristic.uuid == Self.helloUUID, let v = characteristic.value, v.count == 8 else { return }
        let wasReady = peers[id]?.ready ?? false
        peers[id]?.hello = v
        if !wasReady, peers[id]?.ready == true {
            peersChanged()
            onLinkUp?(id)
        }
    }

    func peripheral(_ peripheral: CBPeripheral, didWriteValueFor characteristic: CBCharacteristic, error: Error?) {
        guard isRunning else { return }
        if let n = peers[peripheral.identifier]?.inFlight, n > 0 { peers[peripheral.identifier]?.inFlight = n - 1 }
    }

    func peripheral(_ peripheral: CBPeripheral, didReadRSSI RSSI: NSNumber, error: Error?) {
        guard isRunning else { return }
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
        guard isRunning else { return }
        guard peripheral.state == .poweredOn else { return }
        inbox = CBMutableCharacteristic(type: Self.inboxUUID, properties: [.write, .writeWithoutResponse],
                                        value: nil, permissions: [.writeable])
        let hello = CBMutableCharacteristic(type: Self.helloUUID, properties: [.read], value: nil, permissions: [.readable])
        let service = CBMutableService(type: Self.serviceUUID, primary: true)
        service.characteristics = [inbox, hello]
        peripheral.removeAllServices()
        peripheral.add(service)
    }

    /// Required with a restore identifier. Nothing to adopt: `DidUpdateState` rebuilds the
    /// service (we need fresh `CBMutableCharacteristic` references) and restarts advertising.
    func peripheralManager(_ peripheral: CBPeripheralManager, willRestoreState dict: [String: Any]) {}

    func peripheralManager(_ peripheral: CBPeripheralManager, didAdd service: CBService, error: Error?) {
        guard isRunning, error == nil else { return }
        peripheral.startAdvertising([CBAdvertisementDataServiceUUIDsKey: [Self.serviceUUID]])
    }

    func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveWrite requests: [CBATTRequest]) {
        guard isRunning else { return }
        for r in requests { if let v = r.value { receive(frame: v, from: r.central.identifier) } }
        if let first = requests.first { peripheral.respond(to: first, withResult: .success) }
    }

    func peripheralManager(_ peripheral: CBPeripheralManager, didReceiveRead request: CBATTRequest) {
        guard isRunning else { return }
        guard request.offset <= helloValue.count else { peripheral.respond(to: request, withResult: .invalidOffset); return }
        request.value = helloValue.subdata(in: request.offset ..< helloValue.count)
        peripheral.respond(to: request, withResult: .success)
    }
}
