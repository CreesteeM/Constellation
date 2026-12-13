import SwiftUI

/// Main screen (SPEC F2/§7.4): NIBIRU site schematic, constellation stars + stretching lines,
/// glass controls on top. Demo mode (triple-tap on the group pill): drag your own star to move yourself.
struct MapScreen: View {
    @Environment(ConstellationStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    @State private var zoom: CGFloat = 1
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
    @State private var confirmLeave = false
    @State private var demoDrag: CGPoint?            // site point while dragging my star in demo mode
    @State private var placingPin = false
    @State private var pinSitePoint: CGPoint?
    @State private var showFriends = false
    @State private var pinLabel = SiteMap.meetingLabels[0]
    @State private var pinInMinutes = 0             // 0 = "acum"
    @State private var finding: UUID?
    @State private var viewSize: CGSize = .zero
    @State private var chrome: [String: CGRect] = [:]   // glass overlays POI labels must not slide under
    @State private var buttonPulse: [String: Int] = [:]
    @Environment(\.scenePhase) private var scenePhase
    @State private var lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
    @State private var movements: [UUID: StarMotion] = [:]
    @State private var arrivals: [UUID: Date] = [:]

    private var animateMap: Bool {
        !reduceMotion && !lowPower && scenePhase == .active && finding == nil &&
        !showRecap && !showMessages && !showInvite && !showAbout
    }

    var body: some View {
        if store.sessionStopped {
            StoppedSessionView()
        } else {
            activeMap
        }
    }

    private var activeMap: some View {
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
                ProposalOverlay(point: p).transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.94)))
            }
        }
        .animation(reduceMotion ? .easeOut(duration: 0.15) : .spring(response: 0.42, dampingFraction: 0.82), value: store.pendingProposal)
        .fullScreenCover(item: $finding) { id in FinderView(memberId: id) }
        .confirmationDialog("Ieși din constelație?", isPresented: $confirmLeave, titleVisibility: .visible) {
            Button("Ieși din constelație", role: .destructive) { store.leaveGroup() }
            Button("Rămân", role: .cancel) {}
        } message: {
            Text("Ca să revii, va trebui să scanezi din nou codul QR al grupului.")
        }
        .onAppear { store.syncLiveActivity(force: true) }
        .onChange(of: store.demoMode) { recenter() }
        .onChange(of: store.simulatedFriends) { recenter() }
        .onChange(of: store.members.compactMapValues(\.fix), updateMovements)
        .onReceive(NotificationCenter.default.publisher(for: .NSProcessInfoPowerStateDidChange)) { _ in
            lowPower = ProcessInfo.processInfo.isLowPowerModeEnabled
        }
    }

    /// Full-screen map; Canvas and star views share one coordinate space.
    private func mapLayer(_ size: CGSize) -> some View {
        let t = MapTransform(view: size, zoom: zoom, offset: offset)
        let friends = store.sortedMembers.filter { $0.fix.map(SiteMap.contains) == true }
        let mine = store.myFix.flatMap { SiteMap.contains($0) ? t.screen(demoDrag ?? SiteMap.point($0)) : nil }
        let pin = store.meetingPoint.map { t.screen(SiteMap.point(lat: $0.lat, lon: $0.lon)) }
        return ZStack {
            Color(hex: 0x0B0710) // fallback; SiteTerrain paints the illustrated surroundings over it
            TerrainLayer(camera: t)
                .equatable()
                .allowsHitTesting(false)
            landmarks(t, avoid: Array(chrome.values) + starRects(t))
            TimelineView(.animation(minimumInterval: 1 / 30, paused: !animateMap || friends.isEmpty)) { tl in
                starLayer(friends: friends, mine: mine, pin: pin, transform: t, now: tl.date)
            }
            if placingPin, let pinSitePoint {
                MeetingPin(label: pinLabel).position(t.screen(pinSitePoint)).allowsHitTesting(false)
            }
            if let mine, let me = store.me {
                // Demo: drag your own star to move. A plain tap on the map never moves you (stray taps on stage).
                StarBadge(initial: me.name, colorIndex: me.colorIndex, isMe: true)
                    .frame(width: 46, height: 46)
                    .contentShape(.circle)
                    .scaleEffect(demoDrag == nil || reduceMotion ? 1 : 1.16)
                    .animation(.snappy(duration: 0.22), value: demoDrag == nil)
                    .gesture(DragGesture(minimumDistance: 2, coordinateSpace: .named("map"))
                        .onChanged { demoDrag = t.site($0.location) }
                        .onEnded { v in
                            let c = SiteMap.coordinate(t.site(v.location))
                            demoDrag = nil
                            store.setDemoPosition(c.latitude, c.longitude)
                        })
                    .allowsHitTesting(store.demoMode)
                    .position(mine)
            }
            if placingPin {
                Image(systemName: "plus").font(.system(size: 28, weight: .light)).foregroundStyle(Nibiru.pink)
                    .position(x: size.width / 2, y: size.height / 2)
                    .allowsHitTesting(false)
            }
        }
        .coordinateSpace(.named("map"))
        .contentShape(.rect)
        .simultaneousGesture(SpatialTapGesture().onEnded { pinSitePoint = t.site($0.location) },
                             isEnabled: placingPin)
        .gesture(pan)
        .simultaneousGesture(pinch(in: size))
        .onAppear { viewSize = size; startFrame() }
        .onChange(of: size) { viewSize = size }
    }

    // Let a single finger move immediately, even when a pinch never starts.
    private var pan: some Gesture {
        DragGesture(minimumDistance: 1, coordinateSpace: .named("map"))
            .onChanged { value in
                guard pinchAnchorSitePoint == nil, demoDrag == nil else { return }
                offset = CGSize(width: baseOffset.width + value.translation.width,
                                height: baseOffset.height + value.translation.height)
            }
            .onEnded { _ in
                if pinchAnchorSitePoint == nil { baseOffset = offset }
            }
    }

    private func pinch(in size: CGSize) -> some Gesture {
        MagnifyGesture()
            .onChanged { value in
                if pinchAnchorSitePoint == nil {
                    let anchor = CGPoint(x: size.width * value.startAnchor.x,
                                         y: size.height * value.startAnchor.y)
                    pinchStartLocation = anchor
                    pinchStartZoom = zoom
                    pinchAnchorSitePoint = MapTransform(view: size, zoom: zoom, offset: offset).site(anchor)
                }
                let nextZoom = min(Self.maxZoom, max(Self.minZoom, pinchStartZoom * value.magnification))
                zoom = nextZoom
                if let anchorSite = pinchAnchorSitePoint {
                    offset = MapTransform.offset(keeping: anchorSite, at: pinchStartLocation,
                                                 view: size, zoom: nextZoom)
                }
            }
            .onEnded { _ in
                baseOffset = offset
                pinchAnchorSitePoint = nil
            }
    }

    /// Keep labels sharp and avoid the controls while the terrain moves underneath.
    private func landmarks(_ t: MapTransform, avoid: [CGRect]) -> some View {
        Canvas { ctx, canvasSize in
            // Stages label first; a label that would overlap another or the glass chrome is skipped.
            var taken = avoid.map { $0.insetBy(dx: -6, dy: -6) }
            let overview = t.k < 0.27 && !store.members.isEmpty
            let pois = t.visiblePOIs(overview: overview)
            if overview { ctx.opacity = 0.52 }
            let radii = pois.map { POIMarkers.draw($0, at: t.screen($0.at), k: t.k, in: &ctx) }
            if overview { return }
            for (poi, r) in zip(pois, radii) {
                let c = t.screen(poi.at)
                taken.append(CGRect(x: c.x - r, y: c.y - r, width: 2 * r, height: 2 * r))
            }
            for (poi, radius) in zip(pois, radii) {
                let c = t.screen(poi.at)
                let label = ctx.resolve(Text(poi.name.replacingOccurrences(of: "Nibiru", with: "NIBIRU")).font(.system(size: 10, weight: .semibold)).foregroundStyle(Color(hex: 0x1A1020)))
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

    private func updateMovements(_ old: [UUID: Fix], _ new: [UUID: Fix]) {
        movements = movements.filter { new[$0.key] != nil }
        arrivals = arrivals.filter { new[$0.key] != nil }
        let now = Date.now
        var delay = 0.0
        for member in store.sortedMembers {
            let id = member.id
            guard let fix = new[id], old[id] != fix, SiteMap.contains(fix) else { continue }
            guard animateMap else { movements[id] = nil; arrivals[id] = nil; continue }
            if let previous = old[id], SiteMap.contains(previous) {
                let from = SiteMap.point(previous)
                let start = movements[id]?.point(toward: from, at: now) ?? from
                movements[id] = StarMotion(start: start, date: now, duration: store.simulatedFriends ? 2.4 : 0.65)
                if now.timeIntervalSince(arrivals[id] ?? .distantPast) > 3 { arrivals[id] = now }
            } else {
                movements[id] = StarMotion(start: nil, date: now.addingTimeInterval(delay), duration: 0.52)
                delay += 0.09
            }
        }
    }

    private struct Star: Identifiable {
        let member: Member
        let point: CGPoint
        let label: String
        let labelFrame: CGRect?
        let stale: Bool
        let reveal: CGFloat
        var id: UUID { member.id }
    }

    /// The line, marker, hit target and caption use one interpolated position per frame.
    private func starLayer(friends: [Member], mine: CGPoint?, pin: CGPoint?, transform t: MapTransform, now: Date) -> some View {
        let centers = friends.compactMap { m -> CGPoint? in
            guard let fix = m.fix else { return nil }
            let point = SiteMap.point(fix)
            return t.screen(animateMap ? movements[m.id]?.point(toward: point, at: now) ?? point : point)
        }
        var layout = StarLayout(bounds: CGRect(origin: .zero, size: t.view).insetBy(dx: 8, dy: 8),
                                occupied: Array(chrome.values))
        layout.occupied += centers.map { CGRect(x: $0.x - 16, y: $0.y - 16, width: 32, height: 32) }
        if let mine { layout.occupied.append(CGRect(x: mine.x - 21, y: mine.y - 21, width: 42, height: 42)) }
        if let pin { layout.occupied.append(CGRect(x: pin.x - 54, y: pin.y - 14, width: 108, height: 50)) }
        let stars = zip(friends, centers).compactMap { m, point -> Star? in
            guard let fix = m.fix else { return nil }
            let stale = now.timeIntervalSince(fix.timestamp) > ConstellationStore.staleAfter
            let distance = mine.map { " · \(Self.meters(hypot(point.x - $0.x, point.y - $0.y) / t.k * SiteMap.metersPerPixel))" } ?? ""
            let age = fix.timestamp.ageText(now: now)
            let label = m.name + distance + (age == "acum" ? "" : " · \(age)")
            let width = min(190, CGFloat(label.count) * 6.4 + 16)
            let motion = movements[m.id]
            let reveal = animateMap && motion?.start == nil ? motion?.progress(at: now) ?? 1 : 1
            return Star(member: m, point: point, label: label, labelFrame: layout.placeLabel(near: point, width: width),
                        stale: stale, reveal: reveal)
        }
        return ZStack {
            Canvas { ctx, _ in
                drawConstellation(in: &ctx, stars: stars, mine: mine, scale: t.k, now: now)
            }
            .allowsHitTesting(false)
            if let pin, let meeting = store.meetingPoint {
                MeetingPin(label: meeting.label).position(pin)
            }
            ForEach(stars) { star in
                memberStar(star).position(star.point)
            }
        }
    }

    private func memberStar(_ star: Star) -> some View {
        Button { selected = star.id } label: {
            StarBadge(initial: star.member.name, colorIndex: star.member.colorIndex)
                .overlay { Circle().stroke(.white.opacity(0.65), lineWidth: 1) }
                .scaleEffect(0.65 + 0.35 * star.reveal)
                .frame(width: 44, height: 44)
                .contentShape(.circle)
        }
        .buttonStyle(.plain)
        .overlay {
            if let rect = star.labelFrame {
                Text(star.label)
                    .font(.system(size: 11, weight: .semibold)).monospacedDigit()
                    .lineLimit(1).minimumScaleFactor(0.85)
                    .foregroundStyle(Nibiru.text)
                    .padding(.horizontal, 7).frame(width: rect.width, height: 22)
                    .background(Color(hex: 0x100C18).opacity(0.92), in: .capsule)
                    .overlay { Capsule().stroke(Nibiru.star(star.member.colorIndex).opacity(0.45), lineWidth: 0.8) }
                    .offset(x: rect.midX - star.point.x, y: rect.midY - star.point.y)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .accessibilityLabel(star.label)
        .accessibilityHint("Deschide detaliile prietenului")
        .opacity((star.stale ? 0.62 : 1) * star.reveal)
    }

    private func drawConstellation(in ctx: inout GraphicsContext, stars: [Star], mine: CGPoint?, scale: CGFloat, now: Date) {
        var nodes: [(p: CGPoint, color: Color, stale: Bool, reveal: Double)] = []
        if let mine { nodes.append((mine, Nibiru.star(store.me?.colorIndex ?? 0), false, 1)) }
        for star in stars {
            nodes.append((star.point, Nibiru.star(star.member.colorIndex), star.stale, star.reveal))
        }
        let time = animateMap ? now.timeIntervalSinceReferenceDate : 0
        for (a, b) in Self.minimumSpanningTree(nodes.map(\.p)) {
            let na = nodes[a], nb = nodes[b]
            let dx = nb.p.x - na.p.x, dy = nb.p.y - na.p.y
            let length = hypot(dx, dy)
            guard length > 1 else { continue }
            let meters = length / scale * SiteMap.metersPerPixel
            let stretched = meters > ConstellationStore.stretchedLineMeters
            let stale = na.stale || nb.stale
            let k = min(1, meters / 300)
            var path = Path()
            path.move(to: na.p)
            path.addLine(to: CGPoint(x: na.p.x + dx * nb.reveal, y: na.p.y + dy * nb.reveal))
            let style = StrokeStyle(lineWidth: 3 - k, lineCap: .round, dash: stretched || stale ? [6, 6] : [],
                                    dashPhase: stretched ? -time.truncatingRemainder(dividingBy: 1) * 12 : 0)
            let shading = GraphicsContext.Shading.linearGradient(Gradient(colors: [na.color, nb.color]),
                                                                 startPoint: na.p, endPoint: nb.p)
            var glow = style
            glow.lineWidth *= 3
            let opacity = na.reveal * nb.reveal * (stale ? 0.45 : (stretched ? 0.78 + 0.16 * sin(time * 2) : 1))
            ctx.opacity = opacity * 0.22
            ctx.stroke(path, with: shading, style: glow)
            ctx.opacity = opacity
            ctx.stroke(path, with: shading, style: style)
            ctx.opacity = 1
        }
        guard animateMap, let mine else { return }
        for star in stars where !star.stale {
            guard let arrival = arrivals[star.id] else { continue }
            let age = now.timeIntervalSince(arrival)
            guard age >= 0, age < 2 else { continue }
            let color = Nibiru.star(star.member.colorIndex)
            for hop in 0...max(0, star.member.hops) {
                let u = (age - Double(hop) * 0.16) / 1.15
                guard u > 0, u < 1 else { continue }
                let p = CGPoint(x: star.point.x + (mine.x - star.point.x) * u,
                                y: star.point.y + (mine.y - star.point.y) * u)
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - 7, y: p.y - 7, width: 14, height: 14)), with: .color(color.opacity(0.38)))
                ctx.fill(Path(ellipseIn: CGRect(x: p.x - 2.5, y: p.y - 2.5, width: 5, height: 5)), with: .color(.white))
            }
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

    // Calibration knobs for the map camera.
    static let maxZoom: CGFloat = 2.5               // past this the illustration turns into blobs
    static let minZoom: CGFloat = 0.2
    static let minFrameMeters = 220.0               // recenter never zooms in tighter than this span
    static let meFrameMeters = 110.0                // start / recenter button: span shown around me

    /// Frames me and every friend on the map (at least `minFrameMeters` wide); with no fix on site, the festival grounds.
    private func recenter() {
        guard viewSize != .zero else { return }
        var pts = store.sortedMembers.compactMap { m in m.fix.flatMap { SiteMap.contains($0) ? SiteMap.point($0) : nil } }
        if let f = store.myFix, SiteMap.contains(f) { pts.append(SiteMap.point(f)) }
        guard let first = pts.first else { return frame(SiteMap.siteRect, padding: CGSize(width: Nibiru.Space.l, height: Nibiru.Space.l)) }
        var box = pts.reduce(CGRect(origin: first, size: .zero)) { $0.union(CGRect(origin: $1, size: .zero)) }
        let span = Self.minFrameMeters * SiteMap.pxPerMeter
        box = box.insetBy(dx: -max(0, span - box.width) / 2, dy: -max(0, span - box.height) / 2)
        frame(box)
    }

    /// First view and the recenter button, zoomed in: around me when I'm on site, otherwise the festival filling the screen height.
    private func startFrame() {
        guard viewSize != .zero else { return }
        if let f = store.myFix, SiteMap.contains(f) {
            let p = SiteMap.point(f), span = Self.meFrameMeters * SiteMap.pxPerMeter
            frame(CGRect(x: p.x - span / 2, y: p.y - span / 2, width: span, height: span), padding: CGSize(width: 24, height: 24))
        } else {
            frame(SiteMap.siteRect, padding: .zero, fill: true)
        }
    }

    /// Fits a site rect into the part of the screen the glass chrome leaves free
    /// (`fill`: covers it instead, cropping the longer side).
    /// Default padding leaves room for the name pills under the stars.
    private func frame(_ rect: CGRect, padding: CGSize = CGSize(width: 28, height: 56), fill: Bool = false) {
        let top = chrome["top"]?.maxY ?? 120
        let bottom = chrome["bottom"]?.minY ?? viewSize.height - 180
        let right = chrome["tools"]?.minX ?? viewSize.width - 72
        let free = CGRect(x: 0, y: top, width: right, height: bottom - top)
            .insetBy(dx: padding.width, dy: padding.height)
        let kx = free.width / max(rect.width, 1), ky = free.height / max(rect.height, 1)
        let fitK = fill ? max(kx, ky) : min(kx, ky)
        zoom = min(Self.maxZoom, max(Self.minZoom, fitK / MapTransform(view: viewSize, zoom: 1, offset: .zero).k))
        let p = MapTransform(view: viewSize, zoom: zoom, offset: .zero).screen(CGPoint(x: rect.midX, y: rect.midY))
        offset = CGSize(width: free.midX - p.x, height: free.midY - p.y)
        baseOffset = offset
    }

    /// Screen areas of the stars and their name pills: POI labels are skipped there.
    private func starRects(_ t: MapTransform) -> [CGRect] {
        var pts = store.sortedMembers.compactMap { m in m.fix.map { t.screen(SiteMap.point($0)) } }
        if let f = store.myFix, SiteMap.contains(f) { pts.append(t.screen(demoDrag ?? SiteMap.point(f))) }
        return pts.map { CGRect(x: $0.x - 75, y: $0.y - 26, width: 150, height: 76) }
    }

    private var starCountText: String {
        func stars(_ n: Int) -> String { "\(n) \(n == 1 ? "stea" : "stele")" }
        let total = store.sortedMembers.count
        if store.inRangeCount > 0 { return "• \(stars(store.inRangeCount)) în rază" }
        return total > 0 ? "• \(stars(total)) pe hartă" : "• nicio stea încă"
    }

    // MARK: - Chrome

    private var topBar: some View {
        VStack(spacing: Nibiru.Space.s) {
            HStack(spacing: Nibiru.Space.s) {
                Image(systemName: "sparkles").foregroundStyle(Nibiru.pink)
                Text(store.group?.name ?? "").font(.system(size: 15, weight: .bold)).lineLimit(1)
                Text(starCountText)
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
                toolButton("location.fill", label: "Recentrează harta") { startFrame() }
                toolButton("mappin.and.ellipse", label: "Pune punct de întâlnire") {
                    pinSitePoint = pinDefaultSite
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.82)) { placingPin = true }
                }
                toolButton("person.2.fill", label: "Prieteni și locații") { showFriends = true }
                toolButton("message.fill", label: "Mesaje") { messageTo = nil; showMessages = true }
                toolButton("qrcode", label: "Invită prieteni") { showInvite = true }
                Menu {
                    Button("Recap-ul serii", systemImage: "sparkles") { showRecap = true }
                    Button(store.demoMode ? "Oprește modul demo" : "Mod demo", systemImage: "wand.and.stars") { store.toggleDemo() }
                    Button(store.simulatedFriends ? "Oprește prietenii simulați" : "Prieteni simulați",
                           systemImage: "person.2.wave.2") { store.toggleSimulatedFriends() }
                    Button("Despre aplicație", systemImage: "info.circle") { showAbout = true }
                    Divider()
                    Button("Oprește sesiunea", systemImage: "power") { store.stopSession() }
                    Button("Ieși din constelație", systemImage: "rectangle.portrait.and.arrow.right", role: .destructive) { confirmLeave = true }
                } label: {
                    Image(systemName: "ellipsis").font(.system(size: 17, weight: .semibold)).frame(width: 48, height: 48)
                }
                .accessibilityLabel("Mai multe opțiuni")
                .foregroundStyle(Nibiru.text)
                .glassEffect(.regular.interactive(), in: .circle)
            }
        }
        // Badges live outside the glass container: inside it the glass is composited over them.
        .overlay(alignment: .top) {
            VStack(spacing: 8) {
                ForEach(Array([0, 0, store.sortedMembers.count, store.unread, 0, 0].enumerated()), id: \.offset) { _, n in
                    Color.clear.frame(width: 48, height: 48).overlay(alignment: .topTrailing) {
                        if n > 0 {
                            Text("\(n)").font(.system(size: 11, weight: .bold)).foregroundStyle(.black)
                                .frame(minWidth: 18, minHeight: 18)
                                .background(Nibiru.pink, in: .capsule)
                                .offset(x: 4, y: -4)
                        }
                    }
                }
            }
            .allowsHitTesting(false)
        }
        .padding(.trailing, Nibiru.Space.l)
    }

    private func toolButton(_ symbol: String, label: String, action: @escaping () -> Void) -> some View {
        Button {
            buttonPulse[symbol, default: 0] += 1
            withAnimation(reduceMotion ? nil : .snappy(duration: 0.24), action)
        } label: {
            Image(systemName: symbol).font(.system(size: 17, weight: .semibold))
                .symbolEffect(.bounce, value: reduceMotion ? 0 : buttonPulse[symbol, default: 0])
                .foregroundStyle(Nibiru.text).frame(width: 48, height: 48)
        }
        .accessibilityLabel(label)
        .glassEffect(.regular.interactive(), in: .circle)
        .sensoryFeedback(.selection, trigger: buttonPulse[symbol, default: 0])
    }

    private var bottomBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            if let set = store.nextSet {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        NibiruCaption(text: "Următorul set")
                        Text(set.artist).font(.system(size: 17, weight: .bold))
                        Text("\(set.stage.replacingOccurrences(of: "Nibiru", with: "NIBIRU")) • \(set.festival)").font(.system(size: 13)).foregroundStyle(Nibiru.textMuted)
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

    private var pinPanelHeight: CGFloat { min(viewSize.height * 0.54, 500) }

    /// The middle of the map still visible above the pin panel, so the first pin is never hidden under it.
    private var pinDefaultSite: CGPoint {
        MapTransform(view: viewSize, zoom: zoom, offset: offset)
            .site(CGPoint(x: viewSize.width / 2, y: (viewSize.height - pinPanelHeight) * 0.55))
    }

    private var pinBar: some View {
        VStack(alignment: .leading, spacing: Nibiru.Space.m) {
            HStack(alignment: .top, spacing: Nibiru.Space.m) {
                VStack(alignment: .leading, spacing: 4) {
                    NibiruCaption(text: "Punct de întâlnire")
                    Text("Unde ne vedem?")
                        .font(.system(size: 20, weight: .bold))
                        .foregroundStyle(Nibiru.text)
                }
                Spacer(minLength: 0)
                Button {
                    pinSitePoint = nil
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.84)) { placingPin = false }
                } label: {
                    Image(systemName: "xmark")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(Nibiru.text)
                        .frame(width: 34, height: 34)
                        .glassEffect(.regular.interactive(), in: .circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Închide")
            }

            Text("Atinge harta, apoi alege o sugestie")
                .font(.system(size: 13, weight: .medium))
                .foregroundStyle(Nibiru.textMuted)

            ScrollView(.vertical, showsIndicators: false) {
                VStack(alignment: .leading, spacing: Nibiru.Space.m) {
                    ForEach(MeetingSuggestionCategory.all) { category in
                        VStack(alignment: .leading, spacing: Nibiru.Space.s) {
                            HStack(spacing: 8) {
                                NibiruSuggestionIcon(symbol: category.symbol, size: 25)
                                Text(category.title)
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundStyle(Nibiru.text.opacity(0.9))
                            }

                            LazyVGrid(columns: [GridItem(.adaptive(minimum: 138), spacing: 8)], spacing: 8) {
                                ForEach(category.labels, id: \.self) { label in
                                    Button {
                                        withAnimation(.snappy(duration: 0.2)) { pinLabel = label }
                                    } label: {
                                        HStack(spacing: 7) {
                                            NibiruSuggestionIcon(symbol: MeetingSuggestionCategory.symbol(for: label), size: 28)
                                            Text(label)
                                                .font(.system(size: 13, weight: .semibold))
                                                .lineLimit(2)
                                                .multilineTextAlignment(.leading)
                                                .frame(maxWidth: .infinity, alignment: .leading)
                                        }
                                        .foregroundStyle(Nibiru.text)
                                        .padding(.horizontal, 11)
                                        .frame(maxWidth: .infinity, minHeight: 42, alignment: .leading)
                                        .glassEffect(
                                            label == pinLabel
                                                ? .regular.tint(Nibiru.pink.opacity(0.38)).interactive()
                                                : .regular.interactive(),
                                            in: .rect(cornerRadius: 16)
                                        )
                                    }
                                    .buttonStyle(.plain)
                                    .accessibilityAddTraits(label == pinLabel ? .isSelected : [])
                                }
                            }
                        }
                    }
                }
                .padding(.vertical, 2)
            }

            VStack(alignment: .leading, spacing: Nibiru.Space.s) {
                Text("⏰  Când?")
                    .font(.system(size: 14, weight: .bold))
                    .foregroundStyle(Nibiru.text.opacity(0.9))
                HStack(spacing: 8) {
                    ForEach([0, 15, 30, 60], id: \.self) { m in
                        let title = m == 0 ? "Acum" : m < 60 ? "în \(m) min" : "1 oră"
                        Button { pinInMinutes = m } label: {
                            Text(title)
                                .font(.system(size: 13, weight: .semibold))
                                .foregroundStyle(Nibiru.text)
                                .frame(maxWidth: .infinity, minHeight: 38)
                                .glassEffect(
                                    m == pinInMinutes
                                        ? .regular.tint(Nibiru.pink.opacity(0.38)).interactive()
                                        : .regular.interactive(),
                                    in: .capsule
                                )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }

            HStack(spacing: Nibiru.Space.m) {
                Button("Renunță") {
                    pinSitePoint = nil
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.84)) { placingPin = false }
                }.buttonStyle(.nibiruGlass)
                Button("Propune") {
                    let c = SiteMap.coordinate(pinSitePoint ?? pinDefaultSite)
                    store.setMeetingPoint(lat: c.latitude, lon: c.longitude, label: pinLabel,
                                          at: pinInMinutes == 0 ? nil : .now.addingTimeInterval(Double(pinInMinutes) * 60))
                    pinSitePoint = nil
                    withAnimation(.spring(response: 0.42, dampingFraction: 0.84)) { placingPin = false }
                }
                .buttonStyle(.nibiruPink)
            }
        }
        .padding(Nibiru.Space.l)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frame(height: pinPanelHeight)
        .glassEffect(.regular, in: .rect(cornerRadius: Nibiru.Radius.lg))
        .padding(.horizontal, Nibiru.Space.l)
    }
}

struct MeetingSuggestionCategory: Identifiable {
    let title: String
    let symbol: String
    let labels: [String]
    var id: String { title }

    static let all = [
        MeetingSuggestionCategory(title: "Locuri", symbol: "mappin.and.ellipse", labels: [
            "La intrare", "La roata mare", "La bar", "Aici"
        ]),
        MeetingSuggestionCategory(title: "Pauză și gustări", symbol: "cup.and.saucer.fill", labels: [
            "Un shot", "Mai multe shoturi", "Luăm apă", "Luăm ceva de mâncare",
            "Pauză 10 minute", "Mergem într-un loc liniștit"
        ]),
        MeetingSuggestionCategory(title: "Muzică", symbol: "music.mic", labels: [
            "Concert KISS FM", "Ne vedem la scenă", "Dansăm la concert"
        ]),
        MeetingSuggestionCategory(title: "Plecare", symbol: "figure.walk", labels: [
            "Plecăm spre ieșire"
        ])
    ]

    static func symbol(for label: String) -> String {
        switch label {
        case "La intrare": "door.left.hand.open"
        case "La roata mare": "ferris.wheel"
        case "La bar": "cup.and.saucer.fill"
        case "Aici": "mappin.and.ellipse"
        case "Un shot", "Mai multe shoturi": "wineglass.fill"
        case "Luăm apă": "drop.fill"
        case "Luăm ceva de mâncare": "fork.knife"
        case "Pauză 10 minute": "pause.fill"
        case "Mergem într-un loc liniștit": "moon.stars.fill"
        case "Concert KISS FM": "music.mic"
        case "Ne vedem la scenă": "sparkles"
        case "Dansăm la concert": "figure.dance"
        case "Plecăm spre ieșire": "figure.walk"
        default: "star.fill"
        }
    }
}

/// A small, custom NIBIRU-style badge used in place of system emoji.
private struct NibiruSuggestionIcon: View {
    let symbol: String
    var size: CGFloat = 30

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: size * 0.32)
                .fill(LinearGradient(
                    colors: [Nibiru.pink.opacity(0.28), Nibiru.purple.opacity(0.22), Nibiru.card.opacity(0.85)],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                ))
            Image(systemName: symbol)
                .font(.system(size: size * 0.46, weight: .semibold))
                .symbolRenderingMode(.hierarchical)
                .foregroundStyle(Nibiru.pink)
            Image(systemName: "sparkle")
                .font(.system(size: size * 0.22, weight: .bold))
                .foregroundStyle(.white.opacity(0.9))
                .offset(x: size * 0.31, y: -size * 0.3)
        }
        .frame(width: size, height: size)
        .overlay {
            RoundedRectangle(cornerRadius: size * 0.32)
                .strokeBorder(Nibiru.pink.opacity(0.3), lineWidth: 0.7)
        }
        .accessibilityHidden(true)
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
struct MapTransform: Equatable {
    let view: CGSize
    let zoom: CGFloat
    let offset: CGSize

    var k: CGFloat { max(view.width / SiteMap.size.width, view.height / SiteMap.size.height) * zoom }

    func screen(_ p: CGPoint) -> CGPoint {
        CGPoint(x: view.width / 2 + offset.width + (p.x - SiteMap.size.width / 2) * k,
                y: view.height / 2 + offset.height + (p.y - SiteMap.size.height / 2) * k)
    }

    /// Keep a margin for labels whose marker is just outside the viewport.
    func visiblePOIs(overview: Bool) -> [SiteMap.POI] {
        let visible = CGRect(origin: .zero, size: view).insetBy(dx: -120, dy: -60)
        return SiteMap.pois.filter {
            (!overview || $0.kind == .stage || $0.kind == .medical) && visible.contains(screen($0.at))
        }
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
