import SwiftUI
import CoreGraphics

enum SiteTerrain {
    /// Illustration in site pixels, with the origin and scale set by the map camera.
    static func draw(in ctx: inout GraphicsContext, origin: CGPoint, k: CGFloat) {
        ctx.concatenate(CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: origin.x, ty: origin.y))

        drawSurroundings(in: &ctx)
        let bounds = Path(CGRect(x: 0, y: 0, width: 3840, height: 2016))
        let layeredFill = FillStyle(eoFill: true)
        // Night palette: black-plum ground, violet districts and NIBIRU pink highlights.
        ctx.fill(bounds, with: .color(Color(hex: 0x100A18)))
        ctx.fill(SiteTerrainData.pathPath, with: .color(Color(hex: 0x30213A)))
        ctx.fill(SiteTerrainData.greenPath, with: .color(Color(hex: 0x171020)), style: layeredFill)
        // Beach uses muted plum so its shape stays readable without introducing a brown block.
        fill(sand, color: Color(hex: 0x25172E), in: &ctx)
        ctx.fill(SiteTerrainData.asphaltPath, with: .color(Color(hex: 0x17121F)), style: layeredFill)
        ctx.fill(SiteTerrainData.markingsPath, with: .color(Color(hex: 0x493653)), style: layeredFill)
        ctx.fill(SiteTerrainData.treeBasePath, with: .color(Color(hex: 0x21142D)), style: layeredFill)
        ctx.fill(SiteTerrainData.treeHighlightPath, with: .color(Color(hex: 0x382148)), style: layeredFill)
        ctx.fill(SiteTerrainData.roofPath, with: .color(Color(hex: 0x251831)), style: layeredFill)
        ctx.fill(SiteTerrainData.violetPath, with: .color(Color(hex: 0x9B62C3).opacity(0.66)), style: layeredFill)
        ctx.fill(SiteTerrainData.pinkPath, with: .color(Color(hex: 0xE75AA8).opacity(0.58)), style: layeredFill)
        ctx.fill(SiteTerrainData.waterPath, with: .color(Color(hex: 0x0B0914)), style: layeredFill)
        // Use the same OSM shoreline over both the site illustration and its surroundings.
        // This hides the illustration's separately traced sea edge, which otherwise creates
        // a visible seam where the two maps disagree by a few pixels.
        drawCoastalWater(in: &ctx)
        ctx.stroke(SiteTerrainData.treeHighlightPath, with: .color(Color(hex: 0x76508F).opacity(0.72)), lineWidth: 1.0)
        if k >= 0.25 {
            ctx.stroke(SiteTerrainData.railGuidePath, with: .color(Color(hex: 0x9D8AAE)), lineWidth: 2.0)
            ctx.stroke(SiteTerrainData.pathPath, with: .color(Color(hex: 0xC2A4D7).opacity(0.34)), lineWidth: 1 / max(k, 0.001))
        }
        drawPlanets(in: &ctx)
        drawEdgeBlend(in: &ctx)
        // The edge fade must not tint the sea: repaint it so the water reads as one surface past the map edge.
        drawCoastalWater(in: &ctx)
        drawLabels(in: &ctx, inverseScale: 1 / max(k, 0.001))
    }

    // Geometry never changes while panning. Build the paths once in site coordinates.
    private static let green = areas(SiteContextData.green)
    private static let sand = areas(SiteContextData.sand)
    private static let water = areas(SiteContextData.water)
    private static let buildings = path(SiteContextData.buildings, closed: true)
    private static let rail = path(SiteContextData.rail)
    private static let majorRoads = path(SiteContextData.majorRoad)
    private static let localRoads = path(SiteContextData.localRoad)
    private static let trails = path(SiteContextData.paths)
    private static let coast = path(SiteContextData.coast)

    /// OSM surroundings projected into the same local coordinate system as the venue map.
    /// The venue itself is painted afterward, keeping its illustrated detail above context.
    private static func drawSurroundings(in ctx: inout GraphicsContext) {
        let backdrop = Path(CGRect(x: -12_000, y: -12_000, width: 28_000, height: 28_000))
        // Continue the same dark plum ground used by the illustrated festival map beyond its bounds.
        ctx.fill(backdrop, with: .color(Color(hex: 0x100A18)))

        fill(green, color: Color(hex: 0x21142D).opacity(0.9), in: &ctx)
        fill(sand, color: Color(hex: 0x25172E), in: &ctx)
        fill(water, color: Color(hex: 0x0B0914), in: &ctx)

        ctx.fill(buildings, with: .color(Color(hex: 0x251831).opacity(0.95)), style: FillStyle(eoFill: true))
        ctx.stroke(buildings, with: .color(Color(hex: 0x614676).opacity(0.72)), lineWidth: 3)

        ctx.stroke(rail, with: .color(Color(hex: 0x17121F)), style: StrokeStyle(lineWidth: 18, lineCap: .round))
        ctx.stroke(rail, with: .color(Color(hex: 0xA88FBB).opacity(0.68)), style: StrokeStyle(lineWidth: 3, lineCap: .round, dash: [24, 16]))

        ctx.stroke(majorRoads, with: .color(Color(hex: 0x17121F)), style: StrokeStyle(lineWidth: 27, lineCap: .round, lineJoin: .round))
        ctx.stroke(majorRoads, with: .color(Color(hex: 0x493653)), style: StrokeStyle(lineWidth: 12, lineCap: .round, lineJoin: .round))
        ctx.stroke(localRoads, with: .color(Color(hex: 0x17121F)), style: StrokeStyle(lineWidth: 19, lineCap: .round, lineJoin: .round))
        ctx.stroke(localRoads, with: .color(Color(hex: 0x493653).opacity(0.9)), style: StrokeStyle(lineWidth: 8, lineCap: .round, lineJoin: .round))
        ctx.stroke(trails, with: .color(Color(hex: 0xC2A4D7).opacity(0.34)), style: StrokeStyle(lineWidth: 5, lineCap: .round, lineJoin: .round, dash: [22, 14]))
    }

    /// Extends one continuous sea fill from the OSM coastline across the festival map and
    /// the surrounding map. Keeping this above the site illustration removes the hard seam.
    private static let seaAreas: [Path] = SiteContextData.coast.compactMap { coastline in
        guard let first = coastline.first, let last = coastline.last, coastline.count > 1 else { return nil }
        var sea = Path()
        sea.addLines(coastline)
        sea.addLine(to: CGPoint(x: 8_000, y: last.y))
        sea.addLine(to: CGPoint(x: 8_000, y: first.y))
        sea.closeSubpath()
        return sea
    }

    private static func drawCoastalWater(in ctx: inout GraphicsContext) {
        fill(seaAreas, color: Color(hex: 0x0B0914), in: &ctx)
        ctx.stroke(coast, with: .color(Color(hex: 0x0B0914)), style: StrokeStyle(lineWidth: 24, lineCap: .round))
        ctx.stroke(coast, with: .color(Color(hex: 0xA77BC4).opacity(0.46)), style: StrokeStyle(lineWidth: 3, lineCap: .round))
    }

    private static func areas(_ features: [[CGPoint]]) -> [Path] {
        features.compactMap { points in
            guard points.count > 2 else { return nil }
            var area = Path()
            area.addLines(points)
            area.closeSubpath()
            return area
        }
    }

    private static func fill(_ areas: [Path], color: Color, in ctx: inout GraphicsContext) {
        for area in areas { ctx.fill(area, with: .color(color)) }
    }

    private static func path(_ features: [[CGPoint]], closed: Bool = false) -> Path {
        var result = Path()
        for points in features where points.count > (closed ? 2 : 1) {
            result.addLines(points)
            if closed { result.closeSubpath() }
        }
        return result
    }

    /// Softly blends the venue illustration into its real surroundings instead of exposing
    /// the hard rectangular edge of the source map on a full-screen phone layout.
    private static func drawEdgeBlend(in ctx: inout GraphicsContext) {
        let edge = Color(hex: 0x100A18)
        let fade: CGFloat = 320
        let width: CGFloat = 3840
        let height: CGFloat = 2016
        ctx.fill(Path(CGRect(x: 0, y: 0, width: width, height: fade)),
                 with: .linearGradient(Gradient(colors: [edge, edge.opacity(0)]),
                                       startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: 0, y: fade)))
        ctx.fill(Path(CGRect(x: 0, y: height - fade, width: width, height: fade)),
                 with: .linearGradient(Gradient(colors: [edge.opacity(0), edge]),
                                       startPoint: CGPoint(x: 0, y: height - fade), endPoint: CGPoint(x: 0, y: height)))
        ctx.fill(Path(CGRect(x: 0, y: 0, width: fade, height: height)),
                 with: .linearGradient(Gradient(colors: [edge, edge.opacity(0)]),
                                       startPoint: CGPoint(x: 0, y: 0), endPoint: CGPoint(x: fade, y: 0)))
        ctx.fill(Path(CGRect(x: width - fade, y: 0, width: fade, height: height)),
                 with: .linearGradient(Gradient(colors: [edge.opacity(0), edge]),
                                       startPoint: CGPoint(x: width - fade, y: 0), endPoint: CGPoint(x: width, y: 0)))
    }

    private static func drawLabels(in ctx: inout GraphicsContext, inverseScale: CGFloat) {
        let labels: [(String, CGFloat, CGFloat, Bool)] = [
            ("CAMPING", 1845, 76, false),
            ("PARCARE", 285, 258, false),
            ("STAȚIE AUTOBUZ", 1010, 250, false),
            ("HELIPORT", 800, 438, false),
            ("COSTINEȘTI", 2260, 1970, false),
            ("STR. HENRI COANDĂ", 3190, 1936, false),
            ("STR. EMIL COSTINESCU", 3415, 1440, true),
            ("MAREA NEAGRĂ", 4220, 1150, true),
            ("CALEA FERATĂ COSTINEȘTI – CONSTANȚA", 1392, 1340, true),
            ("GARA COSTINEȘTI", 1250, 1982, false),
            ("DN 39", 77, 1040, true)
        ]
        for (title, x, y, vertical) in labels {
            let text = Text(title)
                .font(.system(size: 9.5 * inverseScale, weight: .semibold, design: .rounded))
                .tracking(0.7 * inverseScale)
                .foregroundColor(Color(hex: 0xD5C2E8).opacity(0.82))
            if vertical {
                var rotated = ctx
                rotated.translateBy(x: x, y: y)
                rotated.rotate(by: .degrees(-90))
                rotated.draw(text, at: .zero)
            } else {
                ctx.draw(text, at: CGPoint(x: x, y: y))
            }
        }
    }

    private static func drawPlanets(in ctx: inout GraphicsContext) {
        ctx.fill(planetGround, with: .color(Color(hex: 0x100A18)))
        ctx.fill(orangePlanet, with: .color(Color(hex: 0x7A3F9D)))
        ctx.fill(orangeSwirl, with: .color(Color(hex: 0xD781C1)))
        ctx.fill(pinkPlanet, with: .color(Color(hex: 0xD84D91)))
        ctx.fill(pinkHighlight, with: .color(Color(hex: 0xF2A5D1).opacity(0.84)))
        ctx.fill(amberPlanet, with: .color(Color(hex: 0x6B4C86)))
        ctx.fill(amberBands, with: .color(Color(hex: 0xC1A5FC)))
        ctx.fill(bluePlanet, with: .color(Color(hex: 0x51436F)))
        ctx.fill(blueBands, with: .color(Color(hex: 0xBFA9D8).opacity(0.78)))
        ctx.fill(redPlanet, with: .color(Color(hex: 0x702B58)))
        ctx.fill(redSwirl, with: .color(Color(hex: 0xD77BAD).opacity(0.84)))
        ctx.stroke(saturnRing, with: .color(Color(hex: 0xBFA9D8)), lineWidth: 7)
        ctx.fill(saturnPlanet, with: .color(Color(hex: 0x857496)))
        ctx.stroke(saturnEquator, with: .color(Color(hex: 0xE0D0EC).opacity(0.78)), lineWidth: 4)
        for (index, petal) in carouselPetals.enumerated() {
            ctx.fill(petal, with: .color(Color(hex: index.isMultiple(of: 2) ? 0xF18CC3 : 0xD95AA4)))
        }
        ctx.fill(carouselHub, with: .color(Color(hex: 0xE84B9F)))
        ctx.stroke(carouselSpokes, with: .color(Color(hex: 0xF6B1D7).opacity(0.9)), lineWidth: 2)
        ctx.stroke(carouselLegs, with: .color(Color(hex: 0x7B3FA0)), lineWidth: 4)
        ctx.stroke(orangeShadowErase, with: .color(Color(hex: 0x100A18)), lineWidth: 20)
    }

    private static let orangeShadowErase: Path = {
        var p = Path()
        p.move(to: CGPoint(x: 1814, y: 1312))
        p.addCurve(to: CGPoint(x: 1870, y: 1283), control1: CGPoint(x: 1844, y: 1312), control2: CGPoint(x: 1857, y: 1291))
        return p
    }()

    private static func ellipse(_ x: CGFloat, _ y: CGFloat, _ rx: CGFloat, _ ry: CGFloat) -> Path {
        Path(ellipseIn: CGRect(x: x - rx, y: y - ry, width: rx * 2, height: ry * 2))
    }

    private static let orangePlanet = ellipse(1775, 1240, 48, 47)
    private static let planetGround: Path = {
        var p = Path()
        p.addEllipse(in: CGRect(x: 1730, y: 1170, width: 145, height: 145))
        p.addEllipse(in: CGRect(x: 1795, y: 1270, width: 90, height: 60))
        p.move(to: CGPoint(x: 1815, y: 1235))
        p.addCurve(to: CGPoint(x: 1845, y: 1295), control1: CGPoint(x: 1870, y: 1245), control2: CGPoint(x: 1865, y: 1284))
        p.addCurve(to: CGPoint(x: 1815, y: 1235), control1: CGPoint(x: 1830, y: 1280), control2: CGPoint(x: 1824, y: 1245))
        p.closeSubpath()
        p.addEllipse(in: CGRect(x: 2070, y: 1095, width: 160, height: 170))
        p.addEllipse(in: CGRect(x: 2200, y: 1152, width: 155, height: 128))
        p.addEllipse(in: CGRect(x: 2065, y: 1280, width: 140, height: 120))
        p.addEllipse(in: CGRect(x: 1925, y: 1310, width: 145, height: 140))
        p.addEllipse(in: CGRect(x: 1640, y: 1340, width: 160, height: 110))
        p.addEllipse(in: CGRect(x: 1645, y: 1590, width: 190, height: 200))
        return p
    }()
    private static let orangeSwirl: Path = {
        var p = Path(); p.move(to: CGPoint(x: 1738, y: 1228)); p.addCurve(to: CGPoint(x: 1808, y: 1218), control1: CGPoint(x: 1754, y: 1206), control2: CGPoint(x: 1790, y: 1213)); p.addCurve(to: CGPoint(x: 1742, y: 1258), control1: CGPoint(x: 1797, y: 1244), control2: CGPoint(x: 1766, y: 1264)); p.closeSubpath(); return p
    }()
    private static let pinkPlanet = ellipse(2150, 1180, 48, 52)
    private static let pinkHighlight = ellipse(2134, 1158, 24, 13)
    private static let amberPlanet = ellipse(2280, 1210, 45, 37)
    private static let amberBands: Path = {
        var p = Path(); p.move(to: CGPoint(x: 2238, y: 1195)); p.addQuadCurve(to: CGPoint(x: 2322, y: 1195), control: CGPoint(x: 2280, y: 1183)); p.move(to: CGPoint(x: 2235, y: 1210)); p.addQuadCurve(to: CGPoint(x: 2325, y: 1210), control: CGPoint(x: 2280, y: 1200)); p.move(to: CGPoint(x: 2242, y: 1226)); p.addQuadCurve(to: CGPoint(x: 2318, y: 1226), control: CGPoint(x: 2280, y: 1237)); return p
    }()
    private static let bluePlanet = ellipse(2135, 1320, 37, 32)
    private static let blueBands: Path = {
        var p = Path(); p.move(to: CGPoint(x: 2104, y: 1310)); p.addQuadCurve(to: CGPoint(x: 2167, y: 1310), control: CGPoint(x: 2135, y: 1297)); p.move(to: CGPoint(x: 2102, y: 1323)); p.addQuadCurve(to: CGPoint(x: 2168, y: 1323), control: CGPoint(x: 2134, y: 1334)); return p
    }()
    private static let redPlanet = ellipse(1995, 1380, 47, 42)
    private static let redSwirl: Path = {
        var p = Path(); p.move(to: CGPoint(x: 1962, y: 1363)); p.addCurve(to: CGPoint(x: 2020, y: 1365), control1: CGPoint(x: 1978, y: 1348), control2: CGPoint(x: 2011, y: 1348)); p.addCurve(to: CGPoint(x: 1964, y: 1393), control1: CGPoint(x: 2010, y: 1381), control2: CGPoint(x: 1979, y: 1388)); p.closeSubpath(); return p
    }()
    private static let saturnRing = ellipse(1720, 1410, 64, 18)
    private static let saturnPlanet = ellipse(1720, 1410, 35, 29)
    private static let saturnEquator = ellipse(1720, 1410, 32, 6)
    private static let carouselPetals: [Path] = {
        (0..<8).map { index in
            let center = CGPoint(x: 1740, y: 1690)
            let angle = CGFloat(index) * .pi / 4
            var p = CGMutablePath()
            p.move(to: center)
            p.addArc(center: center, radius: 82, startAngle: angle, endAngle: angle + .pi / 4, clockwise: false)
            p.closeSubpath()
            return Path(p)
        }
    }()
    private static let carouselHub = ellipse(1740, 1690, 13, 13)
    private static let carouselSpokes: Path = {
        var p = Path()
        for index in 0..<8 {
            let angle = CGFloat(index) * .pi / 4
            p.move(to: CGPoint(x: 1740 + cos(angle) * 13, y: 1690 + sin(angle) * 13))
            p.addLine(to: CGPoint(x: 1740 + cos(angle) * 78, y: 1690 + sin(angle) * 78))
        }
        return p
    }()
    private static let carouselLegs: Path = {
        var p = Path(); p.move(to: CGPoint(x: 1740, y: 1690)); p.addLine(to: CGPoint(x: 1680, y: 1790)); p.move(to: CGPoint(x: 1740, y: 1690)); p.addLine(to: CGPoint(x: 1800, y: 1790)); return p
    }()
}

private extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255, opacity: 1)
    }
}
