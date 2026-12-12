import SwiftUI

/// Our own simplified NIBIRU schematic (no official map asset without permission, SPEC §12).
/// Drawn muted (~0.55) so stars and lines stay the content.
enum SiteMapDrawing {
    static func draw(in ctx: inout GraphicsContext, t: MapTransform) {
        let W = SiteMap.size.width, H = SiteMap.size.height
        func rect(_ x0: CGFloat, _ y0: CGFloat, _ x1: CGFloat, _ y1: CGFloat) -> Path {
            let a = t.screen(CGPoint(x: x0, y: y0)), b = t.screen(CGPoint(x: x1, y: y1))
            return Path(CGRect(x: a.x, y: a.y, width: b.x - a.x, height: b.y - a.y))
        }
        func line(_ pts: [CGPoint]) -> Path {
            var p = Path(); p.addLines(pts.map(t.screen)); return p
        }

        var layer = ctx
        layer.opacity = 0.55
        layer.fill(rect(0, 0, SiteMap.beachX, H), with: .color(Nibiru.surface))
        layer.fill(rect(SiteMap.beachX, 0, SiteMap.shoreX, H), with: .color(Color(hex: 0x1C1814)))
        layer.fill(rect(SiteMap.shoreX, 0, W, H), with: .color(Color(hex: 0x081320)))
        for i in 0 ..< 9 {
            let y = CGFloat(i) * 140 + 60
            layer.stroke(line([CGPoint(x: SiteMap.shoreX + 30, y: y), CGPoint(x: W - 30, y: y + 20)]),
                         with: .color(Color(hex: 0x1E3A5F)), lineWidth: 1)
        }

        // Walkways and the Promenadă.
        let walk = Color(hex: 0x2A2A2A)
        let k = t.k
        for path in [
            [CGPoint(x: 170, y: 250), CGPoint(x: 440, y: 300), CGPoint(x: SiteMap.promenadeX, y: 330)],
            [CGPoint(x: 190, y: 1050), CGPoint(x: 360, y: 790), CGPoint(x: SiteMap.promenadeX, y: 760)],
            [CGPoint(x: 440, y: 300), CGPoint(x: 520, y: 500), CGPoint(x: 620, y: 640), CGPoint(x: 500, y: 930), CGPoint(x: 600, y: 1040)],
            [CGPoint(x: 250, y: 640), CGPoint(x: 520, y: 500)],
        ] {
            layer.stroke(line(path), with: .color(walk), style: StrokeStyle(lineWidth: 16 * k, lineCap: .round, lineJoin: .round))
        }
        let prom = line([CGPoint(x: SiteMap.promenadeX, y: 120), CGPoint(x: SiteMap.promenadeX, y: 1110)])
        layer.stroke(prom, with: .color(Color(hex: 0x333333)), style: StrokeStyle(lineWidth: 26 * k, lineCap: .round))
        layer.stroke(prom, with: .color(Nibiru.pink.opacity(0.5)), style: StrokeStyle(lineWidth: 1, dash: [4, 6]))

        for poi in SiteMap.pois {
            let c = t.screen(poi.at)
            switch poi.kind {
            case .stage:
                let r = CGRect(x: c.x - 70 * k, y: c.y - 40 * k, width: 140 * k, height: 80 * k)
                let shape = Path(roundedRect: r, cornerRadius: 18 * k)
                layer.fill(shape, with: .color(Nibiru.pink.opacity(0.10)))
                layer.stroke(shape, with: .color(Nibiru.pinkBorder.opacity(0.9)), lineWidth: 1.5)
            case .wheel:
                let r = 42 * k
                layer.stroke(Path(ellipseIn: CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r)),
                             with: .color(Nibiru.purple), lineWidth: 1.5)
            default:
                break
            }
        }

        // Labels at full opacity, screen-sized.
        for poi in SiteMap.pois {
            let c = t.screen(poi.at)
            switch poi.kind {
            case .stage:
                ctx.draw(Text(poi.name.uppercased()).font(.system(size: 11, weight: .heavy)).tracking(0.5)
                    .foregroundStyle(Nibiru.pinkText.opacity(0.85)), at: c)
            case .wheel:
                ctx.draw(Text(poi.name.uppercased()).font(.system(size: 9, weight: .bold))
                    .foregroundStyle(Nibiru.purple.opacity(0.85)), at: CGPoint(x: c.x, y: c.y + 42 * k + 10))
            default:
                let icon = switch poi.kind {
                case .bar: "wineglass"
                case .wc: "toilet"
                case .entrance: "door.left.hand.open"
                case .medical: "cross.case"
                default: "circle"
                }
                ctx.draw(Text(Image(systemName: icon)).font(.system(size: 13)).foregroundStyle(Nibiru.textMuted), at: c)
                ctx.draw(Text(poi.name).font(.system(size: 9, weight: .semibold)).foregroundStyle(Nibiru.textMuted.opacity(0.8)),
                         at: CGPoint(x: c.x, y: c.y + 14))
            }
        }
        ctx.draw(Text("PROMENADA").font(.system(size: 9, weight: .heavy)).tracking(2).foregroundStyle(Nibiru.textMuted),
                 at: t.screen(CGPoint(x: SiteMap.promenadeX, y: 1135)))
        ctx.draw(Text("MAREA NEAGRĂ").font(.system(size: 10, weight: .heavy)).tracking(2).foregroundStyle(Color(hex: 0x3C6E9E)),
                 at: t.screen(CGPoint(x: (SiteMap.shoreX + W) / 2, y: H / 2)))
    }
}
