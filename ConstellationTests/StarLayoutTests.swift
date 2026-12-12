import Foundation
import Testing
@testable import Constellation

struct StarLayoutTests {
    @Test func closeFriendsFitAroundEachOtherAndTheToolbar() throws {
        let bounds = CGRect(x: 8, y: 90, width: 375, height: 540)
        let tools = CGRect(x: 328, y: 150, width: 55, height: 340)
        let points = [CGPoint(x: 271, y: 270), CGPoint(x: 311, y: 286), CGPoint(x: 14, y: 105)]
        let blocked = points.map { CGRect(x: $0.x - 16, y: $0.y - 16, width: 32, height: 32) } + [tools]
        var layout = StarLayout(bounds: bounds, occupied: blocked)
        var labels = [CGRect]()
        for point in points {
            let placed = layout.placeLabel(near: point, width: 96)
            let rect = try #require(placed)
            #expect(bounds.contains(rect))
            #expect(!(blocked + labels).contains(where: rect.intersects))
            labels.append(rect)
        }
        let hidden = layout.placeLabel(near: .zero, width: 96)
        #expect(hidden == nil)
    }

    @Test func movementClampsAtBothEndsAndCanBeRetargeted() {
        let start = Date.now
        let end = CGPoint(x: 80, y: 40)
        let motion = StarMotion(start: .zero, date: start, duration: 2)
        let halfway = start.addingTimeInterval(1)
        #expect(motion.point(toward: end, at: start.addingTimeInterval(-1)) == .zero)
        #expect(motion.point(toward: end, at: start.addingTimeInterval(3)) == end)
        let point = motion.point(toward: end, at: halfway)
        #expect(point == CGPoint(x: 40, y: 20))
        let next = StarMotion(start: point, date: halfway, duration: 1)
        #expect(next.point(toward: .zero, at: halfway) == point)
    }
}
