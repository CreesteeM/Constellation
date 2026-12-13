import SwiftUI

/// Recap card (SPEC F9): rendered to a 1080×1920 PNG with ImageRenderer, shared offline.
struct RecapSheet: View {
    @Environment(ConstellationStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var image: Image?
    @State private var snapshot: RecapCard.Snapshot?

    var body: some View {
        VStack(spacing: Nibiru.Space.l) {
            HStack {
                NibiruCaption(text: "Recap-ul serii")
                Spacer()
                Button("Închide", systemImage: "xmark") { dismiss() }
                    .labelStyle(.iconOnly).font(.system(size: 14, weight: .bold))
                    .frame(width: 40, height: 40).glassEffect(.regular.interactive(), in: .circle)
                    .accessibilityLabel("Închide recap-ul")
            }
            if let snapshot {
                RecapPreview(snapshot: snapshot)
            } else {
                Spacer()
            }
            if let image {
                ShareLink(item: image, preview: SharePreview("Constelația mea • NIBIRU", image: image)) {
                    Text("Distribuie recap-ul →").frame(maxWidth: .infinity)
                }
                .buttonStyle(.nibiruPink)
            }
        }
        .padding(Nibiru.Space.xl)
        .frame(maxHeight: .infinity)
        .background(StarfieldBackground(starCount: 36))
        .presentationDetents([.large])
        .onAppear {
            guard snapshot == nil else { return }
            let captured = RecapCard.Snapshot(store)
            snapshot = captured
            if let ui = RecapCard.renderer(for: captured).uiImage { image = Image(uiImage: ui) }
        }
    }
}

struct RecapCard: View {
    struct Snapshot {
        var points: [(CGPoint, Int)] = []
        var stars = 0, reunions = 0, messages = 0, longest = 0.0
        var date = Date.now

        @MainActor init(_ store: ConstellationStore) {
            if let f = store.myFix, let me = store.me { points.append((SiteMap.point(f), me.colorIndex)) }
            for m in store.sortedMembers { if let f = m.fix { points.append((SiteMap.point(f), m.colorIndex)) } }
            stars = store.members.count + 1
            reunions = store.recap.reunions
            messages = store.recap.offlineMessages
            longest = store.recap.longestLineMeters
        }
    }

    let snapshot: Snapshot
    var progress: Double = 1

    var body: some View {
        ZStack {
            LinearGradient(colors: [Color(hex: 0x4C346B), Color(hex: 0x100C20), Color(hex: 0x160D20), Color(hex: 0x5E2749)],
                           startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Nibiru.purple.opacity(0.24), .clear], center: .topTrailing, startRadius: 0, endRadius: 285)
            RadialGradient(colors: [Nibiru.pink.opacity(0.18), .clear], center: .bottomLeading, startRadius: 0, endRadius: 260)
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    NibiruCaption(text: "Constelația ta • NIBIRU")
                    Spacer()
                    Image(systemName: "sparkles").foregroundStyle(Nibiru.pink).accessibilityHidden(true)
                }
                Text(snapshot.date.formatted(.dateTime.day().month(.wide).locale(Locale(identifier: "ro_RO"))).uppercased())
                    .font(.system(size: 26, weight: .heavy)).tracking(-0.5)
                RecapConstellation(points: snapshot.points, progress: progress).frame(maxHeight: .infinity)
                Divider().overlay(.white.opacity(0.16))
                Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 10) {
                    GridRow { stat("\(snapshot.stars)", snapshot.stars == 1 ? "stea" : "stele"); stat("\(snapshot.reunions)", snapshot.reunions == 1 ? "regăsire" : "regăsiri") }
                    GridRow { stat("\(snapshot.messages)", snapshot.messages == 1 ? "mesaj offline" : "mesaje offline"); stat(MapScreen.meters(snapshot.longest), "cea mai lungă linie") }
                }
                .fixedSize(horizontal: false, vertical: true)
                Text("la NIBIRU nu-ți pierzi niciodată constelația")
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(.white.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
                Text("Constellation").font(.system(size: 11, weight: .bold)).foregroundStyle(.white.opacity(0.65))
            }
            .padding(24)
        }
        .foregroundStyle(.white)
    }

    /// Export the final frame independently of the preview animation and the device's screen scale.
    static func renderer(for snapshot: Snapshot) -> ImageRenderer<some View> {
        let renderer = ImageRenderer(content: RecapCard(snapshot: snapshot).frame(width: 360, height: 640))
        renderer.scale = 3
        return renderer
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value).font(Nibiru.number(30)).lineLimit(1).minimumScaleFactor(0.7)
            Text(label).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.7))
        }.frame(maxWidth: .infinity, alignment: .leading)
    }
}
