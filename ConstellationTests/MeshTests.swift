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

    @Test func sosPacketRoundTripsWithOptionalLocation() throws {
        let request = SOSRequest(id: UUID(), from: UUID(), kind: .medical,
                                 lat: fix.lat, lon: fix.lon, timestamp: fix.timestamp)
        let packet = try crypto.packet(.sos(request), sender: .random(8))
        let decoded = try #require(Packet(packet.encoded))
        guard case let .sos(result) = try #require(crypto.open(decoded)) else {
            Issue.record("wrong type")
            return
        }
        #expect(result.id == request.id)
        #expect(result.kind == .medical)
        #expect(result.lat == fix.lat && result.lon == fix.lon)
        #expect(result.timestamp == fix.timestamp)
    }

    @Test func freeTextMessageRoundTrips() throws {
        let text = "Sunt lângă scenă, vin în 2 minute 🙂"
        let message = ChatMessage(id: UUID(), from: UUID(), to: UUID(), preset: .custom,
                                 customText: text, timestamp: fix.timestamp)
        let packet = try crypto.packet(.msg(message), sender: .random(8))
        let decoded = try #require(Packet(packet.encoded))
        #expect(try crypto.open(decoded) == .msg(message))
    }

    @Test func demoScheduleAnchorRoundTripsAcrossGroupPackets() throws {
        let anchor = Date(timeIntervalSince1970: 1_800_000_000)
        for value: Date? in [anchor, nil] {
            let packet = try crypto.packet(.demoSchedule(anchor: value), sender: .random(8))
            let decoded = try #require(Packet(packet.encoded))
            #expect(try crypto.open(decoded) == .demoSchedule(anchor: value))
        }
    }

    @Test func proposalWithTimeAndRSVPRoundTrip() throws {
        let at = Date(timeIntervalSince1970: 1_800_000_900)
        let point = MeetingPoint(lat: 44.4, lon: 26.1, label: "La roata mare", setBy: UUID(),
                                 timestamp: fix.timestamp, at: at)
        for payload: Payload in [.meet(point), .rsvp(point: point.timestamp, by: UUID(), going: false)] {
            let decoded = try #require(Packet(try crypto.packet(payload, sender: .random(8)).encoded))
            #expect(try crypto.open(decoded) == payload)
        }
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

    @Test func gossipSurvivesRestart() throws {
        var g = Gossip()
        let ours = try crypto.packet(.ack(messageId: UUID(), by: UUID()), sender: .random(8))
        g.originate(ours)
        let stranger = try GroupCrypto(keyData: .random(32)).packet(.ack(messageId: UUID(), by: UUID()), sender: .random(8))
        _ = g.receive(stranger)

        var restored = Gossip()
        restored.restore(g.archive())
        #expect(Set(restored.outbox().map(\.id)) == [ours.id, stranger.id])
        #expect(restored.outbox().first?.id == ours.id)              // priority kept
        #expect(restored.receive(stranger) == .duplicate)            // not shown twice after restart
        #expect(restored.archive() == g.archive())

        var later = Gossip()
        later.restore(g.archive(), now: .now.addingTimeInterval(7 * 3600))
        #expect(later.outbox(now: .now.addingTimeInterval(7 * 3600)).isEmpty)   // expired ones dropped
        later.restore(Data([1, 0xFF]))                                          // truncated file is ignored
    }

    @Test func gossipCrowdRules() throws {
        var g = Gossip()
        let now = Date.now
        let stranger = GroupCrypto(keyData: .random(32))
        let sender = Data.random(8)
        func loc(_ at: Date) throws -> Packet {
            try stranger.packet(.loc(memberId: UUID(), name: "X", color: 1, fix: fix), sender: sender, now: at)
        }

        // Only the newest loc per sender is held; an older one arriving later is not relayed.
        let newer = try loc(now), older = try loc(now.addingTimeInterval(-60))
        #expect(g.receive(newer, now: now) != .duplicate)
        #expect(g.receive(older, now: now) == .new(relay: nil))
        let newest = try loc(now.addingTimeInterval(1))
        _ = g.receive(newest, now: now)
        #expect(g.held.keys.sorted { $0.base64EncodedString() < $1.base64EncodedString() }
                == [newest.id].sorted { $0.base64EncodedString() < $1.base64EncodedString() })

        // Counter-based suppression: enough echoes cancel a stranger's relay.
        #expect(g.shouldRelay(newest.id))
        for _ in 0 ..< Gossip.suppressAfterCopies { _ = g.receive(newest, now: now) }
        #expect(!g.shouldRelay(newest.id))

        // Ours go first in the outbox and survive eviction when strangers flood the store.
        let ours = try crypto.packet(.ack(messageId: UUID(), by: UUID()), sender: .random(8), now: now)
        _ = g.receive(ours, priority: true, now: now)
        for _ in 0 ... Gossip.maxHeld {
            _ = g.receive(try stranger.packet(.ack(messageId: UUID(), by: UUID()), sender: .random(8), now: now), now: now)
        }
        #expect(g.held.count == Gossip.maxHeld)
        #expect(g.outbox(now: now).first?.id == ours.id)
    }

    @Test func joinURLRoundTrips() throws {
        let g = GroupInfo(key: .random(32), name: "Gașca de vară")
        let back = try #require(GroupInfo(joinURL: g.joinURL))
        #expect(back.id == g.id && back.key == g.key && back.name == g.name)
        #expect(GroupInfo(joinURL: "https://example.com") == nil)
    }
}

