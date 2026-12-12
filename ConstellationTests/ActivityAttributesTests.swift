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
