import SwiftUI

enum POIMarkers {
    /// Draws the marker for `poi` centred at screen point `c`. `k` = screen points per site pixel (≈0.14 zoomed out … ~2 zoomed in).
    /// Returns the marker's radius in screen points so the caller can place the label just below it.
    @discardableResult
    static func draw(_ poi: SiteMap.POI, at c: CGPoint, k: CGFloat, in ctx: inout GraphicsContext) -> CGFloat {
        let zoom = min(max(k, 0), 2)
        let radius: CGFloat
        let color: Color
        let symbol: String

        switch poi.kind {
        case .stage:
            radius = min(16, 10 + zoom * 3)
            color = Nibiru.pink
            symbol = "music.note"
        case .experience:
            radius = min(12, 7.5 + zoom * 2.25)
            color = Color(hex: 0x8ED6C4)
            symbol = "sparkles"
        case .sport:
            radius = min(12, 7.5 + zoom * 2.25)
            color = Color(hex: 0xF5A524)
            symbol = "figure.basketball"
        case .music:
            radius = min(12, 7.5 + zoom * 2.25)
            color = Color(hex: 0xB48CFF)
            symbol = "music.mic"
        case .entrance:
            radius = min(12, 7.5 + zoom * 2.25)
            color = Color(hex: 0xC7A87A)
            symbol = "door.left.hand.open"
        case .medical:
            radius = min(12, 7.5 + zoom * 2.25)
            color = Color(hex: 0xE5484D)
            symbol = "cross.fill"
        }

        let center = CGRect(x: c.x - radius, y: c.y - radius, width: radius * 2, height: radius * 2)

        if case .stage = poi.kind {
            // Layered translucent discs provide a compact, soft halo without blurring the crisp marker.
            for (spread, opacity) in [(7.0, 0.045), (4.5, 0.075), (2.0, 0.10)] {
                let halo = CGRect(x: c.x - radius - spread, y: c.y - radius - spread,
                                 width: (radius + spread) * 2, height: (radius + spread) * 2)
                ctx.fill(Path(ellipseIn: halo), with: .color(Nibiru.pink.opacity(opacity)))
            }
        }

        ctx.fill(Path(ellipseIn: center), with: .color(color))
        ctx.stroke(Path(ellipseIn: center), with: .color(Color(hex: 0x080B12)), lineWidth: 1)

        var resolved = ctx.resolve(Image(systemName: symbol))
        resolved.shading = .color(.white)
        let symbolRect = CGRect(x: c.x - radius * 0.52, y: c.y - radius * 0.52,
                                width: radius * 1.04, height: radius * 1.04)
        ctx.draw(resolved, in: symbolRect)
        return radius
    }
}
