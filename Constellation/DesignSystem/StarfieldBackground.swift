import SwiftUI

/// Black sky with NIBIRU radial glows (purple top, pink bottom) and twinkling stars.
/// Reduce Motion: no twinkle (SPEC §7.2 motion).
struct StarfieldBackground: View {
    var starCount = 140
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        TimelineView(.animation(paused: reduceMotion)) { timeline in
            let t = timeline.date.timeIntervalSinceReferenceDate
            Canvas { ctx, size in
                // Glows: purple #C1A5FC @42% at top, pink #FFA0D1 @46% at bottom, fading by ~58%.
                let r = max(size.width, size.height)
                ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .radialGradient(
                    Gradient(colors: [Nibiru.purple.opacity(0.42), .clear]),
                    center: CGPoint(x: size.width * 0.5, y: 0), startRadius: 0, endRadius: r * 0.58))
                ctx.fill(Path(CGRect(origin: .zero, size: size)), with: .radialGradient(
                    Gradient(colors: [Nibiru.pink.opacity(0.46), .clear]),
                    center: CGPoint(x: size.width * 0.5, y: size.height), startRadius: 0, endRadius: r * 0.55))

                // Stars: deterministic positions, twinkle opacity 0.15↔1, scale 0.7↔1.
                var seed: UInt64 = 0x9E3779B97F4A7C15
                func rnd() -> Double {
                    seed = seed &* 6364136223846793005 &+ 1442695040888963407
                    return Double(seed >> 11) / Double(1 << 53)
                }
                for _ in 0..<starCount {
                    let x = rnd() * size.width, y = rnd() * size.height
                    let base = 0.6 + rnd() * 1.4, speed = 0.4 + rnd() * 1.2, phase = rnd() * .pi * 2
                    let k = reduceMotion ? 0.7 : 0.5 + 0.5 * sin(t * speed + phase)
                    let s = base * (0.7 + 0.3 * k)
                    ctx.opacity = 0.15 + 0.85 * k
                    ctx.fill(Path(ellipseIn: CGRect(x: x - s / 2, y: y - s / 2, width: s, height: s)), with: .color(.white))
                }
            }
        }
        .background(Nibiru.bg)
        .ignoresSafeArea()
    }
}

#Preview {
    StarfieldBackground()
}
