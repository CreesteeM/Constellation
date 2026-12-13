import SwiftUI

/// Draw the terrain and its landmarks together. Only camera and label
/// occlusion changes need to rebuild this canvas.
struct TerrainLayer: View, Equatable {
    let camera: MapTransform
    let avoid: [CGRect]
    let overview: Bool

    var body: some View {
        Canvas { ctx, canvasSize in
            let t = camera
            var terrain = ctx
            SiteTerrain.draw(in: &terrain, origin: t.screen(.zero), k: t.k)
            // Stages label first; a label that would overlap another or the glass chrome is skipped.
            var taken = avoid.map { $0.insetBy(dx: -6, dy: -6) }
            let pois = t.visiblePOIs(overview: overview)
            if overview { ctx.opacity = 0.52 }
            let radii = pois.map { POIMarkers.draw($0, at: t.screen($0.at), k: t.k, in: &ctx) }
            if overview { return }
            for (poi, r) in zip(pois, radii) {
                let c = t.screen(poi.at)
                taken.append(CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
            }
            for (poi, radius) in zip(pois, radii) {
                let c = t.screen(poi.at)
                let label = ctx.resolve(Text(poi.name.replacingOccurrences(of: "Nibiru", with: "NIBIRU")).font(.system(size: 10, weight: .semibold)).foregroundStyle(Color(hex: 0x1A1020)))
                let size = label.measure(in: canvasSize)
                let at = CGPoint(x: c.x, y: c.y + radius + 5 + size.height / 2)
                let box = CGRect(x: at.x - size.width / 2, y: at.y - size.height / 2, width: size.width, height: size.height)
                    .insetBy(dx: -5, dy: -2)   // white pill keeps labels legible on the light map
                if taken.contains(where: { $0.intersects(box) }) { continue }
                taken.append(box)
                ctx.fill(Path(roundedRect: box, cornerRadius: box.height / 2), with: .color(.white.opacity(0.88)))
                ctx.draw(label, at: at)
            }
        }
    }
}
