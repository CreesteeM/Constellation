import ActivityKit
import Foundation

/// SPEC §6.8. Target membership: app + widget (via the shared `Shared/` folder).
nonisolated struct ConstellationActivityAttributes: ActivityAttributes {
    nonisolated struct ContentState: Codable, Hashable, Sendable {
        var nextSetArtist: String
        var nextSetStage: String
        var nextSetStart: Date
        var nextSetEnd: Date
        var nearestFriendName: String?
        var nearestFriendColorIndex: Int?
        var nearestFriendDistanceMeters: Double?
        var nearestFriendProximity: String?   // veryClose / near / far / outOfRange
        var nearestFriendFixAt: Date?         // fix age is derived at render time
        var meetingPointLabel: String?
        var meetingPointDistanceMeters: Double?
    }

    var groupName: String
    var festivalName: String
    var festivalTintHex: String
}
