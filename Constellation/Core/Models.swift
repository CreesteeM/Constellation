import Foundation

/// Data model (SPEC §6.3). Plain values, persisted as one JSON file.

nonisolated struct Fix: Codable, Hashable, Sendable {
    var lat: Double
    var lon: Double
    var accuracy: Double
    var timestamp: Date
    var battery: Double?
}

nonisolated enum Proximity: String, Codable, Sendable, Comparable {
    case veryClose, near, far, outOfRange

    var label: String {
        switch self {
        case .veryClose: "Foarte aproape"
        case .near: "Aproape"
        case .far: "Departe"
        case .outOfRange: "În afara razei"
        }
    }

    /// Filled segments on the 4-segment bar.
    var level: Int {
        switch self { case .veryClose: 4; case .near: 3; case .far: 2; case .outOfRange: 1 }
    }

    // Calibration knobs (dBm, smoothed). SPEC §5.2 F3 [N].
    static func from(rssi: Double?) -> Proximity {
        guard let rssi else { return .outOfRange }
        if rssi > -58 { return .veryClose }
        if rssi > -72 { return .near }
        if rssi > -88 { return .far }
        return .outOfRange
    }

    private var rank: Int { 4 - level }
    static func < (a: Proximity, b: Proximity) -> Bool { a.rank < b.rank }
}

nonisolated enum FixSource: String, Codable, Sendable { case direct, relayed, none }

nonisolated struct Member: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var name: String
    var colorIndex: Int
    var fix: Fix?
    var source: FixSource = .none
    var hops: Int = 0
    var lastBLESeenAt: Date?
    var rssi: Double?
    var proximity: Proximity = .outOfRange

    var initial: String { String(name.prefix(1)).uppercased() }
}

nonisolated struct MeetingPoint: Codable, Hashable, Sendable {
    var lat: Double
    var lon: Double
    var label: String
    var setBy: UUID
    var timestamp: Date
    var at: Date? = nil    // proposed time; nil = "acum"
}

nonisolated enum Preset: UInt8, CaseIterable, Codable, Sendable {
    case atStage = 1, meetAtPin, whereAreYou, imOK, needWater, lowBattery, goingHome, comeHere, custom = 255

    var text: String {
        switch self {
        case .atStage: "Sunt la scenă"
        case .meetAtPin: "Ne vedem la punctul de întâlnire"
        case .whereAreYou: "Unde ești?"
        case .imOK: "Sunt OK"
        case .needWater: "Am nevoie de apă"
        case .lowBattery: "Bateria pe ducă"
        case .goingHome: "Plec acasă"
        case .comeHere: "Vino încoace"
        case .custom: "Mesaj"
        }
    }
}

nonisolated struct ChatMessage: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var from: UUID
    var to: UUID?          // nil = whole group
    var preset: Preset
    var customText: String? = nil
    var timestamp: Date
    var hops: Int = 0

    var displayText: String { customText ?? preset.text }
}

/// A short-lived request for event staff. It is not an emergency service.
nonisolated enum SOSKind: String, Codable, CaseIterable, Sendable {
    case medical, lost, unsafe

    var title: String {
        switch self {
        case .medical: "Am nevoie de ajutor medical"
        case .lost: "M-am pierdut de grup"
        case .unsafe: "Am nevoie de ajutorul personalului"
        }
    }
}

nonisolated struct SOSRequest: Codable, Identifiable, Hashable, Sendable {
    var id: UUID
    var from: UUID
    var kind: SOSKind
    var lat: Double?
    var lon: Double?
    var timestamp: Date
    var hops: Int = 0
    var status: SOSStatus = .pending
}

nonisolated enum SOSStatus: String, Codable, Sendable { case pending, received, acknowledged }

nonisolated struct GroupInfo: Codable, Hashable, Sendable {
    var id: UUID
    var key: Data          // 32 B
    var name: String
    var createdAt: Date

    static let maxStars = 8

    var joinURL: String {
        "constellation://join?g=\(id.uuidString)&k=\(key.base64URL)&n=\(name.addingPercentEncoding(withAllowedCharacters: .alphanumerics) ?? "")"
    }

    init(id: UUID = UUID(), key: Data, name: String, createdAt: Date = .now) {
        self.id = id; self.key = key; self.name = name; self.createdAt = createdAt
    }

    /// Parses `constellation://join?g=&k=&n=` (QR payload or pasted code).
    init?(joinURL string: String) {
        guard let c = URLComponents(string: string.trimmingCharacters(in: .whitespacesAndNewlines)),
              c.scheme == "constellation", c.host == "join",
              let items = c.queryItems,
              let g = items.first(where: { $0.name == "g" })?.value.flatMap(UUID.init(uuidString:)),
              let k = items.first(where: { $0.name == "k" })?.value.flatMap(Data.init(base64URL:)), k.count == 32
        else { return nil }
        self.init(id: g, key: k, name: items.first(where: { $0.name == "n" })?.value ?? "Constelația")
    }
}

nonisolated struct Me: Codable, Hashable, Sendable {
    var id: UUID
    var name: String
    var colorIndex: Int
}

nonisolated struct RecapStats: Codable, Hashable, Sendable {
    var reunions = 0
    var offlineMessages = 0
    var longestLineMeters = 0.0
}

extension Data {
    nonisolated var base64URL: String {
        base64EncodedString().replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_").replacingOccurrences(of: "=", with: "")
    }

    nonisolated init?(base64URL s: String) {
        var b = s.replacingOccurrences(of: "-", with: "+").replacingOccurrences(of: "_", with: "/")
        b += String(repeating: "=", count: (4 - b.count % 4) % 4)
        self.init(base64Encoded: b)
    }

    nonisolated static func random(_ count: Int) -> Data {
        var g = SystemRandomNumberGenerator()
        return Data((0..<count).map { _ in UInt8.random(in: .min ... .max, using: &g) })
    }
}

extension Date {
    /// "acum 3 min" style relative age.
    func ageText(now: Date = .now) -> String {
        let s = max(0, Int(now.timeIntervalSince(self)))
        if s < 45 { return "acum" }
        if s < 3600 { return "acum \(max(1, s / 60)) min" }
        return "acum \(s / 3600) h"
    }
}
