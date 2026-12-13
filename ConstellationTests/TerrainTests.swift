import Foundation
import Testing
@testable import Constellation

struct TerrainTests {
    @Test func panningKeepsEdgeLabelsAndSkipsDistantMarkers() {
        let view = CGSize(width: 402, height: 874)
        let wheel = SiteMap.poi("Roata panoramică")
        func camera(x: CGFloat) -> MapTransform {
            let offset = MapTransform.offset(keeping: wheel, at: CGPoint(x: x, y: 200), view: view, zoom: 1)
            return MapTransform(view: view, zoom: 1, offset: offset)
        }
        let edge = camera(x: -20)
        #expect(edge.visiblePOIs(overview: false).contains { $0.at == wheel })
        #expect(!edge.visiblePOIs(overview: true).contains { $0.at == wheel })
        #expect(!camera(x: -300).visiblePOIs(overview: false).contains { $0.at == wheel })
        #expect(abs(camera(x: 1).screen(wheel).x - camera(x: 0).screen(wheel).x - 1) < 0.001)
    }
}
