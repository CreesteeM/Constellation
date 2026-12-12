import Foundation

/// Store-and-forward gossip state (SPEC §6.5): dedup by packetId until expiry,
/// TTL decrement on relay, held packets re-sent to every new neighbour.
///
/// Crowd-scale rules (45k people/day on one beach):
/// - priority packets (our group, any SOS) are relayed at once, kept longest and handed out first;
/// - strangers' packets use counter-based suppression: the store waits a random jitter and skips the
///   relay if `suppressAfterCopies` neighbours already rebroadcast it (classic broadcast-storm fix);
/// - only the newest `loc` per sender is held or relayed (sender id is in the clear header),
///   which also stops old locations from looping back once their id leaves `seen`.
nonisolated struct Gossip: Sendable {
    // Calibration knobs.
    static let maxSeen = 20_000              // ~1 MB; covers 30 min of loc traffic from a dense crowd
    static let maxHeld = 400
    static let relayJitter: ClosedRange<Double> = 0 ... 0.4
    static let suppressAfterCopies = 2       // duplicates heard during the jitter that cancel a relay

    private var seen: [Data: Date] = [:]        // packetId → expiry
    private var copies: [Data: Int] = [:]       // packetId → duplicates heard
    private var priority: Set<Data> = []        // packetIds of ours / SOS
    private var newestLoc: [Data: (id: Data, ts: UInt32, exp: Date)] = [:]   // sender → newest loc
    private(set) var held: [Data: Packet] = [:] // relayable packets

    enum Result: Equatable { case duplicate, expired, new(relay: Packet?) }

    static func expiry(_ p: Packet) -> Date { p.date.addingTimeInterval(p.type.lifetime) }

    /// A packet heard from a neighbour.
    mutating func receive(_ p: Packet, priority isPriority: Bool = false, now: Date = .now) -> Result {
        let exp = Self.expiry(p)
        guard exp > now, p.date < now.addingTimeInterval(300) else { return .expired }
        guard seen[p.id] == nil else { copies[p.id, default: 0] += 1; return .duplicate }
        seen[p.id] = exp
        if p.type == .loc {
            if let newest = newestLoc[p.sender], newest.ts >= p.timestamp { return .new(relay: nil) }  // older than ours
            noteLoc(p)
        }
        guard p.ttl > 1 else { return .new(relay: nil) }
        var relay = p
        relay.ttl -= 1
        hold(relay, priority: isPriority)
        return .new(relay: relay)
    }

    /// A packet we created ourselves.
    mutating func originate(_ p: Packet) {
        seen[p.id] = Self.expiry(p)
        hold(p, priority: true)
    }

    /// After the jitter: relay a stranger's packet only if it is still held and few neighbours echoed it.
    func shouldRelay(_ id: Data) -> Bool {
        held[id] != nil && copies[id, default: 0] < Self.suppressAfterCopies
    }

    func isPriority(_ id: Data) -> Bool { priority.contains(id) }

    mutating func drop(_ id: Data) { held[id] = nil; priority.remove(id) }

    /// Live packets to hand to a fresh neighbour: ours and SOS first, then newest first.
    func outbox(now: Date = .now, limit: Int = 50) -> [Packet] {
        held.values.filter { Self.expiry($0) > now }
            .sorted { a, b in
                let pa = priority.contains(a.id), pb = priority.contains(b.id)
                return pa != pb ? pa : a.timestamp > b.timestamp
            }
            .prefix(limit).map { $0 }
    }

    /// Held packets as bytes, so a relay survives iOS killing the app: [priority 1][len 2][packet]…
    func archive() -> Data {
        var out = Data()
        for p in held.values.sorted(by: { $0.id.lexicographicallyPrecedes($1.id) }) {   // stable bytes
            let bytes = p.encoded
            out.append(priority.contains(p.id) ? 1 : 0)
            out.append(UInt8(bytes.count >> 8)); out.append(UInt8(bytes.count & 0xFF))
            out.append(bytes)
        }
        return out
    }

    /// Takes back what `archive` wrote; expired packets are dropped, the rest are relayable again.
    mutating func restore(_ data: Data, now: Date = .now) {
        var i = data.startIndex
        while i + 3 <= data.endIndex {
            let isPriority = data[i] == 1
            let len = Int(data[i + 1]) << 8 | Int(data[i + 2])
            let end = i + 3 + len
            guard end <= data.endIndex else { return }
            if let p = Packet(data.subdata(in: i + 3 ..< end)), Self.expiry(p) > now, held[p.id] == nil {
                seen[p.id] = Self.expiry(p)
                hold(p, priority: isPriority)
            }
            i = end
        }
    }

    mutating func prune(now: Date = .now) {
        seen = seen.filter { $0.value > now }
        held = held.filter { Self.expiry($0.value) > now }
        priority = priority.filter { held[$0] != nil }
        copies = copies.filter { seen[$0.key] != nil }
        newestLoc = newestLoc.filter { $0.value.exp > now }
        if seen.count > Self.maxSeen {
            for (k, _) in seen.sorted(by: { $0.value < $1.value }).prefix(seen.count - Self.maxSeen) { seen[k] = nil }
        }
    }

    private mutating func hold(_ p: Packet, priority isPriority: Bool) {
        if p.type == .loc, newestLoc[p.sender]?.id != p.id { noteLoc(p) }
        held[p.id] = p
        if isPriority { priority.insert(p.id) }
        guard held.count > Self.maxHeld else { return }
        // Evict the oldest stranger packet; ours only if nothing else is left.
        let victim = held.values.filter { !priority.contains($0.id) }.min { $0.timestamp < $1.timestamp }
            ?? held.values.min { $0.timestamp < $1.timestamp }
        if let victim { drop(victim.id) }
    }

    /// `p` is now the newest loc of its sender: forget the previous one.
    private mutating func noteLoc(_ p: Packet) {
        if let old = newestLoc[p.sender] { drop(old.id) }
        newestLoc[p.sender] = (p.id, p.timestamp, Self.expiry(p))
    }
}
