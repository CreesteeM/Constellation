import Foundation
import SwiftUI
import Testing
@testable import Constellation

@MainActor
struct RecapTests {
    @Test func reunionKeepsEveryStarVisibleEvenAtTheEdgeOfTheCard() {
        let corner = CGPoint(x: 279, y: 33)
        let other = CGPoint(x: 33, y: 180)
        let points = Array(repeating: corner, count: 5) + [other]
        let size = CGSize(width: 312, height: 260)
        let drawn = RecapConstellation.spacedCenters(points, in: size)
        #expect(drawn.count == points.count)
        #expect(drawn.first == corner)
        #expect(drawn.last == other)
        for (index, center) in drawn.enumerated() {
            #expect(CGRect(origin: .zero, size: size).insetBy(dx: 20, dy: 20).contains(center))
            for neighbor in drawn.prefix(index) {
                #expect(hypot(center.x - neighbor.x, center.y - neighbor.y) >= 24)
            }
        }
    }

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
