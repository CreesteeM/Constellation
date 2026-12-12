import CoreGraphics
import CoreLocation
import UIKit

/// Official NIBIRU map 2026 (nibiru.net/harta, `harta-oficiala-2026-v2.webp`) + GPS ↔ pixel projection (SPEC §6.6).
///
/// Georeference from OpenStreetMap: the map's bottom-right corner is the junction of Str. Henri Coandă ×
/// Str. Emil Costinescu; the map is drawn with "up" ≈ 21.5° (parallel to the coast); the railway runs
/// ≈ 595 m west of Emil Costinescu, i.e. ≈ 1945 px → 3.27 px/m. Calibration knobs below [N: verify on site].
nonisolated enum SiteMap {
    static let size = CGSize(width: 3840, height: 2016)

    // Calibration knobs.
    static let anchor = (lat: 43.96105, lon: 28.64530)
    static let anchorPx = CGPoint(x: 3385, y: 1880)
    static let pxPerMeter = 3.27
    static let upBearingDeg = 21.5

    static var metersPerPixel: Double { 1 / pxPerMeter }

    /// Festival grounds (between the railway and the beach), used to centre the map.
    static let siteRect = CGRect(x: 1430, y: 380, width: 2250, height: 1540)

    private static let mPerDegLat = 110_574.0
    private static var mPerDegLon: Double { 111_320 * cos(anchor.lat * .pi / 180) }

    static func point(lat: Double, lon: Double) -> CGPoint {
        let e = (lon - anchor.lon) * mPerDegLon, n = (lat - anchor.lat) * mPerDegLat
        let t = upBearingDeg * .pi / 180
        let x = e * cos(t) - n * sin(t)          // metres along map-right
        let y = -(e * sin(t) + n * cos(t))       // metres along map-down
        return CGPoint(x: anchorPx.x + x * pxPerMeter, y: anchorPx.y + y * pxPerMeter)
    }

    static func point(_ f: Fix) -> CGPoint { point(lat: f.lat, lon: f.lon) }

    static func coordinate(_ p: CGPoint) -> CLLocationCoordinate2D {
        let x = (p.x - anchorPx.x) / pxPerMeter, y = (p.y - anchorPx.y) / pxPerMeter
        let t = upBearingDeg * .pi / 180
        let e = x * cos(t) - y * sin(t)
        let n = -(x * sin(t) + y * cos(t))
        return CLLocationCoordinate2D(latitude: anchor.lat + n / mPerDegLat, longitude: anchor.lon + e / mPerDegLon)
    }

    static func contains(_ f: Fix) -> Bool {
        CGRect(origin: .zero, size: size).contains(point(f))
    }

    static func distance(_ a: (lat: Double, lon: Double), _ b: (lat: Double, lon: Double)) -> Double {
        CLLocation(latitude: a.lat, longitude: a.lon).distance(from: CLLocation(latitude: b.lat, longitude: b.lon))
    }

    static func distance(_ a: Fix, _ b: Fix) -> Double { distance((a.lat, a.lon), (b.lat, b.lon)) }

    static let image: UIImage? = Bundle.main.path(forResource: "nibiru_map", ofType: "webp").flatMap(UIImage.init(contentsOfFile:))

    // MARK: Places (pixel positions of the official map's markers)

    enum Kind { case stage, experience, entrance, medical }

    struct POI: Identifiable {
        let name: String
        let kind: Kind
        let at: CGPoint
        var id: String { name }
    }

    static let pois: [POI] = [
        POI(name: "Nibiru Arena", kind: .stage, at: CGPoint(x: 2585, y: 1622)),
        POI(name: "Center Stage", kind: .stage, at: CGPoint(x: 3206, y: 684)),
        POI(name: "Berăria Nibiru", kind: .stage, at: CGPoint(x: 1771, y: 732)),
        POI(name: "The Fool", kind: .stage, at: CGPoint(x: 2940, y: 1298)),
        POI(name: "Space Theatre", kind: .experience, at: CGPoint(x: 2868, y: 1075)),
        POI(name: "Muzeul Planetelor", kind: .experience, at: CGPoint(x: 2239, y: 1346)),
        POI(name: "Parc de distracții", kind: .experience, at: CGPoint(x: 2069, y: 552)),
        POI(name: "Roata panoramică", kind: .experience, at: CGPoint(x: 1992, y: 1001)),
        POI(name: "Hype Play", kind: .experience, at: CGPoint(x: 3034, y: 1406)),
        POI(name: "Punct medical", kind: .medical, at: CGPoint(x: 1603, y: 953)),
        POI(name: "Acces rapid N", kind: .entrance, at: CGPoint(x: 1560, y: 427)),
        POI(name: "Acces rapid S", kind: .entrance, at: CGPoint(x: 3384, y: 1788)),
    ]

    static func poi(_ name: String) -> CGPoint { pois.first { $0.name == name }!.at }

    /// Default demo position: on the Promenadă, near Center Stage.
    static var demoStart: CLLocationCoordinate2D { coordinate(CGPoint(x: 3050, y: 900)) }

    /// Meeting-point label presets (SPEC F7).
    static let meetingLabels = ["La intrare", "La roata mare", "La bar", "Aici"]
}
