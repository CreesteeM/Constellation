import SwiftUI

/// Main screen (SPEC F2/§7.4): NIBIRU site schematic, constellation stars + stretching lines,
/// glass controls on top. Demo mode (triple-tap on the group pill): tap the map to move yourself.
struct MapScreen: View {
    @Environment(ConstellationStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var zoom: CGFloat = 1
    @State private var baseZoom: CGFloat = 1
    @State private var offset: CGSize = .zero
    @State private var baseOffset: CGSize = .zero
    @State private var pinchAnchorSitePoint: CGPoint?
    @State private var pinchStartLocation: CGPoint = .zero
    @State private var pinchStartZoom: CGFloat = 1
    @State private var selected: UUID?
    @State private var showMessages = false
    @State private var messageTo: UUID?
    @State private var showInvite = false
    @State private var showRecap = false
    @State private var showAbout = false
    @State private var placingPin = false
    @State private var pinSitePoint: CGPoint?
    @State private var showFriends = false
    @State private var pinLabel = SiteMap.meetingLabels[0]
    @State private var pinInMinutes = 0             // 0 = "acum"
    @State private var finding: UUID?
    @State private var viewSize: CGSize = .zero
    @State private var chrome: [String: CGRect] = [:]   // glass overlays POI labels must not slide under
    @State private var buttonPulse: [String: Int] = [:]

    var body: some View {
        ZStack {
            GeometryReader { geo in mapLayer(geo.size) }
                .ignoresSafeArea()
        }
        .overlay(alignment: .top) { topBar.tracksFrame("top", in: $chrome) }
        .overlay(alignment: .trailing) { if !placingPin { toolbar.tracksFrame("tools", in: $chrome) } }
        .overlay(alignment: .bottom) {
            Group {
                if placingPin {
                    pinBar.transition(.move(edge: .bottom).combined(with: .opacity))
                } else {
                    bottomBar.transition(.move(edge: .bottom).combined(with: .opacity))
                }
            }
            .tracksFrame("bottom", in: $chrome)
        }
        .sheet(item: $selected) { id in
            if let m = store.members[id] {
                MemberSheet(member: m,
                            onFind: { selected = nil; finding = id },
                            onMessage: { selected = nil; messageTo = id; showMessages = true })
            }
        }
        .sheet(isPresented: $showMessages) { MessagesSheet(recipient: $messageTo) }
        .sheet(isPresented: $showInvite) { InviteSheet() }
        .sheet(isPresented: $showRecap) { RecapSheet() }
        .sheet(isPresented: $showAbout) { MapAboutSheet() }
        .sheet(isPresented: $showFriends) {
            FriendsListSheet(onFind: { id in
                showFriends = false
                finding = id
            })
        }
        .overlay {
            if let p = store.pendingProposal {
                ProposalOverlay(point: p).transition(.opacity.combined(with: .scale(scale: 0.94)))
            }
        }
        .animation(.spring(response: 0.42, dampingFraction: 0.82), value: store.pendingProposal)
        .fullScreenCover(item: $finding) { id in FinderView(memberId: id) }
        .onAppear { store.syncLiveActivity(force: true) }
        .onChange(of: store.demoMode) { withAnimation(.snappy) { recenter() } }
    }

    /// Full-screen map; Canvas and star views share one coordinate space.
    private func mapLayer(_ size: CGSize) -> some View {
        let t = MapTransform(view: size, zoom: zoom, offset: offset)
        return ZStack {
            Color(hex: 0x18231E) // fallback; SiteTerrain paints the illustrated surroundings over it
            siteArtwork(t, avoid: Array(chrome.values))
            TimelineView(.animation(minimumInterval: 1 / 20, paused: reduceMotion)) { tl in
                Canvas { ctx, _ in
                    drawConstellation(in: &ctx, t: t, time: tl.date.timeIntervalSinceReferenceDate)
                }
            }
            if let p = store.meetingPoint {
                MeetingPin(label: p.label).position(t.screen(SiteMap.point(lat: p.lat, lon: p.lon)))
            }
            if placingPin, let pinSitePoint {
                MeetingPin(label: pinLabel).position(t.screen(pinSitePoint)).allowsHitTesting(false)
            }
            ForEach(store.sortedMembers) { m in
                if let f = m.fix {
                    memberStar(m, fix: f).position(t.screen(SiteMap.point(f)))
                }
            }
            if let f = store.myFix, SiteMap.contains(f), let me = store.me {
                StarBadge(initial: me.name, colorIndex: me.colorIndex, isMe: true)
                    .allowsHitTesting(false)
                    .position(t.screen(SiteMap.point(f)))
            }
            if placingPin {
                Image(systemName: "plus").font(.system(size: 28, weight: .light)).foregroundStyle(Nibiru.pink)
                    .position(x: size.width / 2, y: size.height / 2)
                    .allowsHitTesting(false)
            }
        }
        .contentShape(.rect)
        .onTapGesture(count: 1, coordinateSpace: .local) { loc in
            if placingPin {
                pinSitePoint = t.site(loc)
                return
            }
            guard store.demoMode else { return }
            let c = SiteMap.coordinate(t.site(loc))
            store.setDemoPosition(c.latitude, c.longitude)
        }
        .gesture(SimultaneousGesture(
            DragGesture(minimumDistance: 4)
                .onChanged { value in
                    guard pinchAnchorSitePoint == nil else { return }
                    offset = CGSize(width: baseOffset.width + value.translation.width,
                                    height: baseOffset.height + value.translation.height)
                }
                .onEnded { _ in
                    if pinchAnchorSitePoint == nil { baseOffset = offset }
                },
            MagnifyGesture()
                .onChanged { value in
                    if pinchAnchorSitePoint == nil {
                        let anchor = CGPoint(x: size.width * value.startAnchor.x,
                                             y: size.height * value.startAnchor.y)
                        pinchStartLocation = anchor
                        pinchStartZoom = zoom
                        pinchAnchorSitePoint = MapTransform(view: size, zoom: zoom, offset: offset).site(anchor)
                    }
                    let nextZoom = min(5, max(0.2, pinchStartZoom * value.magnification))
                    zoom = nextZoom
                    if let anchorSite = pinchAnchorSitePoint {
                        offset = MapTransform.offset(keeping: anchorSite, at: pinchStartLocation,
                                                     view: size, zoom: nextZoom)
                    }
                }
                .onEnded { _ in
                    baseZoom = zoom
                    baseOffset = offset
                    pinchAnchorSitePoint = nil
                }))
        .onAppear { viewSize = size; recenter() }
        .onChange(of: size) { viewSize = size }
    }

    /// Native redraw of the official map (SiteTerrain) with legend locations as markers and labels.
    private func siteArtwork(_ t: MapTransform, avoid: [CGRect]) -> some View {
        Canvas { ctx, canvasSize in
            var terrain = ctx   // SiteTerrain applies its own site→screen transform; keep ctx in screen space
            SiteTerrain.draw(in: &terrain, size: canvasSize, k: t.k) { t.screen(CGPoint(x: $0, y: $1)) }
            // Stages label first; a label that would overlap another or the glass chrome is skipped.
            var taken = avoid.map { $0.insetBy(dx: -6, dy: -6) }
            let pois = SiteMap.pois.sorted(by: { $0.kind == .stage && $1.kind != .stage })
            let radii = pois.map { POIMarkers.draw($0, at: t.screen($0.at), k: t.k, in: &ctx) }
            for (poi, r) in zip(pois, radii) {
                let c = t.screen(poi.at)
                taken.append(CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
            }
            for (poi, radius) in zip(pois, radii) {
                let c = t.screen(poi.at)
                let label = ctx.resolve(Text(poi.name).font(.system(size: 10, weight: .semibold)).foregroundStyle(Color(hex: 0x1A1020)))
                let size = label.measure(in: canvasSize)
                let at = CGPoint(x: c.x, y: c.y + radius + 5 + size.height / 2)
                let box = CGRect(x: at.x - size.width / 2, y: at.y - size.height / 2, width: size.width, height: size.height)
                    .insetBy(dx: -5, dy: -2)   // white pill keeps labels legible on the light map
                if taken.contains(where: { $0.intersects(box) }) { continue }
                taken.append(box)
                ctx.fill(Path(roundedRect: box, cornerRadius: box.height / 2), with: .color(.white.opacity(0.88)))
                ctx.draw(label, at: at)
            }
        }
        .allowsHitTesting(false)
    }

    // MARK: - Stars and lines

    private func memberStar(_ m: Member, fix: Fix) -> some View {
        let stale = Date.now.timeIntervalSince(fix.timestamp) > ConstellationStore.staleAfter
        let meters = store.distance(to: m).map { " • \(Self.meters($0))" } ?? ""
        return StarBadge(initial: m.name, colorIndex: m.colorIndex)
            .overlay(alignment: .top) {
                Text("\(m.name)\(meters) • \(fix.timestamp.ageText())")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(Nibiru.text.opacity(0.85))
                    .padding(.horizontal, 7).padding(.vertical, 3)
                    .background(.black.opacity(0.55), in: .capsule)
                    .fixedSize()
                    .offset(y: 32)
            }
            .opacity(stale ? 0.45 : 1)
            .contentShape(.circle.inset(by: -12))
            .onTapGesture { selected = m.id }
    }

    private func drawConstellation(in ctx: inout GraphicsContext, t: MapTransform, time: Double) {
        var nodes: [(p: CGPoint, fix: Fix)] = []
        if let f = store.myFix, SiteMap.contains(f) { nodes.append((t.screen(SiteMap.point(f)), f)) }
        for m in store.sortedMembers { if let f = m.fix { nodes.append((t.screen(SiteMap.point(f)), f)) } }

        for (a, b) in Self.minimumSpanningTree(nodes.map(\.p)) {
            let na = nodes[a], nb = nodes[b]
            let meters = SiteMap.distance(na.fix, nb.fix)
            let stale = [na.fix, nb.fix].contains { Date.now.timeIntervalSince($0.timestamp) > ConstellationStore.staleAfter }
            let stretched = meters > ConstellationStore.stretchedLineMeters
            let k = min(1, meters / 300)
            var path = Path(); path.move(to: na.p); path.addLine(to: nb.p)
            var opacity = 0.95 - 0.6 * k
            if stretched { opacity *= 0.75 + 0.25 * sin(time * 2) }
            let style = StrokeStyle(lineWidth: 3 - 2 * k, lineCap: .round,
                                    dash: stretched || stale ? [6, 7] : [],
                                    dashPhase: stretched ? -time * 14 : 0)
            ctx.opacity = opacity
            ctx.stroke(path, with: .linearGradient(Gradient(colors: [Nibiru.pink, .white]),
                                                   startPoint: na.p, endPoint: nb.p), style: style)
            ctx.opacity = 1
            let mid = CGPoint(x: (na.p.x + nb.p.x) / 2, y: (na.p.y + nb.p.y) / 2)
            ctx.draw(Text(Self.meters(meters)).font(Nibiru.number(11, weight: .medium)).foregroundStyle(Nibiru.textMuted), at: mid)
        }
    }

    /// Prim's MST, O(n²) — fine below 10 stars.
    static func minimumSpanningTree(_ pts: [CGPoint]) -> [(Int, Int)] {
        guard pts.count > 1 else { return [] }
        var inTree = [true] + Array(repeating: false, count: pts.count - 1)
        var edges: [(Int, Int)] = []
        func d(_ a: Int, _ b: Int) -> CGFloat { hypot(pts[a].x - pts[b].x, pts[a].y - pts[b].y) }
        for _ in 1 ..< pts.count {
            var best: (Int, Int, CGFloat)?
            for i in pts.indices where inTree[i] {
                for j in pts.indices where !inTree[j] {
                    if best == nil || d(i, j) < best!.2 { best = (i, j, d(i, j)) }
                }
            }
            guard let b = best else { break }
            inTree[b.1] = true
            edges.append((b.0, b.1))
        }
        return edges
    }

    static func meters(_ m: Double) -> String {
        m < 1000 ? "\(Int(m.rounded())) m" : String(format: "%.1f km", m / 1000)
    }

    /// Centers on me; with no fix on site, frames the central festival area left of the toolbar.
    private func recenter() {
        guard viewSize != .zero else { return }
        let usable = viewSize.width - (48 + Nibiru.Space.l + Nibiru.Space.s)   // minus the toolbar strip
        var center = CGPoint(x: viewSize.width / 2, y: viewSize.height / 2)
        let target: CGPoint
        if let f = store.myFix, SiteMap.contains(f) {
            target = SiteMap.point(f)
        } else {
            let festivalFocus = CGRect(x: 1100, y: 120, width: 2500, height: 2350)
            target = CGPoint(x: festivalFocus.midX, y: festivalFocus.midY)
            let fitK = min((usable - 2 * Nibiru.Space.xxl) / festivalFocus.width,
                           (viewSize.height - 320) / festivalFocus.height)
            zoom = fitK / MapTransform(view: viewSize, zoom: 1, offset: .zero).k
            baseZoom = zoom
            center.x = usable / 2
        }
        let p = MapTransform(view: viewSize, zoom: zoom, offset: .zero).screen(target)
        offset = CGSize(width: center.x - p.x, height: center.y - p.y)
        baseOffset = offset
    }

    // MARK: - Chrome

    private var topBar: some View {
        VStack(spacing: Nibiru.Space.s) {
            HStack(spacing: Nibiru.Space.s) {
                Image(systemName: "sparkles").foregroundStyle(Nibiru.pink)
                Text(store.group?.name ?? "").font(.system(size: 15, weight: .bold)).lineLimit(1)
                Text("• \(store.inRangeCount) \(store.inRangeCount == 1 ? "stea" : "stele") în rază")
                    .font(.system(size: 13)).foregroundStyle(Nibiru.textMuted)
                if store.demoMode {
                    Text("DEMO").font(.system(size: 10, weight: .heavy)).foregroundStyle(.black)
                        .padding(.horizontal, 6).padding(.vertical, 2).background(Nibiru.pink, in: .capsule)
                }
            }
            .padding(.horizontal, 16).padding(.vertical, 10)
            .glassEffect(.regular, in: .capsule)
            .onTapGesture(count: 3) { store.toggleDemo() }

            if let from = store.incomingFinder {
                Button { finding = from; store.incomingFinder = nil } label: {
                    Label("\(store.name(of: from)) te caută — deschide", systemImage: "location.north.fill")
                        .font(.system(size: 14, weight: .bold)).foregroundStyle(.black)
                        .padding(.horizontal, 16).padding(.vertical, 10)
                        .background(Nibiru.pink, in: .capsule)
                }
            } else if store.myFix.map(SiteMap.contains) != true {
                Text(store.myFix == nil ? "Caut poziția ta…" : "Ești în afara hărții NIBIRU")
                    .font(.system(size: 12, weight: .semibold)).foregroundStyle(Nibiru.textMuted)
                    .padding(.horizontal, 12).padding(.vertical, 6)
                    .background(.black.opacity(0.6), in: .capsule)
            }
        }
        .padding(.top, 4)
    }

    private var toolbar: some View {
        GlassEffectContainer(spacing: 8) {
            VStack(spacing: 8) {
                toolButton("location.fill", label: "Recentrează harta") { withAnimation(.spring(response: 0.48, dampingFraction: 0.78)) { recenter() } }
                toolButton("mappin.and.ellipse", label: "Pune punct de întâlnire") {
                    pinSitePoint = MapTransform(view: viewSize, zoom: zoom, offset: offset)
                        .site(CGPoint(x: viewSize.width / 2, y: viewSize.height / 2))
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) { placingPin = true }
                }
                toolButton("person.2.fill", label: "Prieteni și locații", badge: store.sortedMembers.count) { showFriends = true }
                toolButton("message.fill", label: "Mesaje", badge: store.unread) { messageTo = nil; showMessages = true }
                toolButton("qrcode", label: "Invită prieteni") { showInvite = true }
                Menu {
                    Button("Recap-ul serii", systemImage: "sparkles") { showRecap = true }
                    Button(store.demoMode ? "Oprește modul demo" : "Mod demo", systemImage: "wand.and.stars") { store.toggleDemo() }
                    Button(store.simulatedFriends ? "Oprește prietenii simulați" : "Prieteni simulați",
                           systemImage: "person.2.wave.2") { store.toggleSimulatedFriends() }
                    Button("Despre aplicație", systemImage: "info.circle") { showAbout = true }
                    Button("Ieși din constelație", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) { store.leaveGroup() }
                } label: {
                    Image(systemName: "ellipsis").font(.system(size: 17, weight: .semibold)).frame(width: 48, height: 48)
                }
                .foregroundStyle(Nibiru.text)
                .glassEffect(.regular.interactive(), in: .circle)
            }
        }
        .padding(.trailing, Nibiru.Space.l)
    }

    private func toolButton(_ symbol: String, label: String, badge: Int = 0, action: @escaping () -> Void) -> some View {
        Button {
            buttonPulse[symbol, default: 0] += 1
            withAnimation(.snappy(duration: 0.24), action)
        } label: {
            Image(systemName: symbol).font(.system(size: 17, weight: .semibold))
                .symbolEffect(.bounce, value: buttonPulse[symbol, default: 0])
                .foregroundStyle(Nibiru.text).frame(width: 48, height: 48)
        }
        .accessibilityLabel(label)
        .glassEffect(.regular.interactive(), in: .circle)
        .sensoryFeedback(.selection, trigger: buttonPulse[symbol, default: 0])
        .overlay(alignment: .topTrailing) {
            if badge > 0 {
                Text("\(badge)").font(.system(size: 11, weight: .bold)).foregroundStyle(.black)
                    .padding(4).background(Nibiru.pink, in: .circle)
            }
        }
    }

    private var bottomBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let set = store.nextSet {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        NibiruCaption(text: "Următorul set")
                        Text(set.artist).font(.system(size: 17, weight: .bold))
                        Text("\(set.stage) • \(set.festival)").font(.system(size: 13)).foregroundStyle(Nibiru.textMuted)
                    }
                    Spacer()
                    Text(timerInterval: Date.now ... max(Date.now, set.start), countsDown: true)
                        .font(Nibiru.number(26))
                        .contentTransition(.numericText(countsDown: true))
                        .frame(minWidth: 96, alignment: .trailing)
                }
            }
            if let p = store.meetingPoint {
                let d = store.myFix.map { SiteMap.distance(($0.lat, $0.lon), (p.lat, p.lon)) }
                let when = p.at.map { " • \($0.formatted(date: .omitted, time: .shortened))" } ?? ""
                let coming = store.rsvps.values.filter { $0 }.count
                Label("Întâlnire: \(p.label)\(when)\(d.map { " • \(Self.meters($0))" } ?? "")\(coming > 1 ? " • \(coming) vin" : "")",
                      systemImage: "mappin.circle.fill")
                    .font(.system(size: 13, weight: .semibold)).foregroundStyle(Nibiru.pinkText)
            }
        }
        .padding(.horizontal, 20).padding(.vertical, 14)
        .glassEffect(.regular, in: .rect(cornerRadius: Nibiru.Radius.lg))
        .padding(.horizontal, Nibiru.Space.l)
        .padding(.bottom, 4)
    }

    private var pinBar: some View {
        VStack(spacing: Nibiru.Space.m) {
            NibiruCaption(text: "Atinge harta unde vrei să vă întâlniți")
            ScrollView(.horizontal, showsIndicators: false) {
                GlassEffectContainer(spacing: 6) {
                    HStack(spacing: 6) {
                        ForEach(SiteMap.meetingLabels, id: \.self) { l in
                            GlassChip(title: l, selected: l == pinLabel) { pinLabel = l }
                        }
                    }
                }
            }
            ScrollView(.horizontal, showsIndicators: false) {
                GlassEffectContainer(spacing: 6) {
                    HStack(spacing: 6) {
                        ForEach([0, 15, 30, 60], id: \.self) { m in
                            GlassChip(title: m == 0 ? "Acum" : m < 60 ? "în \(m) min" : "într-o oră",
                                      selected: m == pinInMinutes) { pinInMinutes = m }
                                .fixedSize()
                        }
                    }
                }
            }
            HStack(spacing: Nibiru.Space.m) {
                Button("Renunță") {
                    pinSitePoint = nil
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.84)) { placingPin = false }
                }.buttonStyle(.nibiruGlass)
                Button("Propune") {
                    let c = SiteMap.coordinate(pinSitePoint ?? MapTransform(view: viewSize, zoom: zoom, offset: offset)
                        .site(CGPoint(x: viewSize.width / 2, y: viewSize.height / 2)))
                    store.setMeetingPoint(lat: c.latitude, lon: c.longitude, label: pinLabel,
                                          at: pinInMinutes == 0 ? nil : .now.addingTimeInterval(Double(pinInMinutes) * 60))
                    pinSitePoint = nil
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.84)) { placingPin = false }
                }
                .buttonStyle(.nibiruPink)
            }
        }
        .padding(Nibiru.Space.l)
        .background(Nibiru.card.opacity(0.92), in: .rect(cornerRadius: Nibiru.Radius.lg))
        .padding(.horizontal, Nibiru.Space.l)
    }
}

