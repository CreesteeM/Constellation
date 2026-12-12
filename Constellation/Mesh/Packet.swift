import Foundation

/// Wire format (SPEC §6.3):
/// [ver 1][type 1][ttl 1][ts 4][packetId 16][groupTag 8][senderEphemeralId 8][payload = ChaChaPoly combined]
nonisolated enum PacketType: UInt8, Sendable {
    case loc = 1, msg, meet, ack, niTok, sos, demo, rsvp

    var initialTTL: UInt8 { self == .loc ? 4 : 7 }

    /// How long a packet stays relayable (SPEC §6.5).
    var lifetime: TimeInterval {
        switch self {
        case .loc: 30 * 60
        case .msg, .meet, .ack, .demo, .rsvp: 6 * 3600
        case .niTok: 120
        case .sos: 2 * 3600
        }
    }
}

nonisolated struct Packet: Equatable, Sendable {
    static let version: UInt8 = 1
    static let headerSize = 39

    var type: PacketType
    var ttl: UInt8
    var timestamp: UInt32
    var id: Data          // 16
    var groupTag: Data    // 8
    var sender: Data      // 8
    var payload: Data

    var date: Date { Date(timeIntervalSince1970: TimeInterval(timestamp)) }
    var hops: Int { Int(type.initialTTL) - Int(ttl) }

    /// Authenticated (not encrypted) header fields. TTL is excluded: relays decrement it.
    var aad: Data {
        var w = ByteWriter()
        w.u8(Packet.version); w.u8(type.rawValue); w.u32(timestamp)
        w.raw(id); w.raw(groupTag); w.raw(sender)
        return w.data
    }

    var encoded: Data {
        var w = ByteWriter()
        w.u8(Packet.version); w.u8(type.rawValue); w.u8(ttl); w.u32(timestamp)
        w.raw(id); w.raw(groupTag); w.raw(sender); w.raw(payload)
        return w.data
    }

    init(type: PacketType, ttl: UInt8, timestamp: UInt32, id: Data, groupTag: Data, sender: Data, payload: Data) {
        self.type = type; self.ttl = ttl; self.timestamp = timestamp
        self.id = id; self.groupTag = groupTag; self.sender = sender; self.payload = payload
    }

    init?(_ data: Data) {
        var r = ByteReader(data)
        guard r.u8() == Packet.version,
              let type = r.u8().flatMap(PacketType.init(rawValue:)),
              let ttl = r.u8(), let ts = r.u32(),
              let id = r.raw(16), let tag = r.raw(8), let sender = r.raw(8)
        else { return nil }
        self.init(type: type, ttl: ttl, timestamp: ts, id: id, groupTag: tag, sender: sender, payload: r.rest())
    }
}

