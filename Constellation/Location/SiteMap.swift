import CoreGraphics
import CoreLocation
import Foundation

/// NIBIRU site schematic + lat/lon ↔ site-point projection (SPEC §6.6).
/// ponytail: linear bbox projection over a ~1 km² own schematic (no official map yet);
/// swap for 3–4 control-point affine when the real map image (with permission) arrives.
nonisolated enum SiteMap {
    // Fictive bbox around Costinești. Calibration knobs.
    static let latMin = 43.9440, latMax = 43.9560
    static let lonMin = 28.6300, lonMax = 28.6440
    static let size = CGSize(width: 1000, height: 1190)   // ≈ real aspect (1.12 km × 1.33 km)

    static func point(lat: Double, lon: Double) -> CGPoint {
        CGPoint(x: (lon - lonMin) / (lonMax - lonMin) * size.width,
                y: (latMax - lat) / (latMax - latMin) * size.height)
    }

    static func point(_ f: Fix) -> CGPoint { point(lat: f.lat, lon: f.lon) }

    static func coordinate(_ p: CGPoint) -> CLLocationCoordinate2D {
        CLLocationCoordinate2D(latitude: latMax - Double(p.y / size.height) * (latMax - latMin),
                               longitude: lonMin + Double(p.x / size.width) * (lonMax - lonMin))
    }

    static func contains(_ f: Fix) -> Bool {
        (latMin ... latMax).contains(f.lat) && (lonMin ... lonMax).contains(f.lon)
    }

    static func distance(_ a: (lat: Double, lon: Double), _ b: (lat: Double, lon: Double)) -> Double {
        CLLocation(latitude: a.lat, longitude: a.lon).distance(from: CLLocation(latitude: b.lat, longitude: b.lon))
    }

    static func distance(_ a: Fix, _ b: Fix) -> Double { distance((a.lat, a.lon), (b.lat, b.lon)) }

    // MARK: Schematic (site points, not lat/lon)

    enum Kind { case stage, bar, wc, entrance, wheel, medical }

    struct POI: Identifiable {
        let name: String
        let kind: Kind
        let at: CGPoint
        var id: String { name }
        var coordinate: CLLocationCoordinate2D { SiteMap.coordinate(at) }
    }

    static let shoreX: CGFloat = 820      // sea east of this
    static let beachX: CGFloat = 730      // sand between beach and shore
    static let promenadeX: CGFloat = 690

    static let pois: [POI] = [
        POI(name: "Arena", kind: .stage, at: CGPoint(x: 440, y: 300)),
        POI(name: "Promenada", kind: .stage, at: CGPoint(x: 620, y: 640)),
        POI(name: "Berăria", kind: .stage, at: CGPoint(x: 360, y: 790)),
        POI(name: "Scena Plajă", kind: .stage, at: CGPoint(x: 775, y: 930)),
        POI(name: "Roata mare", kind: .wheel, at: CGPoint(x: 520, y: 500)),
        POI(name: "Bar Nord", kind: .bar, at: CGPoint(x: 580, y: 360)),
        POI(name: "Bar Sud", kind: .bar, at: CGPoint(x: 500, y: 930)),
        POI(name: "Toalete N", kind: .wc, at: CGPoint(x: 300, y: 460)),
        POI(name: "Toalete S", kind: .wc, at: CGPoint(x: 600, y: 1040)),
        POI(name: "Punct medical", kind: .medical, at: CGPoint(x: 250, y: 640)),
        POI(name: "Intrare Nord", kind: .entrance, at: CGPoint(x: 170, y: 250)),
        POI(name: "Intrare Sud", kind: .entrance, at: CGPoint(x: 190, y: 1050)),
    ]

    /// Default demo position: on the Promenadă.
    static let demoStart = coordinate(CGPoint(x: promenadeX, y: 700))

    /// Meeting-point label presets (SPEC F7).
    static let meetingLabels = ["La intrare", "La roata mare", "La bar", "Aici"]
}
