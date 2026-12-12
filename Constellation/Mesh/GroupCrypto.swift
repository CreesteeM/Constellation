import CryptoKit
import Foundation

/// Group encryption (SPEC §6.5): ChaChaPoly with the shared group key,
/// hourly-rotating 8-byte group tag so strangers can't link packets across hours.
nonisolated struct GroupCrypto: Sendable {
    let key: SymmetricKey

    init(keyData: Data) { key = SymmetricKey(data: keyData) }

    static func hour(_ date: Date) -> UInt32 { UInt32(date.timeIntervalSince1970 / 3600) }

    func tag(hour: UInt32) -> Data {
        var h = hour.bigEndian
        let mac = HMAC<SHA256>.authenticationCode(for: Data(bytes: &h, count: 4), using: key)
        return Data(mac).prefix(8)
    }

    /// Tags accepted as "ours": current and previous hour (packets can be an hour old in transit).
    func acceptedTags(now: Date) -> Set<Data> {
        let h = Self.hour(now)
        return [tag(hour: h), tag(hour: h &- 1)]
    }

    func seal(_ plain: Data, aad: Data) throws -> Data {
        try ChaChaPoly.seal(plain, using: key, authenticating: aad).combined
    }

    func open(_ sealed: Data, aad: Data) throws -> Data {
        try ChaChaPoly.open(ChaChaPoly.SealedBox(combined: sealed), using: key, authenticating: aad)
    }

    /// Builds an encrypted packet for this group.
    func packet(_ payload: Payload, sender: Data, now: Date = .now) throws -> Packet {
        var p = Packet(type: payload.type, ttl: payload.type.initialTTL,
                       timestamp: UInt32(now.timeIntervalSince1970), id: .random(16),
                       groupTag: tag(hour: Self.hour(now)), sender: sender, payload: Data())
        p.payload = try seal(payload.encode(), aad: p.aad)
        return p
    }

    /// Cheap header check (no decryption): is this packet tagged for our group?
    func owns(_ p: Packet, now: Date = .now) -> Bool {
        acceptedTags(now: p.date).contains(p.groupTag) || acceptedTags(now: now).contains(p.groupTag)
    }

    /// Decrypts a packet if it belongs to this group.
    func open(_ p: Packet, now: Date = .now) -> Payload? {
        guard owns(p, now: now), let plain = try? open(p.payload, aad: p.aad) else { return nil }
        return Payload.decode(p.type, plain)
    }
}