/// Decrypted payloads. Binary-encoded to keep packets ≤ ~180 B (no fragmentation for loc/msg/meet).
nonisolated enum Payload: Equatable, Sendable {
    case loc(memberId: UUID, name: String, color: UInt8, fix: Fix)
    case msg(ChatMessage)
    case meet(MeetingPoint)
    case ack(messageId: UUID, by: UUID)
    case niTok(from: UUID, to: UUID, token: Data)
    case sos(SOSRequest)
    case demoSchedule(anchor: Date?)
    /// Answer to the current meeting point, identified by its timestamp.
    case rsvp(point: Date, by: UUID, going: Bool)

    var type: PacketType {
        switch self {
        case .loc: .loc
        case .msg: .msg
        case .meet: .meet
        case .ack: .ack
        case .niTok: .niTok
        case .sos: .sos
        case .demoSchedule: .demo
        case .rsvp: .rsvp
        }
    }

    func encode() -> Data {
        var w = ByteWriter()
        switch self {
        case let .loc(id, name, color, fix):
            w.uuid(id); w.string(name); w.u8(color); w.fix(fix)
        case let .msg(m):
            w.uuid(m.id); w.uuid(m.from); w.u8(m.to == nil ? 0 : 1)
            if let to = m.to { w.uuid(to) }
            w.u8(m.preset.rawValue); w.date(m.timestamp)
            if let text = m.customText {
                w.u8(1); w.shortString(text)
            } else {
                w.u8(0)
            }
        case let .meet(p):
            w.double(p.lat); w.double(p.lon); w.string(p.label); w.uuid(p.setBy); w.date(p.timestamp)
            w.u8(p.at == nil ? 0 : 1)
            if let at = p.at { w.date(at) }
        case let .ack(mid, by):
            w.uuid(mid); w.uuid(by)
        case let .niTok(from, to, token):
            w.uuid(from); w.uuid(to); w.raw(token)
        case let .sos(request):
            w.uuid(request.id); w.uuid(request.from); w.u8(sosKindCode(request.kind))
            w.u8(request.lat != nil && request.lon != nil ? 1 : 0)
            if let lat = request.lat, let lon = request.lon { w.double(lat); w.double(lon) }
            w.date(request.timestamp)
        case let .demoSchedule(anchor):
            w.u8(anchor == nil ? 0 : 1)
            if let anchor { w.date(anchor) }
        case let .rsvp(point, by, going):
            w.date(point); w.uuid(by); w.u8(going ? 1 : 0)
        }
        return w.data
    }

    static func decode(_ type: PacketType, _ data: Data) -> Payload? {
        var r = ByteReader(data)
        switch type {
        case .loc:
            guard let id = r.uuid(), let name = r.string(), let c = r.u8(), let fix = r.fix() else { return nil }
            return .loc(memberId: id, name: name, color: c, fix: fix)
        case .msg:
            guard let id = r.uuid(), let from = r.uuid(), let hasTo = r.u8() else { return nil }
            var to: UUID?
            if hasTo == 1 { guard let t = r.uuid() else { return nil }; to = t }
            guard let p = r.u8().flatMap(Preset.init(rawValue:)), let ts = r.date() else { return nil }
            var customText: String?
            if let hasText = r.u8() {
                guard hasText <= 1 else { return nil }
                if hasText == 1 {
                    guard let text = r.shortString(), !text.isEmpty else { return nil }
                    customText = text
                }
            }
            return .msg(ChatMessage(id: id, from: from, to: to, preset: p, customText: customText, timestamp: ts))
        case .meet:
            guard let lat = r.double(), let lon = r.double(), let label = r.string(),
                  let by = r.uuid(), let ts = r.date() else { return nil }
            var at: Date?
            if let hasAt = r.u8() {                    // optional trailer: older pins have no time
                guard hasAt <= 1 else { return nil }
                if hasAt == 1 { guard let t = r.date() else { return nil }; at = t }
            }
            return .meet(MeetingPoint(lat: lat, lon: lon, label: label, setBy: by, timestamp: ts, at: at))
        case .ack:
            guard let mid = r.uuid(), let by = r.uuid() else { return nil }
            return .ack(messageId: mid, by: by)
        case .niTok:
            guard let from = r.uuid(), let to = r.uuid() else { return nil }
            return .niTok(from: from, to: to, token: r.rest())
        case .sos:
            guard let id = r.uuid(), let from = r.uuid(), let rawKind = r.u8(),
                  let kind = sosKind(rawKind), let hasLocation = r.u8() else { return nil }
            var lat: Double?, lon: Double?
            if hasLocation == 1 {
                guard let decodedLat = r.double(), let decodedLon = r.double() else { return nil }
                lat = decodedLat; lon = decodedLon
            }
            guard let timestamp = r.date() else { return nil }
            return .sos(SOSRequest(id: id, from: from, kind: kind, lat: lat, lon: lon, timestamp: timestamp))
        case .demo:
            guard let enabled = r.u8(), enabled <= 1 else { return nil }
            if enabled == 0 { return .demoSchedule(anchor: nil) }
            guard let timestamp = r.date() else { return nil }
            return .demoSchedule(anchor: timestamp)
        case .rsvp:
            guard let point = r.date(), let by = r.uuid(), let going = r.u8(), going <= 1 else { return nil }
            return .rsvp(point: point, by: by, going: going == 1)
        }
    }
}

private nonisolated func sosKindCode(_ kind: SOSKind) -> UInt8 {
    switch kind { case .medical: 1; case .lost: 2; case .unsafe: 3 }
}

