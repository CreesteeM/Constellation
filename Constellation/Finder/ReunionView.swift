import SwiftUI

/// A single burst settles into the two stars' colours. No timer keeps running after the reveal.
struct ReunionView: View {
    let color: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var expanded = false

    var body: some View {
        VStack(spacing: 16) {
            ZStack {
                Circle()
                    .fill(RadialGradient(colors: [color.opacity(0.35), .clear], center: .center,
                                         startRadius: 0, endRadius: 100))
                ForEach(0..<2, id: \.self) { i in
                    Circle()
                        .stroke(i == 0 ? Nibiru.pink : color, lineWidth: 1.5)
                        .scaleEffect(expanded ? 1.16 : 0.34)
                        .opacity(expanded ? 0 : 0.8)
                        .animation(reduceMotion ? nil : .easeOut(duration: 1.1).delay(0.16 * Double(i)), value: expanded)
                }
                ForEach(0..<18, id: \.self) { i in
                    let angle = Double(i) * .pi / 9
                    let radius = expanded ? Double(78 + (i * 13) % 46) : 18
                    Image(systemName: i.isMultiple(of: 3) ? "sparkle" : "circle.fill")
                        .font(.system(size: i.isMultiple(of: 3) ? 13 : 4))
                        .foregroundStyle(i.isMultiple(of: 2) ? Nibiru.pink : color)
                        .rotationEffect(.degrees(expanded ? 90 : 0))
                        .opacity(expanded ? 0.72 : 0)
                        .offset(x: cos(angle) * radius, y: sin(angle) * radius)
                        .animation(reduceMotion ? nil : .spring(duration: 0.95, bounce: 0.19)
                            .delay(0.045 * Double(i % 4)), value: expanded)
                }
                Image(systemName: "sparkles")
                    .font(.system(size: 88, weight: .medium))
                    .foregroundStyle(LinearGradient(colors: [.white, Nibiru.pink], startPoint: .top, endPoint: .bottom))
                    .shadow(color: Nibiru.pink.opacity(0.8), radius: 21)
                    .scaleEffect(expanded ? 1 : 0.45)
                    .animation(reduceMotion ? nil : .spring(duration: 0.66, bounce: 0.35), value: expanded)
            }
            .frame(width: 212, height: 212)
            .accessibilityHidden(true)
            Text("V-ați regăsit!")
                .nibiruDisplay(36)
                .lineLimit(1).minimumScaleFactor(0.75)
                .foregroundStyle(Nibiru.pinkText)
                .offset(y: expanded ? 0 : 10)
                .opacity(expanded ? 1 : 0)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.32).delay(0.12), value: expanded)
        }
        .onAppear { expanded = true }
    }
}
