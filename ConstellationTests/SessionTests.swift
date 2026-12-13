import Foundation
import Testing
@testable import Constellation

@MainActor
struct SessionTests {
    @Test func manualStopKeepsTheGroupAndSilencesTrafficUntilResume() throws {
        let group = GroupInfo(key: .random(32), name: "Constelația Anei")
        let me = Me(id: UUID(), name: "Ana", colorIndex: 0)
        var sent = [Data]()
        let store = ConstellationStore(inMemory: group, me: me) { sent.append($0) }
        store.send(.atStage)
        store.setMeetingPoint(lat: 43.96, lon: 28.64, label: "La intrare")
        let pin = store.meetingPoint
        store.toggleSimulatedFriends()
        let friend = try #require(store.sortedMembers.first)
        store.startFinding(friend.id)
        #expect(store.finder.isSimulated && store.myFix != nil)

        store.stopSession()
        store.stopSession()
        #expect(store.sessionStopped && !store.finder.isSimulated)
        #expect(!store.demoMode && !store.simulatedFriends && store.myFix == nil)
        #expect(store.me == me && store.group == group && store.meetingPoint == pin)
        let count = sent.count
        let arrival = try GroupCrypto(keyData: group.key).packet(.demoSchedule(anchor: .now), sender: .random(8))
        store.receive(arrival.encoded)
        store.send(.whereAreYou)
        store.toggleSimulatedFriends()
        #expect(sent.count == count && !store.demoMode && !store.simulatedFriends)
        #expect(store.messages.map(\.preset) == [.atStage])

        store.resumeSession()
        store.resumeSession()
        store.send(.imOK)
        #expect(!store.sessionStopped && sent.count == count + 1)
        #expect(store.messages.map(\.preset) == [.atStage, .imOK])
        store.stopSession()
        store.leaveGroup()
        store.resumeSession()
        #expect(store.group == nil && !store.sessionStopped)
    }

    @Test func reconnectDoesNotReplayMyOldLocationOrRangingToken() throws {
        let crypto = GroupCrypto(keyData: .random(32))
        let me = UUID(), friend = UUID()
        let fix = Fix(lat: 43.96, lon: 28.64, accuracy: 10, timestamp: .now)
        var buffer = Gossip()
        let relay = try crypto.packet(.loc(memberId: friend, name: "Ana", color: 2, fix: fix), sender: .random(8))
        buffer.originate(relay)
        for _ in 0..<2 {
            buffer.originate(try crypto.packet(.loc(memberId: me, name: "Mara", color: 1, fix: fix), sender: .random(8)))
        }
        buffer.originate(try crypto.packet(.niTok(from: me, to: friend, token: Data([1])), sender: .random(8)))
        ConstellationStore.discardPresence(in: &buffer, member: me, crypto: crypto)
        var restored = Gossip()
        restored.restore(buffer.archive())
        #expect(restored.outbox().map(\.id) == [relay.id])
    }
}
