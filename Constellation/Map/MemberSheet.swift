import SwiftUI

/// Tap on a star (SPEC F2): name, distance, fix age, source, BLE proximity, actions.
struct MemberSheet: View {
    @Environment(ConstellationStore.self) private var store
    let member: Member
    let onFind: () -> Void
    let onMessage: () -> Void

    var body: some View {
        let m = store.members[member.id] ?? member
        VStack(alignment: .leading, spacing: Nibiru.Space.l) {
            HStack(spacing: Nibiru.Space.m) {
                StarBadge(initial: m.name, colorIndex: m.colorIndex)
                Text(m.name).nibiruDisplay(28)
                Spacer()
                if let b = m.fix?.battery {
                    Label("\(Int(b * 100))%", systemImage: b < 0.2 ? "battery.25" : "battery.75")
                        .font(Nibiru.number(14, weight: .medium)).foregroundStyle(Nibiru.textMuted)
                }
            }
            HStack(spacing: Nibiru.Space.m) {
                stat("Distanță", store.distance(to: m).map(MapScreen.meters) ?? "—")
                stat("Poziție", m.fix?.timestamp.ageText() ?? "—")
                stat("Sursă", source(m))
            }
            VStack(alignment: .leading, spacing: 8) {
                NibiruCaption(text: "Bluetooth")
                ProximityBar(proximity: m.proximity)
                Text(m.proximity.label).font(.system(size: 15, weight: .semibold))
            }
            GlassEffectContainer(spacing: Nibiru.Space.m) {
                HStack(spacing: Nibiru.Space.m) {
                    Button("Trimite mesaj", systemImage: "message.fill", action: onMessage).buttonStyle(.nibiruGlass)
                    Button("Găsește-l", systemImage: "location.north.fill", action: onFind).buttonStyle(.nibiruPink)
                }
            }
        }
        .padding(Nibiru.Space.xl)
        .presentationDetents([.medium])
        .presentationBackground(Nibiru.surface)
    }

    private func source(_ m: Member) -> String {
        switch m.source {
        case .direct: "directă"
        case .relayed: "prin \(m.hops) \(m.hops == 1 ? "telefon" : "telefoane")"
        case .none: "doar BLE"
        }
    }

    private func stat(_ title: String, _ value: String) -> some View {
        VStack(alignment: .leading, spacing: 4) {
            NibiruCaption(text: title)
            Text(value).font(Nibiru.number(18)).lineLimit(1).minimumScaleFactor(0.7)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(Nibiru.Space.m)
        .background(Nibiru.card, in: .rect(cornerRadius: Nibiru.Radius.sm))
    }
}

/// 4-segment hot/cold bar.
struct ProximityBar: View {
    let proximity: Proximity
    var body: some View {
        HStack(spacing: 4) {
            ForEach(0 ..< 4, id: \.self) { i in
                Capsule().fill(i < proximity.level ? Nibiru.pink : Nibiru.separator).frame(height: 8)
            }
        }
        .animation(.snappy, value: proximity)
    }
}
