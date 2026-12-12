import Foundation
import SwiftUI
import Testing
@testable import Constellation

@MainActor
struct RecapTests {
    @Test func shareUsesTheSameFrozenSnapshotAtFullResolution() throws {
        let group = GroupInfo(key: .random(32), name: "Constelația Marei")
        let me = Me(id: UUID(), name: "Mara", colorIndex: 0)
        let store = ConstellationStore(inMemory: group, me: me)
        store.toggleSimulatedFriends()
        let captured = RecapCard.Snapshot(store)
        store.toggleDemo()
        #expect(captured.points.count == 5)
        #expect(captured.stars == 5)
        #expect(store.members.isEmpty)
        let image = try #require(RecapCard.renderer(for: captured).cgImage)
        #expect(image.width == 1080)
        #expect(image.height == 1920)
    }
}