private struct FriendsListSheet: View {
    @Environment(ConstellationStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    let onFind: (UUID) -> Void

    var body: some View {
        VStack(spacing: Nibiru.Space.l) {
            HStack {
                Text("Prieteni și locații").nibiruDisplay(26)
                Spacer()
                Button("Închide", systemImage: "xmark") { dismiss() }
                    .labelStyle(.iconOnly).accessibilityLabel("Închide lista de prieteni")
            }
            .padding(.top, Nibiru.Space.xl)

            if store.sortedMembers.isEmpty {
                ContentUnavailableView {
                    Label("Niciun prieten încă", systemImage: "person.2")
                } description: {
                    Text("Activează prietenii simulați ca să testezi harta și ghidarea UWB în demo.")
                } actions: {
                    Button("Activează prieteni demo", systemImage: "wand.and.stars") {
                        store.toggleSimulatedFriends()
                    }
                    .buttonStyle(.nibiruPink)
                }
                Spacer()
            } else {
                List(store.sortedMembers) { member in
                    Button { onFind(member.id) } label: {
                        HStack(spacing: Nibiru.Space.m) {
                            StarBadge(initial: member.name, colorIndex: member.colorIndex)
                            VStack(alignment: .leading, spacing: 4) {
                                Text(member.name).font(.system(size: 16, weight: .bold)).foregroundStyle(Nibiru.text)
                                if let fix = member.fix {
                                    let distance = store.distance(to: member).map(MapScreen.meters) ?? "Distanță necunoscută"
                                    Text("\(distance) • \(fix.timestamp.ageText())")
                                        .font(.system(size: 12)).foregroundStyle(Nibiru.textMuted)
                                } else {
                                    Text("Locație în așteptare").font(.system(size: 12)).foregroundStyle(Nibiru.textMuted)
                                }
                            }
                            Spacer()
                            Image(systemName: "location.north.fill").foregroundStyle(Nibiru.pink)
                        }
                        .contentShape(.rect)
                    }
                    .listRowBackground(Nibiru.card)
                    .accessibilityHint("Deschide ghidarea către \(member.name)")
                }
                .scrollContentBackground(.hidden)
                .listStyle(.plain)
                if store.demoMode && !store.simulatedFriends {
                    Button("Adaugă prieteni demo", systemImage: "wand.and.stars") {
                        store.toggleSimulatedFriends()
                    }
                    .buttonStyle(.nibiruGlass)
                }
            }
        }
        .padding(.horizontal, Nibiru.Space.xl)
        .background(StarfieldBackground(starCount: 45))
        .presentationDetents([.medium, .large])
    }
}

/// site point ↔ screen point: screen = viewCenter + offset + (site − siteCenter) · k
struct MapTransform {
    let view: CGSize
    let zoom: CGFloat
    let offset: CGSize

