import SwiftUI

/// Final approach (SPEC F4 / §7.4): UWB arrow + distance; falls back to BLE hot/cold.
struct FinderView: View {
    @Environment(ConstellationStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let memberId: UUID

    @State private var pulse = false

    var body: some View {
        let finder = store.finder
        let m = store.members[memberId]
        let color = Nibiru.star(m?.colorIndex ?? 0)
        let d = finder.distance
        let found = (d ?? .infinity) < 1

        ZStack {
            Nibiru.bg.ignoresSafeArea()
            Circle().fill(color).blur(radius: 120).opacity(glowOpacity(d)).frame(width: 420)
                .scaleEffect(pulse ? 1.08 : 0.92)
                .animation(.easeInOut(duration: 1.2).repeatForever(autoreverses: true), value: pulse)

            VStack(spacing: Nibiru.Space.xl) {
                VStack(spacing: 4) {
                    NibiruCaption(text: "Final approach")
                    Text(m?.name ?? "").nibiruDisplay(34)
                }
                .padding(.top, Nibiru.Space.xxl)
                Spacer()

                if found {
                    Text("V-ați regăsit!").nibiruDisplay(40).foregroundStyle(Nibiru.pink)
                    Image(systemName: "sparkles").font(.system(size: 90)).foregroundStyle(Nibiru.pink).symbolEffect(.bounce, options: .repeating)
                } else if let az = finder.azimuth {
                    Image(systemName: "location.north.fill")
                        .font(.system(size: 150))
                        .foregroundStyle(LinearGradient(colors: [.white, color], startPoint: .top, endPoint: .bottom))
                        .rotationEffect(.radians(Double(az)))
                        .animation(.smooth(duration: 0.25), value: az)
                        .shadow(color: color, radius: 24)
                } else {
                    rings(color)
                }

                if let d, !found {
                    Text(String(format: "%.1f m", d).replacingOccurrences(of: ".", with: ","))
                        .font(Nibiru.number(72)).contentTransition(.numericText())
                        .animation(.snappy, value: d)
                }

                VStack(spacing: 8) {
                    Text(m?.proximity.label ?? "").font(.system(size: 17, weight: .semibold))
                    ProximityBar(proximity: m?.proximity ?? .outOfRange).frame(width: 200)
                    Text(found ? "" : statusText(finder.state, hasDirection: finder.azimuth != nil))
                        .font(.system(size: 14)).foregroundStyle(Nibiru.textMuted).multilineTextAlignment(.center)
                }
                Spacer()

                GlassEffectContainer(spacing: Nibiru.Space.m) {
                    HStack(spacing: Nibiru.Space.m) {
                        if NearbyFinder.supportsCameraAssist {
                            Button { store.finder.cameraAssist.toggle() } label: {
                                Label("Asistență cameră", systemImage: finder.cameraAssist ? "camera.fill" : "camera")
                            }
                            .buttonStyle(GlassPillButtonStyle(selected: finder.cameraAssist))
                        }
                        Button("Gata, l-am găsit") { dismiss() }.buttonStyle(.nibiruPink)
                    }
                }
            }
            .padding(Nibiru.Space.xl)
        }
        .sensoryFeedback(.impact(weight: .heavy), trigger: found) { _, new in new }
        .sensoryFeedback(.impact(weight: .light), trigger: Int(d ?? 0))
        .onAppear {
            pulse = true
            if store.finder.peer != memberId || store.finder.state == .idle { store.startFinding(memberId) }
        }
        .onDisappear { store.stopFinding() }
    }

    private func glowOpacity(_ d: Float?) -> Double {
        guard let d else { return 0.25 }
        return 0.25 + 0.55 * Double(max(0, 1 - d / 10))
    }

    private func rings(_ color: Color) -> some View {
        ZStack {
            ForEach(0 ..< 3, id: \.self) { i in
                Circle().stroke(color.opacity(0.6 - Double(i) * 0.15), lineWidth: 2)
                    .frame(width: CGFloat(80 + i * 60))
                    .scaleEffect(pulse ? 0.85 : 1.05)
                    .animation(.easeInOut(duration: 1.4).repeatForever().delay(Double(i) * 0.2), value: pulse)
            }
        }
        .frame(height: 220)
    }

    private func statusText(_ s: NearbyFinder.State, hasDirection: Bool) -> String {
        switch s {
        case .unsupported: "Telefonul ăsta nu are Ultra Wideband. Urmează indicatorul cald/rece."
        case .denied: "Permite Interacțiunea în apropiere din Setări ca să vezi săgeata."
        case .waiting: "Așteptăm telefonul prietenului… trebuie să aibă aplicația deschisă."
        case .suspended: "Revino în aplicație ca să continui."
        case .lost: "L-ai pierdut din rază — revino la cald/rece."
        case .idle: ""
        case .ranging: hasDirection ? "Urmează săgeata." : "Ține telefonul vertical și rotește-te încet."
        }
    }
}
