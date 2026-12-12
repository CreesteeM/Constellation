import Foundation
import Testing
@testable import Constellation

struct MeshTests {
    let crypto = GroupCrypto(keyData: .random(32))
    let fix = Fix(lat: 43.95, lon: 28.637, accuracy: 5, timestamp: Date(timeIntervalSince1970: 1_800_000_000), battery: 0.42)

    @Test func locPacketRoundTripsAndFitsOneWrite() throws {
        let payload = Payload.loc(memberId: UUID(), name: "Ana-Maria Ștefănescu-Popovici", color: 3, fix: fix)
        let p = try crypto.packet(payload, sender: .random(8))
        let wire = p.encoded
        #expect(wire.count <= 180)
        let back = try #require(Packet(wire))
        #expect(back == p)
        guard case let .loc(_, name, color, f) = try #require(crypto.open(back)) else { Issue.record("wrong type"); return }
        #expect(name.utf8.count <= 32)
        #expect(color == 3)
        #expect(f.battery == 0.42 && f.lat == fix.lat)
    }

    @Test func strangersCannotReadAndTamperFails() throws {
        let msg = ChatMessage(id: UUID(), from: UUID(), to: nil, preset: .atStage, timestamp: fix.timestamp)
        var p = try crypto.packet(.msg(msg), sender: .random(8))
        #expect(GroupCrypto(keyData: .random(32)).open(p) == nil)
        p.ttl -= 1                               // relays may change TTL
        #expect(crypto.open(p) == .msg(msg))
        p.timestamp += 1                         // but not the header
        #expect(crypto.open(p) == nil)
    }

    @Test func gossipDedupsAndDecrementsTTL() throws {
        var g = Gossip()
        let p = try crypto.packet(.ack(messageId: UUID(), by: UUID()), sender: .random(8))
        guard case let .new(relay) = g.receive(p) else { Issue.record("not new"); return }
        #expect(relay?.ttl == p.ttl - 1)
        #expect(g.receive(p) == .duplicate)
        #expect(g.outbox().count == 1)

        var last = p
        last.id = .random(16); last.ttl = 1
        #expect(g.receive(last) == .new(relay: nil))   // seen but not relayed further

        var old = p
        old.id = .random(16); old.timestamp -= 7 * 3600
        #expect(g.receive(old) == .expired)
    }

    @Test func joinURLRoundTrips() throws {
        let g = GroupInfo(key: .random(32), name: "Gașca de vară")
        let back = try #require(GroupInfo(joinURL: g.joinURL))
        #expect(back.id == g.id && back.key == g.key && back.name == g.name)
        #expect(GroupInfo(joinURL: "https://example.com") == nil)
    }
}
