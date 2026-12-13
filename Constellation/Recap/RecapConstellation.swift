import SwiftUI

struct RecapConstellation: View, Animatable {
    let points: [(CGPoint, Int)]
    var progress: Double
    var animatableData: Double {
        get { progress }
        set { progress = newValue }
    }

    var body: some View {
        Canvas { ctx, size in
            for index in 0..<62 {
                let x = CGFloat((index * 73 + 19) % 997) / 997 * size.width
                let y = CGFloat((index * 137 + 53) % 991) / 991 * size.height
                let diameter = CGFloat(index % 4 + 2) / 2
                ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: diameter, height: diameter)),
                         with: .color(.white.opacity(index.isMultiple(of: 9) ? 0.52 : 0.23)))
            }
            guard !points.isEmpty else { return }
            let positions = points.map(\.0)
            let xs = positions.map(\.x), ys = positions.map(\.y)
            let box = CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
            let scale = max(0, min((size.width - 66) / max(40, box.width), (size.height - 66) / max(40, box.height)))
            let projected = positions.map { p in
                CGPoint(x: size.width / 2 + (p.x - box.midX) * scale, y: size.height / 2 + (p.y - box.midY) * scale)
            }
            let centers = Self.spacedCenters(projected, in: size)
            let edges = MapScreen.minimumSpanningTree(positions)
            var reveals = [Double](repeating: 1, count: points.count)
            for (index, edge) in edges.enumerated() {
                let (a, b) = edge
                let amount = min(1, max(0, progress * Double(edges.count) - Double(index)))
                reveals[b] = amount
                guard amount > 0 else { continue }
                let start = centers[a], end = centers[b]
                var path = Path()
                path.move(to: start)
                path.addLine(to: CGPoint(x: start.x + (end.x - start.x) * amount,
                                         y: start.y + (end.y - start.y) * amount))
                let gradient = Gradient(colors: [Nibiru.star(points[a].1), .white, Nibiru.star(points[b].1)])
                ctx.stroke(path, with: .linearGradient(gradient, startPoint: start, endPoint: end), lineWidth: 1.8)
            }
            for (index, center) in centers.enumerated() where reveals[index] > 0 {
                let color = Nibiru.star(points[index].1)
                let radius = (index == 0 ? 11.0 : 8.0) * reveals[index]
                func disc(_ r: Double) -> Path {
                    Path(ellipseIn: CGRect(x: center.x - r, y: center.y - r, width: 2 * r, height: 2 * r))
                }
                ctx.fill(disc(3.2 * radius), with: .radialGradient(Gradient(colors: [color.opacity(0.7), .clear]),
                                                                  center: center, startRadius: 0, endRadius: 3.2 * radius))
                ctx.fill(disc(radius), with: .color(color))
                ctx.fill(disc(radius * 0.36), with: .color(.white.opacity(0.9)))
            }
        }
        .accessibilityHidden(true)
    }

    /// Two friends can share the same coordinates after a reunion. Only offset the illustration.
    static func spacedCenters(_ points: [CGPoint], in size: CGSize) -> [CGPoint] {
        let bounds = CGRect(origin: .zero, size: size).insetBy(dx: 20, dy: 20)
        var result: [CGPoint] = []
        func available(_ point: CGPoint) -> Bool {
            result.allSatisfy { hypot(point.x - $0.x, point.y - $0.y) >= 24 }
        }
        func place(_ point: CGPoint) -> CGPoint {
            if available(point) { return point }
            for ring in 1...3 {
                let radius = CGFloat(ring) * 34
                for step in 0..<(8 * ring) {
                    let angle = CGFloat(step) * .pi / CGFloat(4 * ring)
                    let candidate = CGPoint(x: point.x + radius * cos(angle), y: point.y + radius * sin(angle))
                    if bounds.contains(candidate), available(candidate) { return candidate }
                }
            }
            return point
        }
        for point in points {
            let center = place(point)
            result.append(center)
        }
        return result
    }
}
