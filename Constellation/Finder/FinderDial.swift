import SwiftUI

/// The needle follows the bearing. The outer arc fills in the final 30 metres.
struct FinderDial: View {
    let azimuth: Float
    let distance: Float?
    let color: Color
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var heading: Double?

    static func heading(from current: Double, toward bearing: Double) -> Double {
        current + atan2(sin(bearing - current), cos(bearing - current))
    }

    var body: some View {
        let progress = min(1, max(0, 1 - CGFloat(distance ?? 30) / 30))
        ZStack {
            Circle().fill(.black.opacity(0.15))
                .overlay { Circle().stroke(color.opacity(0.22), lineWidth: 1) }
            Circle()
                .trim(from: 0, to: progress)
                .stroke(AngularGradient(colors: [color.opacity(0.38), color, .white], center: .center),
                        style: StrokeStyle(lineWidth: 3, lineCap: .round))
                .rotationEffect(.degrees(-90))
                .shadow(color: color.opacity(0.65), radius: 5)
                .animation(reduceMotion ? nil : .smooth(duration: 0.42), value: progress)
            Canvas { context, size in
                let radius = size.width / 2 - 9
                context.translateBy(x: size.width / 2, y: size.height / 2)
                for index in 0..<48 {
                    let major = index.isMultiple(of: 4)
                    let tick = CGRect(x: -0.75, y: -radius, width: 1.5, height: major ? 9 : 4)
                    context.fill(Path(roundedRect: tick, cornerRadius: 0.75),
                                 with: .color(.white.opacity(major ? 0.55 : 0.17)))
                    context.rotate(by: .degrees(7.5))
                }
            }
            ZStack {
                Image(systemName: "location.north.fill")
                    .resizable().scaledToFit().padding(49)
                    .foregroundStyle(LinearGradient(colors: [.white, color], startPoint: .top, endPoint: .bottom))
                    .shadow(color: color.opacity(0.82), radius: 17)
                Circle().fill(.white).frame(width: 8, height: 8)
                    .shadow(color: color, radius: 6)
                    .frame(maxHeight: .infinity, alignment: .top).offset(y: -4)
            }
            .rotationEffect(.radians(heading ?? Double(azimuth)))
        }
        .aspectRatio(1, contentMode: .fit)
        .onChange(of: azimuth) { old, new in
            let next = Self.heading(from: heading ?? Double(old), toward: Double(new))
            withAnimation(reduceMotion ? nil : .smooth(duration: 0.22)) { heading = next }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel("Direcția către prieten")
        .accessibilityValue(Text("\(Int((Double(azimuth) * 180 / .pi).rounded())) grade"))
    }
}