struct SiteMapTests {
    /// Labels travel as 32-byte strings: a longer one would reach friends cut off.
    @Test func meetingLabelsReachFriendsWhole() throws {
        let crypto = GroupCrypto(keyData: .random(32))
        let ui = MeetingSuggestionCategory.all.flatMap(\.labels)
        #expect(Set(ui) == Set(SiteMap.meetingLabels))
        for label in SiteMap.meetingLabels {
            let point = MeetingPoint(lat: 43.95, lon: 28.63, label: label, setBy: UUID(),
                                     timestamp: Date(timeIntervalSince1970: 1_800_000_000), at: nil)
            let packet = try #require(Packet(try crypto.packet(.meet(point), sender: .random(8)).encoded))
            guard case let .meet(back) = try #require(crypto.open(packet)) else { Issue.record("wrong type"); return }
            #expect(back.label == label)
        }
    }

    @Test func pinchZoomKeepsTheFocalPointUnderTheFingers() {
        let view = CGSize(width: 393, height: 852)
        let anchor = CGPoint(x: 118, y: 364)
        let initial = MapTransform(view: view, zoom: 1.2, offset: CGSize(width: 24, height: -19))
        let sitePoint = initial.site(anchor)
        let nextOffset = MapTransform.offset(keeping: sitePoint, at: anchor, view: view, zoom: 2.15)
        let zoomed = MapTransform(view: view, zoom: 2.15, offset: nextOffset)
        let projected = zoomed.screen(sitePoint)

        #expect(abs(projected.x - anchor.x) < 0.001)
        #expect(abs(projected.y - anchor.y) < 0.001)
    }

    @Test func projectionRoundTripsAndPlacesNibiru() {
        // Google Maps pin for "NIBIRU Costinesti" (linked from nibiru.net/cum-ajungi) is on the grounds.
        let p = SiteMap.point(lat: 43.9618116, lon: 28.645624)
        #expect(SiteMap.siteRect.insetBy(dx: -100, dy: -100).contains(p))
        let c = SiteMap.coordinate(p)
        #expect(abs(c.latitude - 43.9618116) < 1e-7 && abs(c.longitude - 28.645624) < 1e-7)
        // Railway ≈ 595 m west of Emil Costinescu → ≈ 1945 px.
        #expect(abs(SiteMap.anchorPx.x - 595 * SiteMap.pxPerMeter - 1440) < 10)
    }
}
