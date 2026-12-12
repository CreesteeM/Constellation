import SwiftUI
import CoreGraphics

enum SiteTerrain {
    /// Whole venue in site px (0...3840 x 0...2016). `point` maps site px -> screen; `k` = screen pt per site px (~0.13 zoomed out .. ~2 zoomed in).
    static func draw(in ctx: inout GraphicsContext, size: CGSize, k: CGFloat, point: (CGFloat, CGFloat) -> CGPoint) {
        let origin = point(0, 0)
        ctx.concatenate(CGAffineTransform(a: k, b: 0, c: 0, d: k, tx: origin.x, ty: origin.y))

        let bounds = Path(CGRect(x: 0, y: 0, width: 3840, height: 2016))
        ctx.fill(bounds, with: .color(Color(hex: 0x2A2620)))
        ctx.fill(SiteTerrainData.waterPath, with: .color(Color(hex: 0x102B3B)))
        ctx.fill(SiteTerrainData.greenPath, with: .color(Color(hex: 0x14261E)))
        ctx.fill(SiteTerrainData.pathPath, with: .color(Color(hex: 0x3A3630)))
        ctx.fill(SiteTerrainData.asphaltPath, with: .color(Color(hex: 0x1A1D24)))
        ctx.fill(SiteTerrainData.treesPath, with: .color(Color(hex: 0x0F2A1C)))
        ctx.fill(SiteTerrainData.roofPath, with: .color(Color(hex: 0x2B2233)))
        ctx.fill(SiteTerrainData.violetPath, with: .color(Color(hex: 0x7B3FA0).opacity(0.7)))
        ctx.fill(SiteTerrainData.pinkPath, with: .color(Color(hex: 0xFF7AC8).opacity(0.55)))
        ctx.stroke(SiteTerrainData.treesPath, with: .color(Color(hex: 0x1E4A2E).opacity(0.72)), lineWidth: 0.8)

        if k >= 0.25 {
            ctx.stroke(SiteTerrainData.wavePath, with: .color(Color(hex: 0x78BDD0).opacity(0.35)), lineWidth: 2.2)
            ctx.stroke(SiteTerrainData.railGuidePath, with: .color(Color(hex: 0xA8A9A3)), lineWidth: 2.0)
            ctx.stroke(SiteTerrainData.pathPath, with: .color(Color(hex: 0xD6C7AB).opacity(0.25)), lineWidth: 1.15)
        }
        drawLabels(in: &ctx, inverseScale: 1 / max(k, 0.001))
        _ = size
    }

    private static func drawLabels(in ctx: inout GraphicsContext, inverseScale: CGFloat) {
        let labels: [(String, CGFloat, CGFloat, Bool)] = [
            ("CAMPING", 1845, 76, false),
            ("PARCARE", 285, 258, false),
            ("STAȚIE AUTOBUZ", 1010, 250, false),
            ("HELIPORT", 800, 438, false),
            ("COSTINEȘTI", 2260, 1970, false),
            ("STR. HENRI COANDĂ", 3190, 1936, false),
            ("STR. EMIL COSTINESCU", 3570, 1440, true),
            ("MAREA NEAGRĂ", 3768, 1510, true),
            ("CALEA FERATĂ COSTINEȘTI – CONSTANȚA", 1392, 1340, true),
            ("GARA COSTINEȘTI", 1250, 1982, false),
            ("DN 39", 77, 1040, true)
        ]
        for (title, x, y, vertical) in labels {
            let text = Text(title)
                .font(.system(size: 9.5 * inverseScale, weight: .semibold, design: .rounded))
                .tracking(0.7 * inverseScale)
                .foregroundColor(Color(hex: 0xD6C7AB).opacity(0.74))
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
}

private extension Color {
    init(hex: UInt32) {
        self.init(.sRGB, red: Double((hex >> 16) & 0xFF) / 255, green: Double((hex >> 8) & 0xFF) / 255, blue: Double(hex & 0xFF) / 255, opacity: 1)
    }
}
