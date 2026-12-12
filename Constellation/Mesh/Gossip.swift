import Foundation

/// Store-and-forward gossip state (SPEC §6.5): dedup by packetId until expiry,
/// TTL decrement on relay, held packets re-sent to every new neighbour.
nonisolated struct Gossip: Sendable {
    static let maxSeen = 2000
    static let maxHeld = 400

    private var seen: [Data: Date] = [:]        // packetId → expiry
    private(set) var held: [Data: Packet] = [:] // relayable packets

    enum Result: Equatable { case duplicate, expired, new(relay: Packet?) }

    static func expiry(_ p: Packet) -> Date { p.date.addingTimeInterval(p.type.lifetime) }

    /// A packet heard from a neighbour.
    mutating func receive(_ p: Packet, now: Date = .now) -> Result {
        let exp = Self.expiry(p)
        guard exp > now, p.date < now.addingTimeInterval(300) else { return .expired }
        guard seen[p.id] == nil else { return .duplicate }
        seen[p.id] = exp
        guard p.ttl > 1 else { return .new(relay: nil) }
        var relay = p
        relay.ttl -= 1
        hold(relay)
        return .new(relay: relay)
    }

    /// A packet we created ourselves.
    mutating func originate(_ p: Packet) {
        seen[p.id] = Self.expiry(p)
        hold(p)
    }

    mutating func drop(_ id: Data) { held[id] = nil }

    /// Live packets to hand to a fresh neighbour, newest first.
    func outbox(now: Date = .now, limit: Int = 50) -> [Packet] {
        held.values.filter { Self.expiry($0) > now }
            .sorted { $0.timestamp > $1.timestamp }
            .prefix(limit).map { $0 }
    }

    mutating func prune(now: Date = .now) {
        seen = seen.filter { $0.value > now }
        held = held.filter { Self.expiry($0.value) > now }
        if seen.count > Self.maxSeen {
            for (k, _) in seen.sorted(by: { $0.value < $1.value }).prefix(seen.count - Self.maxSeen) { seen[k] = nil }
        }
    }

    private mutating func hold(_ p: Packet) {
        held[p.id] = p
        if held.count > Self.maxHeld, let oldest = held.values.min(by: { $0.timestamp < $1.timestamp }) {
            held[oldest.id] = nil
        }
    }
}
