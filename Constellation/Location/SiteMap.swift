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

    enum Kind { case stage, experience, sport, music, entrance, medical }

    struct POI: Identifiable {
        let name: String
        let kind: Kind
        let at: CGPoint
        var id: String { "\(name)#\(Int(at.x))" }
    }

    /// Legend locations of the official map, measured on the full-res image (big violet letter circles).
    static let pois: [POI] = [
        // Locații NIBIRU (A–D)
        POI(name: "Nibiru Arena", kind: .stage, at: CGPoint(x: 2583, y: 1625)),
        POI(name: "Nibiru Central Stage", kind: .stage, at: CGPoint(x: 3208, y: 685)),
        POI(name: "Berăria Nibiru by Ursus", kind: .stage, at: CGPoint(x: 1772, y: 733)),
        POI(name: "The Fool Stand-up Comedy", kind: .stage, at: CGPoint(x: 2940, y: 1306)),
        // Experiențe (E–N)
        POI(name: "Hype Play", kind: .experience, at: CGPoint(x: 3036, y: 1406)),
        POI(name: "Parc de distracții", kind: .experience, at: CGPoint(x: 2071, y: 551)),
        POI(name: "Muzeul Planetelor", kind: .experience, at: CGPoint(x: 2240, y: 1345)),
        POI(name: "Roata panoramică", kind: .experience, at: CGPoint(x: 2011, y: 891)),
        POI(name: "Nibiru Space Theatre", kind: .experience, at: CGPoint(x: 2870, y: 1076)),
        POI(name: "Tiroliana Lidl", kind: .experience, at: CGPoint(x: 2367, y: 1165)),
        POI(name: "Internet Cafe: Aryo Gaming", kind: .experience, at: CGPoint(x: 3034, y: 1046)),
        POI(name: "Expo Reptile", kind: .experience, at: CGPoint(x: 1978, y: 1103)),
        POI(name: "Soundwaves Tattoo", kind: .experience, at: CGPoint(x: 3101, y: 1085)),
        POI(name: "Codițe Afro by Nazra", kind: .experience, at: CGPoint(x: 2787, y: 975)),
        // Sport (O–Q)
        POI(name: "Teren de basket by BT", kind: .sport, at: CGPoint(x: 2311, y: 825)),
        POI(name: "Terenuri de padel by Lidl", kind: .sport, at: CGPoint(x: 2412, y: 827)),
        POI(name: "Roller rink by Energy Games", kind: .sport, at: CGPoint(x: 1748, y: 1016)),
        // Music Spot (R–V)
        POI(name: "Eclipse Music Spot", kind: .music, at: CGPoint(x: 2642, y: 905)),
        POI(name: "Domeniile Mitroi", kind: .music, at: CGPoint(x: 2249, y: 618)),
        POI(name: "The Bus", kind: .music, at: CGPoint(x: 2100, y: 1011)),
        POI(name: "Piațeta Nibiru", kind: .music, at: CGPoint(x: 2803, y: 1127)),
        // Acces și facilități
        POI(name: "Acces rapid N", kind: .entrance, at: CGPoint(x: 1563, y: 429)),
        POI(name: "Acces rapid S", kind: .entrance, at: CGPoint(x: 3384, y: 1786)),
        POI(name: "Spital", kind: .medical, at: CGPoint(x: 1606, y: 954)),
        POI(name: "Caravana cu medici", kind: .medical, at: CGPoint(x: 2416, y: 1338)),
    ]

    static func poi(_ name: String) -> CGPoint { pois.first { $0.name == name }!.at }

    /// Default demo position: on the Promenadă, near Center Stage.
    static var demoStart: CLLocationCoordinate2D { coordinate(CGPoint(x: 3050, y: 900)) }

    /// Meeting-point label presets (SPEC F7).
    static let meetingLabels = [
        "La intrare", "La roata mare", "La bar", "Aici",
        "Un shot", "Mai multe shoturi", "Concert KISS FM",
        "Luăm apă", "Luăm ceva de mâncare", "Pauză 10 minute",
        "Ne vedem la scenă", "Dansăm la concert",
        "Ne retragem într-un loc mai liniștit", "Plecăm spre ieșire"
    ]
}