private nonisolated func sosKind(_ code: UInt8) -> SOSKind? {
    switch code { case 1: .medical; case 2: .lost; case 3: .unsafe; default: nil }
}

// MARK: - Byte helpers (big-endian)

nonisolated struct ByteWriter {
    var data = Data()
    mutating func u8(_ v: UInt8) { data.append(v) }
    mutating func u16(_ v: UInt16) { withUnsafeBytes(of: v.bigEndian) { data.append(contentsOf: $0) } }
    mutating func u32(_ v: UInt32) { withUnsafeBytes(of: v.bigEndian) { data.append(contentsOf: $0) } }
    mutating func u64(_ v: UInt64) { withUnsafeBytes(of: v.bigEndian) { data.append(contentsOf: $0) } }
    mutating func double(_ v: Double) { u64(v.bitPattern) }
    mutating func float(_ v: Float) { u32(v.bitPattern) }
    mutating func raw(_ d: Data) { data.append(d) }
    mutating func date(_ d: Date) { u32(UInt32(clamping: Int(d.timeIntervalSince1970))) }
    mutating func uuid(_ u: UUID) { withUnsafeBytes(of: u.uuid) { data.append(contentsOf: $0) } }
    /// UTF-8, max 32 bytes, never cut inside a character.
    mutating func string(_ s: String) {
        var out = ""
        for ch in s where (out + String(ch)).utf8.count <= 32 { out.append(ch) }
        let bytes = Data(out.utf8)
        u8(UInt8(bytes.count)); raw(bytes)
    }
    mutating func shortString(_ s: String) {
        let bytes = Data(s.utf8)
        let length = min(bytes.count, Int(UInt16.max))
        u16(UInt16(length)); raw(Data(bytes.prefix(length)))
    }
    mutating func fix(_ f: Fix) {
        double(f.lat); double(f.lon); float(Float(f.accuracy)); date(f.timestamp)
        u8(f.battery.map { UInt8(max(0, min(100, $0 * 100))) } ?? 255)
    }
}

nonisolated struct ByteReader {
    private let data: Data
    private var i: Int
    init(_ d: Data) { data = Data(d); i = 0 }

    mutating func raw(_ n: Int) -> Data? {
        guard n >= 0, i + n <= data.count else { return nil }
        defer { i += n }
        return data.subdata(in: i ..< i + n)
    }
    mutating func rest() -> Data { defer { i = data.count }; return data.subdata(in: min(i, data.count) ..< data.count) }
    mutating func u8() -> UInt8? { raw(1).map { $0[0] } }
    mutating func u16() -> UInt16? { raw(2).map { $0.reduce(0) { $0 << 8 | UInt16($1) } } }
    mutating func u32() -> UInt32? { raw(4).map { $0.reduce(0) { $0 << 8 | UInt32($1) } } }
    mutating func u64() -> UInt64? { raw(8).map { $0.reduce(0) { $0 << 8 | UInt64($1) } } }
    mutating func double() -> Double? { u64().map(Double.init(bitPattern:)) }
    mutating func float() -> Float? { u32().map(Float.init(bitPattern:)) }
    mutating func date() -> Date? { u32().map { Date(timeIntervalSince1970: TimeInterval($0)) } }
    mutating func uuid() -> UUID? {
        guard let b = raw(16) else { return nil }
        return UUID(uuid: (b[0], b[1], b[2], b[3], b[4], b[5], b[6], b[7], b[8], b[9], b[10], b[11], b[12], b[13], b[14], b[15]))
    }
    mutating func string() -> String? {
        guard let n = u8(), let b = raw(Int(n)) else { return nil }
        return String(data: b, encoding: .utf8)
    }
    mutating func shortString() -> String? {
        guard let n = u16(), let b = raw(Int(n)) else { return nil }
        return String(data: b, encoding: .utf8)
    }
    mutating func fix() -> Fix? {
        guard let lat = double(), let lon = double(), let acc = float(), let ts = date(), let bat = u8() else { return nil }
        return Fix(lat: lat, lon: lon, accuracy: Double(acc), timestamp: ts, battery: bat == 255 ? nil : Double(bat) / 100)
    }
}
