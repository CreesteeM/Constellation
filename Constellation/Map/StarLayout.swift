import Foundation

/// Coordinates stay in map space while the camera pans or zooms.
struct StarMotion {
    let start: CGPoint?
    let date: Date
    let duration: TimeInterval

    func progress(at time: Date) -> Double {
        let fraction = min(1, max(0, time.timeIntervalSince(date) / duration))
        return fraction * fraction * (3 - 2 * fraction)
    }

    func point(toward end: CGPoint, at time: Date) -> CGPoint {
        guard let start else { return end }
        let u = progress(at: time)
        return CGPoint(x: start.x + (end.x - start.x) * u, y: start.y + (end.y - start.y) * u)
    }
}

/// Give stars priority over nameplates. At very high density the friends list still has all details.
struct StarLayout {
    let bounds: CGRect
    var occupied: [CGRect]

    mutating func placeLabel(near point: CGPoint, width: CGFloat) -> CGRect? {
        guard bounds.contains(point), width <= bounds.width else { return nil }
        let x = min(max(point.x - width / 2, bounds.minX), bounds.maxX - width)
        let choices = [
            CGPoint(x: x, y: point.y + 18),
            CGPoint(x: x, y: point.y - 40),
            CGPoint(x: x - width * 0.4, y: point.y + 18),
            CGPoint(x: x + width * 0.4, y: point.y + 18),
            CGPoint(x: point.x + 19, y: point.y - 11),
            CGPoint(x: point.x - 19 - width, y: point.y - 11)
        ]
        for origin in choices {
            let rect = CGRect(origin: origin, size: CGSize(width: width, height: 22))
            guard bounds.contains(rect), !occupied.contains(where: rect.intersects) else { continue }
            occupied.append(rect.insetBy(dx: -3, dy: -3))
            return rect
        }
        return nil
    }
}
