import SwiftUI

/// Recap card (SPEC F9): rendered to a 1080×1920 PNG with ImageRenderer, shared offline.
struct RecapSheet: View {
    @Environment(ConstellationStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var image: Image?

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
            RecapCard(snapshot: .init(store))
                .frame(width: 360, height: 640)
                .scaleEffect(0.8)
                .frame(width: 360 * 0.8, height: 640 * 0.8)
                .clipShape(.rect(cornerRadius: Nibiru.Radius.base))
            if let image {
                ShareLink(item: image, preview: SharePreview("Constelația mea • NIBIRU", image: image)) {
                    Text("Distribuie recap-ul →").frame(maxWidth: .infinity)
                }
                .buttonStyle(.nibiruPink)
            }
        }
        .padding(Nibiru.Space.xl)
        .frame(maxHeight: .infinity)
        .background(Nibiru.bg)
        .presentationDetents([.large])
        .onAppear {
            let r = ImageRenderer(content: RecapCard(snapshot: .init(store)).frame(width: 360, height: 640))
            r.scale = 3
            if let ui = r.uiImage { image = Image(uiImage: ui) }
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

    var body: some View {
        ZStack {
            LinearGradient(colors: [Nibiru.purple.opacity(0.55), .black, Nibiru.pink.opacity(0.45)],
                           startPoint: .top, endPoint: .bottom)
            VStack(alignment: .leading, spacing: 14) {
                NibiruCaption(text: "Constelația ta • NIBIRU")
                Text(snapshot.date.formatted(.dateTime.day().month(.wide).locale(Locale(identifier: "ro_RO"))).uppercased())
                    .font(.system(size: 26, weight: .heavy)).tracking(-0.5)
                constellation.frame(maxHeight: .infinity)
                Grid(alignment: .leading, horizontalSpacing: 18, verticalSpacing: 10) {
                    GridRow { stat("\(snapshot.stars)", snapshot.stars == 1 ? "stea" : "stele"); stat("\(snapshot.reunions)", snapshot.reunions == 1 ? "regăsire" : "regăsiri") }
                    GridRow { stat("\(snapshot.messages)", snapshot.messages == 1 ? "mesaj offline" : "mesaje offline"); stat(MapScreen.meters(snapshot.longest), "cea mai lungă linie") }
                }
                .fixedSize(horizontal: false, vertical: true)
                Text("la NIBIRU nu-ți pierzi niciodată constelația")
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(.white.opacity(0.8))
                    .fixedSize(horizontal: false, vertical: true)
                Text("Constellation").font(.system(size: 10, weight: .bold)).foregroundStyle(.white.opacity(0.4))
            }
            .padding(24)
        }
        .foregroundStyle(.white)
    }

    private var constellation: some View {
        Canvas { ctx, size in
            // Fixed positions keep the preview and exported image identical.
            for index in 0..<40 {
                let x = CGFloat((index * 73 + 19) % 997) / 997 * size.width
                let y = CGFloat((index * 137 + 53) % 991) / 991 * size.height
                let diameter = CGFloat(index % 3 + 2) / 2
                ctx.fill(Path(ellipseIn: CGRect(x: x, y: y, width: diameter, height: diameter)),
                         with: .color(.white.opacity(0.18)))
            }
            let pts = snapshot.points.map(\.0)
            guard !pts.isEmpty else { return }
            let xs = pts.map(\.x), ys = pts.map(\.y)
            let box = CGRect(x: xs.min()!, y: ys.min()!, width: xs.max()! - xs.min()!, height: ys.max()! - ys.min()!)
            let s = max(0, min((size.width - 60) / max(40, box.width), (size.height - 60) / max(40, box.height)))
            func map(_ p: CGPoint) -> CGPoint {
                CGPoint(x: size.width / 2 + (p.x - box.midX) * s, y: size.height / 2 + (p.y - box.midY) * s)
            }
            for (a, b) in MapScreen.minimumSpanningTree(pts) {
                var path = Path(); path.move(to: map(pts[a])); path.addLine(to: map(pts[b]))
                ctx.stroke(path, with: .linearGradient(Gradient(colors: [Nibiru.pink, .white]), startPoint: map(pts[a]), endPoint: map(pts[b])), lineWidth: 2)
            }
            for (p, c) in snapshot.points {
                let q = map(p)
                ctx.fill(Path(ellipseIn: CGRect(x: q.x - 16, y: q.y - 16, width: 32, height: 32)), with: .color(Nibiru.star(c).opacity(0.3)))
                ctx.fill(Path(ellipseIn: CGRect(x: q.x - 7, y: q.y - 7, width: 14, height: 14)), with: .color(Nibiru.star(c)))
            }
        }
    }

    private func stat(_ value: String, _ label: String) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            Text(value).font(Nibiru.number(30))
            Text(label).font(.system(size: 12, weight: .semibold)).foregroundStyle(.white.opacity(0.7))
        }
    }
}
