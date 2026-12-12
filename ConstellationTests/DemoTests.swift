import Foundation
import Testing
@testable import Constellation

@MainActor
struct DemoTests {
    let group = GroupInfo(key: .random(32), name: "Constelația Marei")
    let host = Me(id: UUID(), name: "Mara", colorIndex: 0)

    @Test func twoPhonesShareCountdownButHaveDistinctPositions() throws {
        let guest = Me(id: UUID(), name: "Ana", colorIndex: 3)
        let second = ConstellationStore(inMemory: group, me: guest)
        let first = ConstellationStore(inMemory: group, me: host, send: second.receive)
        first.toggleDemo()

        let anchor = try #require(first.demoAnchor)
        #expect(second.demoAnchor == anchor)
        #expect(second.nextSet?.start == anchor.addingTimeInterval(180))
        let a = try #require(first.myFix)
        let b = try #require(second.myFix)
        #expect(SiteMap.contains(a) && SiteMap.contains(b))
        #expect((80...150).contains(SiteMap.distance(a, b)))
        #expect(second.members[host.id]?.fix != nil)
        first.setDemoPosition(0, 0)
        #expect(first.myFix == a)
        first.send(.atStage)
        #expect(second.messages.last?.preset == .atStage)

        first.toggleDemo()
        #expect(!second.demoMode)
        #expect(first.myFix == nil && second.myFix == nil)
        #expect(second.members[host.id]?.fix == nil)
        #expect(second.messages.count == 1)
    }

    @Test func fallbackPreservesTheGroupPinAndOriginalLocation() throws {
        let store = ConstellationStore(inMemory: group, me: host)
        let crypto = GroupCrypto(keyData: group.key)
        let member = UUID()
        let sender = Data.random(8)
        let gps = Fix(lat: 44.44, lon: 26.1, accuracy: 10, timestamp: .now.addingTimeInterval(-15))
        store.receive(try crypto.packet(.loc(memberId: member, name: "Ana", color: 2, fix: gps), sender: sender).encoded)
        let original = try #require(store.members[member]?.fix)
        store.setMeetingPoint(lat: 43.96, lon: 28.64, label: "La intrare")
        store.toggleSimulatedFriends()
        let friend = try #require(store.sortedMembers.first { $0.name == "Mihai" })
        let demoFix = try #require(store.myFix)
        store.receive(try crypto.packet(.loc(memberId: member, name: "Ana", color: 2, fix: demoFix), sender: sender).encoded)
        let proposal = MeetingPoint(lat: demoFix.lat, lon: demoFix.lon, label: "La roata mare",
                                    setBy: friend.id, timestamp: .now.addingTimeInterval(10))
        store.receiveSimulated(try crypto.packet(.meet(proposal), sender: .random(8)).encoded)
        #expect(store.meetingPoint?.label == "La intrare")
        #expect(store.pendingProposal == nil)
        #expect(store.recap.longestLineMeters < 1000)
        store.toggleDemo()
        #expect(store.rsvps == [host.id: true])
        #expect(store.members.count == 1)
        #expect(store.members[member]?.fix == original)
    }

    @Test func rehearsalResetsAndScriptedTrafficStaysLocal() throws {
        var sent: [Data] = []
        let store = ConstellationStore(inMemory: group, me: host) { sent.append($0) }
        store.toggleDemo()
        sent.removeAll()
        store.toggleSimulatedFriends()
        #expect(store.members.count == 4)
        let mihai = try #require(store.sortedMembers.first { $0.name == "Mihai" })
        let fix = try #require(store.myFix)
        let crypto = GroupCrypto(keyData: group.key)
        let point = MeetingPoint(lat: fix.lat, lon: fix.lon, label: "La roata mare", setBy: mihai.id, timestamp: .now)
        let invitation = try crypto.packet(.meet(point), sender: .random(8))
        store.receiveSimulated(invitation.encoded)
        #expect(store.pendingProposal?.setBy == mihai.id)
        store.answerProposal(going: true)
        #expect(store.rsvps.count == 2)
        store.send(.whereAreYou)
        #expect(store.delivered.count == 1)
        let reply = ChatMessage(id: UUID(), from: mihai.id, preset: .atStage, timestamp: .now)
        let packet = try crypto.packet(.msg(reply), sender: .random(8))
        store.receiveSimulated(packet.encoded)
        #expect(store.unread == 1)
        store.startFinding(mihai.id)
        store.markReunion(with: mihai.id)
        #expect(store.recap.reunions == 1)
        #expect(sent.isEmpty)

        store.toggleDemo()
        #expect(!store.simulatedFriends && !store.finder.isSimulated)
        #expect(store.members.isEmpty && store.messages.isEmpty)
        #expect(store.delivered.isEmpty && store.unread == 0)
        #expect(store.meetingPoint == nil && store.rsvps.isEmpty)
        #expect(store.myFix == nil && store.recap == RecapStats())
        store.receive(packet.encoded) // An old build relaying the scripted message.
        #expect(store.messages.isEmpty)

        store.toggleSimulatedFriends()
        #expect(store.recap.offlineMessages == 0 && store.recap.reunions == 0)
        store.markReunion(with: mihai.id)
        #expect(store.recap.reunions == 1)
        store.toggleDemo()
    }
}