    var k: CGFloat { max(view.width / SiteMap.size.width, view.height / SiteMap.size.height) * zoom }

    func screen(_ p: CGPoint) -> CGPoint {
        CGPoint(x: view.width / 2 + offset.width + (p.x - SiteMap.size.width / 2) * k,
                y: view.height / 2 + offset.height + (p.y - SiteMap.size.height / 2) * k)
    }

    func site(_ s: CGPoint) -> CGPoint {
        CGPoint(x: (s.x - view.width / 2 - offset.width) / k + SiteMap.size.width / 2,
                y: (s.y - view.height / 2 - offset.height) / k + SiteMap.size.height / 2)
    }

    static func offset(keeping sitePoint: CGPoint, at screenPoint: CGPoint,
                       view: CGSize, zoom: CGFloat) -> CGSize {
        let k = max(view.width / SiteMap.size.width, view.height / SiteMap.size.height) * zoom
        return CGSize(
            width: screenPoint.x - view.width / 2 - (sitePoint.x - SiteMap.size.width / 2) * k,
            height: screenPoint.y - view.height / 2 - (sitePoint.y - SiteMap.size.height / 2) * k
        )
    }
}

private extension View {
    /// Records this view's on-screen frame under `key` (cleared when it disappears).
    func tracksFrame(_ key: String, in frames: Binding<[String: CGRect]>) -> some View {
        onGeometryChange(for: CGRect.self) { $0.frame(in: .global) } action: { frames.wrappedValue[key] = $0 }
            .onDisappear { frames.wrappedValue[key] = nil }
    }
}

/// Meeting point: a small pink planet with its label.
struct MeetingPin: View {
    let label: String
    var body: some View {
        VStack(spacing: 3) {
            Circle()
                .fill(RadialGradient(colors: [Color(hex: 0xFFD6EC), Nibiru.pink, Nibiru.pinkPressed],
                                     center: UnitPoint(x: 0.35, y: 0.3), startRadius: 1, endRadius: 14))
                .frame(width: 20, height: 20)
                .overlay(Ellipse().stroke(Nibiru.pinkBorder, lineWidth: 1.5).frame(width: 34, height: 10).rotationEffect(.degrees(-18)))
                .shadow(color: Nibiru.pink, radius: 8)
            Text(label).font(.system(size: 11, weight: .bold)).foregroundStyle(.black)
                .padding(.horizontal, 7).padding(.vertical, 2)
                .background(Nibiru.pink, in: .capsule).fixedSize()
        }
        .offset(y: 10)
        .allowsHitTesting(false)
    }
}
