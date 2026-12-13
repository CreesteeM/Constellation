import Foundation
import Testing
@testable import Constellation

/// Live Activity payload must stay under 4 KB (SPEC §6.8).
@Test func contentStateFitsActivityKitLimit() throws {
    let state = ConstellationActivityAttributes.ContentState(
        nextSetArtist: "NOVA RIVA", nextSetStage: "Arena",
        nextSetStart: .now, nextSetEnd: .now.addingTimeInterval(3600),
        nearestFriendName: "Ana", nearestFriendColorIndex: 1,
        nearestFriendDistanceMeters: 42, nearestFriendProximity: "near",
        nearestFriendFixAt: .now, meetingPointLabel: "La roata mare",
        meetingPointDistanceMeters: 210)
    #expect(try JSONEncoder().encode(state).count < 4096)
}

@MainActor
@Test func friendChangesAppearImmediatelyWhileMovementIsThrottled() {
    let initial = ConstellationActivityAttributes.ContentState(
        nextSetArtist: "Zara Zenit", nextSetStage: "NIBIRU Arena",
        nextSetStart: .now.addingTimeInterval(180), nextSetEnd: .now.addingTimeInterval(900))
    var friend = initial
    friend.nearestFriendName = "Mihai"
    friend.nearestFriendDistanceMeters = 25
    #expect(LiveActivityController.shouldUpdate(from: initial, to: friend, elapsed: 0, force: false))
    #expect(!LiveActivityController.shouldUpdate(from: friend, to: friend, elapsed: 20, force: true))
    var closer = friend
    closer.nearestFriendDistanceMeters = 12
    #expect(!LiveActivityController.shouldUpdate(from: friend, to: closer, elapsed: 5, force: false))
    #expect(LiveActivityController.shouldUpdate(from: friend, to: closer, elapsed: 10, force: false))
    #expect(LiveActivityController.shouldUpdate(from: closer, to: initial, elapsed: 1, force: false))
}
