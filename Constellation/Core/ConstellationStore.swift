import Foundation
import CoreBluetooth
import SwiftUI
import UserNotifications

/// The single source of truth every screen reads (SPEC §6.2). All writes go through here;
/// the store owns the mesh, location, UWB finder and Live Activity.
@Observable
@MainActor
final class ConstellationStore {
    private(set) var me: Me?
    private(set) var group: GroupInfo?
    private(set) var sessionStopped = false
    private(set) var members: [UUID: Member] = [:]
    private(set) var messages: [ChatMessage] = []
    private(set) var sosRequests: [SOSRequest] = []
    private(set) var sosGatewayURL = UserDefaults.standard.string(forKey: "sosGatewayURL") ?? ""
    private(set) var delivered: [UUID: Set<UUID>] = [:]     // messageId → members who acked
    private(set) var meetingPoint: MeetingPoint?
    /// Who answered the current meeting point: member → going.
    private(set) var rsvps: [UUID: Bool] = [:]
    /// A friend's proposal waiting for my "Vin / Nu vin"; nil once answered or dismissed.
    var pendingProposal: MeetingPoint?
    private(set) var myFix: Fix?
    private(set) var neighborCount = 0
    var demoMode: Bool { demoAnchor != nil }
    private(set) var permissionGuidePending = false
    private(set) var bluetoothPermissionResolved = false
    private(set) var demoAnchor: Date?
    private(set) var simulatedFriends = false
    private var groupRecap = RecapStats()
    private var demoRecap = RecapStats()
    private(set) var recap: RecapStats {
        get { demoMode ? demoRecap : groupRecap }
        set {
            if demoMode { demoRecap = newValue } else { groupRecap = newValue }
        }
    }
    private(set) var unread = 0
    /// Someone started a UWB search for us.
    var incomingFinder: UUID?

    let finder = NearbyFinder()

    @ObservationIgnored private let mesh = BLEMesh()
    @ObservationIgnored private let location = LocationService()
    @ObservationIgnored private let liveActivity = LiveActivityController()
    @ObservationIgnored private var gossip = Gossip()
    @ObservationIgnored private var crypto: GroupCrypto?
    @ObservationIgnored private var ephemeral: (hour: UInt32, id: Data) = (0, Data())
    @ObservationIgnored private var ephToMember: [Data: UUID] = [:]
    @ObservationIgnored private var latestLocPacket: [UUID: (id: Data, ts: UInt32)] = [:]
    /// Our last `niTok` packet: superseded tokens leave the outbox so reconnects never replay a dead session.
    @ObservationIgnored private var lastTokenPacket: Data?
    /// Newest `niTok` packet time per sender.
    @ObservationIgnored private var latestTokenTS: [UUID: UInt32] = [:]
    @ObservationIgnored private var lastPublish: (at: Date, fix: Fix)?
    @ObservationIgnored private var gpsFix: Fix?
    @ObservationIgnored private var ticker: Timer?
    @ObservationIgnored private var terminationObserver: NotificationCenter.ObservationToken?
    @ObservationIgnored private var tick = 0
    @ObservationIgnored private var savedGossip = Data()
    @ObservationIgnored private var sim: SimulatedFriends?
    @ObservationIgnored private var simulatedUnread = 0
    @ObservationIgnored private var localDemoMessages: Set<UUID> = []
    @ObservationIgnored private var preDemoFixes: [UUID: Fix] = [:]
    @ObservationIgnored private var demoSyncTimestamp: UInt32 = 0
    @ObservationIgnored private var lastReunionAt: [UUID: Date] = [:]
    @ObservationIgnored private var inMemorySend: ((Data) -> Void)?

    static let staleAfter: TimeInterval = 10 * 60
    static let stretchedLineMeters = 150.0
    private static let permissionGuideCompletedKey = "permissionGuide.completed"

    init() {
        load()
        // A suspended process may be killed without this notification. Manual stop
        // persists separately, so a background relaunch can't undo that choice.
        terminationObserver = NotificationCenter.default.addObserver(of: UIApplication.shared, for: .willTerminate) { [weak self] _ in
            self?.stopServices()
        }
        if group != nil && !sessionStopped {
            let defaults = UserDefaults.standard
            if defaults.object(forKey: Self.permissionGuideCompletedKey) == nil {
                permissionGuidePending = true
            } else {
                permissionGuidePending = !defaults.bool(forKey: Self.permissionGuideCompletedKey)
            }
            startServices()
        } else {
            liveActivity.end()
        }
    }

    #if DEBUG
    /// Two test stores can exchange encrypted packets without touching the phone's group or radio.
    init(inMemory group: GroupInfo, me: Me, send: @escaping (Data) -> Void = { _ in }) {
        self.group = group
        self.me = me
        inMemorySend = send
        crypto = GroupCrypto(keyData: group.key)
        rotateEphemeral()
    }
    #endif

    // MARK: - Derived

    var sortedMembers: [Member] { members.values.sorted { $0.name < $1.name } }

    var inRangeCount: Int { members.values.filter { $0.proximity != .outOfRange }.count }

    func distance(to m: Member) -> Double? {
        guard let a = myFix, let b = m.fix else { return nil }
        return SiteMap.distance(a, b)
    }

    var nearestMember: Member? {
        members.values.min { a, b in
            let da = distance(to: a) ?? .infinity, db = distance(to: b) ?? .infinity
            return da == db ? a.proximity < b.proximity : da < db
        }
    }

    var nextSet: ScheduleItem? { Schedule.next(demoAnchor: demoAnchor) }

    func name(of id: UUID) -> String {
        id == me?.id ? "Tu" : members[id]?.name ?? "Cineva"
    }

    func colorIndex(of id: UUID) -> Int {
        id == me?.id ? me?.colorIndex ?? 0 : members[id]?.colorIndex ?? 0
    }

    // MARK: - Onboarding

    func createGroup(myName: String) {
        let me = Me(id: UUID(), name: myName, colorIndex: 0)
        self.me = me
        group = GroupInfo(key: .random(32), name: "Constelația lui \(myName)")
        permissionGuidePending = !UserDefaults.standard.bool(forKey: Self.permissionGuideCompletedKey)
        startServices()
        save()
    }

    func join(_ info: GroupInfo, myName: String) {
        let id = UUID()
        me = Me(id: id, name: myName, colorIndex: Int(id.uuid.0 % 7) + 1)
        group = info
        permissionGuidePending = !UserDefaults.standard.bool(forKey: Self.permissionGuideCompletedKey)
        startServices()
        save()
    }

    func leaveGroup() {
        stopServices()
        sessionStopped = false

        group = nil; members = [:]; messages = []; meetingPoint = nil; rsvps = [:]; pendingProposal = nil
        groupRecap = RecapStats(); demoRecap = RecapStats()
        sosRequests = []; delivered = [:]; unread = 0; incomingFinder = nil
        myFix = nil; gpsFix = nil; neighborCount = 0; bluetoothPermissionResolved = false
        demoAnchor = nil; preDemoFixes = [:]; demoSyncTimestamp = 0
        crypto = nil; gossip = Gossip(); latestLocPacket = [:]; ephToMember = [:]
        lastTokenPacket = nil; latestTokenTS = [:]; lastPublish = nil; lastReunionAt = [:]
        ephemeral = (0, Data())
        save(); saveGossip(force: true)
    }

    // MARK: - Actions

    func send(_ preset: Preset, to: UUID? = nil) {
        guard let me else { return }
        let msg = ChatMessage(id: UUID(), from: me.id, to: to, preset: preset, timestamp: Self.wholeSecond(.now))
        send(msg)
    }

    func send(text: String, to: UUID? = nil) {
        guard let me else { return }
        let trimmed = String(text.trimmingCharacters(in: .whitespacesAndNewlines).prefix(80))
        guard !trimmed.isEmpty else { return }
        let msg = ChatMessage(id: UUID(), from: me.id, to: to, preset: .custom,
                              customText: trimmed, timestamp: Self.wholeSecond(.now))
        send(msg)
    }

    private func send(_ msg: ChatMessage) {
        guard !sessionStopped else { return }
        messages.append(msg)
        let soloDemo = simulatedFriends && SimulatedFriends.ids.isSuperset(of: members.keys)
        if msg.involvesSimulation || (soloDemo && msg.to == nil) {
            localDemoMessages.insert(msg.id)
        } else {
            originate(.msg(msg))
        }
        sim?.react(to: msg)
        save()
    }

    func setSOSGatewayURL(_ value: String) {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        sosGatewayURL = trimmed
        UserDefaults.standard.set(trimmed, forKey: "sosGatewayURL")
    }

    func requestStaffHelp(_ kind: SOSKind, shareLocation: Bool = false) {
        guard !sessionStopped, let me else { return }
        let fix = shareLocation ? myFix : nil
        let request = SOSRequest(id: UUID(), from: me.id, kind: kind,
                                 lat: fix?.lat, lon: fix?.lon, timestamp: .now)
        sosRequests.append(request)
        originate(.sos(request))
        uploadSOS(request)
    }

    func setMeetingPoint(lat: Double, lon: Double, label: String, at: Date? = nil) {
        guard let me else { return }
        let p = MeetingPoint(lat: lat, lon: lon, label: label, setBy: me.id, timestamp: Self.wholeSecond(.now),
                             at: at.map(Self.wholeSecond))
        meetingPoint = p
        rsvps = [me.id: true]
        pendingProposal = nil
        originate(.meet(p))
        sim?.meetingPointChanged(p)
        save()
        syncLiveActivity(force: true)
    }

    func answerProposal(going: Bool) {
        guard let me, let p = meetingPoint else { return }
        rsvps[me.id] = going
        pendingProposal = nil
        if !SimulatedFriends.ids.contains(p.setBy) {
            originate(.rsvp(point: p.timestamp, by: me.id, going: going))
        }
    }

    func toggleDemo() {
        let anchor = demoMode ? nil : Self.wholeSecond(.now)
        guard let packet = originate(.demoSchedule(anchor: anchor)) else { return }
        applyDemoSchedule(anchor, packet: packet)
    }

    private func applyDemoSchedule(_ anchor: Date?, packet: Packet) {
        guard packet.timestamp >= demoSyncTimestamp else { gossip.drop(packet.id); return }
        demoSyncTimestamp = packet.timestamp
        // A reconnect must play only the current schedule, never a sequence of old rehearsals.
        for old in gossip.held.values where old.type == .demo && old.id != packet.id && crypto?.owns(old) == true {
            gossip.drop(old.id)
        }
        if anchor != nil && !demoMode {
            preDemoFixes = members.compactMapValues(\.fix)
            demoRecap = RecapStats()
            demoAnchor = anchor
            // The creator is always color zero. Start the guest about 120 m away.
            let start = me?.colorIndex == 0 ? SiteMap.demoStart : SiteMap.coordinate(CGPoint(x: 2820, y: 1230))
            setDemoPosition(start.latitude, start.longitude)
        } else if anchor == nil && demoMode {
            stopSimulatedFriends()
            members = members.mapValues(groupMember)
            preDemoFixes = [:]
            demoAnchor = nil
            for old in latestLocPacket.values { gossip.drop(old.id) }
            latestLocPacket = [:]
            lastPublish = nil
            myFix = gpsFix
            publishLocation(force: true)
        } else {
            demoAnchor = anchor
        }
        saveGossip()
        save()
        syncLiveActivity(force: true)
    }

    /// Demo mode: tap on the map moves "me". Coordinates are fictive, transport stays real BLE.
    func setDemoPosition(_ lat: Double, _ lon: Double) {
        let fix = Fix(lat: lat, lon: lon, accuracy: 5, timestamp: .now, battery: LocationService.battery)
        guard demoMode, SiteMap.contains(fix) else { return }
        myFix = fix
        publishLocation(force: true)
    }

    func startFinding(_ member: UUID) {
        guard !sessionStopped else { return }
        incomingFinder = nil
        if let sim, sim.contains(member) { sim.approach(member) } else { finder.start(with: member) }
    }

    /// Manual retry from the Finder: fresh UWB tokens, plus a direct message so the friend gets a notification.
    func resendFindRequest(_ member: UUID) {
        stopFinding()
        startFinding(member)
        send(text: "Te caut — deschide Constellation ca să ne găsim", to: member)
    }

    func stopFinding() {
        sim?.stopApproach()
        finder.stop()
    }

    func markReunion(with id: UUID) {
        let now = Date.now
        guard now.timeIntervalSince(lastReunionAt[id] ?? .distantPast) >= 2 * 60 else { return }
        lastReunionAt[id] = now
        recap.reunions += 1
        save()
    }

    /// Demo fallback (SPEC §8.5 level 2): fictive friends over the real packet pipeline.
    func toggleSimulatedFriends() {
        guard !sessionStopped else { return }
        if simulatedFriends {
            stopSimulatedFriends()
            save()
            syncLiveActivity(force: true)
            return
        }
        guard let crypto else { return }
        if !demoMode { toggleDemo() }
        simulatedFriends = true
        sim = SimulatedFriends(crypto: crypto, finder: finder,
                               inject: { [weak self] data in self?.receiveSimulated(data) },
                               rssi: { [weak self] eph, rssi in self?.updateRSSI(eph: eph, rssi: rssi) },
                               myPoint: { [weak self] in self?.myFix.flatMap { SiteMap.contains($0) ? SiteMap.point($0) : nil } })
        syncLiveActivity(force: true)
    }

    private func stopSimulatedFriends() {
        guard let sim else { return }
        if finder.isSimulated { stopFinding() }
        sim.stop()
        self.sim = nil
        simulatedFriends = false
        let ids = SimulatedFriends.ids
        for id in ids {
            members[id] = nil
            lastReunionAt[id] = nil
            rsvps[id] = nil
        }
        ephToMember = ephToMember.filter { !ids.contains($0.value) }
        if let point = meetingPoint, ids.contains(point.setBy) {
            meetingPoint = nil
            pendingProposal = nil
            rsvps = [:]
        }
        messages.removeAll { $0.involvesSimulation || localDemoMessages.contains($0.id) }
        localDemoMessages.removeAll()
        delivered = delivered.mapValues { $0.subtracting(ids) }.filter { !$0.value.isEmpty }
        unread -= simulatedUnread
        simulatedUnread = 0
    }

    func markMessagesRead() { unread = 0; simulatedUnread = 0 }

    func sentStatus(_ m: ChatMessage) -> String {
        let acks = delivered[m.id]?.count ?? 0
        if acks > 0 { return m.to == nil ? "Livrat ✓ \(acks)" : "Livrat ✓" }
        return neighborCount > 0 ? "În rețea" : "În așteptare"
    }

    // MARK: - Services

    func stopSession() {
        guard group != nil, !sessionStopped else { return }
        sessionStopped = true
        stopServices()

        if let me, let crypto {
            Self.discardPresence(in: &gossip, member: me.id, crypto: crypto)
        }
        saveGossip(force: true)
        if demoMode {
            members = members.mapValues(groupMember)
            demoAnchor = nil
            preDemoFixes = [:]
            demoRecap = RecapStats()
        }
        for id in members.keys {
            members[id]?.proximity = .outOfRange
            members[id]?.rssi = nil
            members[id]?.lastBLESeenAt = nil
        }
        incomingFinder = nil
        myFix = nil
        gpsFix = nil
        lastPublish = nil
        lastTokenPacket = nil
        latestLocPacket = [:]
        ephToMember = [:]
        gossip = Gossip()
        save()
    }

    /// Also discard older packets restored from disk. They can have a different
    /// hourly sender ID and are no longer covered by the current session's IDs.
    static func discardPresence(in gossip: inout Gossip, member: UUID, crypto: GroupCrypto) {
        for packet in gossip.held.values where packet.type == .loc || packet.type == .niTok {
            switch crypto.open(packet) {
            case .loc(let id, _, _, _) where id == member,
                 .niTok(let id, _, _) where id == member:
                gossip.drop(packet.id)
            default: break
            }
        }
    }

    func resumeSession() {
        guard group != nil, sessionStopped else { return }
        sessionStopped = false
        save()
        startServices()
    }

    private func stopServices() {
        ticker?.invalidate()
        ticker = nil
        stopSimulatedFriends()
        finder.sendToken = nil
        finder.stop()
        guard inMemorySend == nil else { return }
        liveActivity.end()
        location.onFix = nil
        location.stop()
        mesh.stop()
    }

    private func startServices() {
        guard let group, !sessionStopped, inMemorySend == nil else { return }
        crypto = GroupCrypto(keyData: group.key)
        // Every launch, not only onboarding: otherwise banners stay silent while the app is open.
        UNUserNotificationCenter.current().delegate = NotificationPresenter.shared
        rotateEphemeral()
        if let data = try? Data(contentsOf: Self.gossipURL) {
            gossip.restore(data)
            savedGossip = data
            // Older builds stored scripted packets in the Bluetooth outbox.
            for packet in gossip.held.values where crypto?.open(packet)?.involvesSimulation == true {
                gossip.drop(packet.id)
            }
        } else {
            savedGossip = Data()
        }

        mesh.onPacket = { [weak self] data in self?.receive(data) }
        mesh.onLinkUp = { [weak self] link in self?.syncLink(link) }
        mesh.onRSSI = { [weak self] eph, rssi in self?.updateRSSI(eph: eph, rssi: rssi) }
        mesh.onPeersChanged = { [weak self] n in self?.neighborCount = n }
        mesh.onBluetoothState = { [weak self] state in
            self?.bluetoothPermissionResolved = state != .unknown && state != .resetting
        }
        if !permissionGuidePending {
            mesh.start()
            location.onFix = { [weak self] fix in self?.gotGPS(fix) }
            location.start()
        }

        // Location and notification prompts are requested by the onboarding guide, one at a time.

        finder.sendToken = { [weak self] to, token in
            guard let self, let me else { return }
            if let old = lastTokenPacket { gossip.drop(old) }
            lastTokenPacket = originate(.niTok(from: me.id, to: to, token: token))?.id
        }

        ticker?.invalidate()
        ticker = Timer.scheduledTimer(withTimeInterval: 5, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.onTick() }
        }
        syncLiveActivity(force: true)
    }

    func requestLocationForOnboarding() {
        guard !sessionStopped else { return }
        location.onFix = { [weak self] fix in self?.gotGPS(fix) }
        location.start()
    }

    func requestBluetoothForOnboarding() {
        guard !sessionStopped else { return }
        bluetoothPermissionResolved = false
        mesh.start()
    }

    func finishPermissionGuide() {
        permissionGuidePending = false
        UserDefaults.standard.set(true, forKey: Self.permissionGuideCompletedKey)
    }

    func requestNotificationsForOnboarding() async {
        UNUserNotificationCenter.current().delegate = NotificationPresenter.shared
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound])
    }

    private func onTick() {
        tick += 1
        rotateEphemeral()
        finder.tick()
        publishLocation(force: false)
        // BLE proximity decays when a neighbour stops answering.
        for (id, m) in members where m.proximity != .outOfRange {
            if Date.now.timeIntervalSince(m.lastBLESeenAt ?? .distantPast) > 12 {
                members[id]?.proximity = .outOfRange
                members[id]?.rssi = nil
            }
        }
        if tick % 12 == 0 { gossip.prune() }
        if tick % 3 == 0 { saveGossip() }
        if tick % 2 == 0 { refreshSOSAcknowledgements() }
        syncLiveActivity(force: false)
    }

    private func gotGPS(_ fix: Fix) {
        gpsFix = fix
        guard !demoMode else { return }
        myFix = fix
        publishLocation(force: lastPublish == nil)
    }

    private func rotateEphemeral() {
        let h = GroupCrypto.hour(.now)
        guard h != ephemeral.hour else { return }
        ephemeral = (h, .random(8))
        mesh.helloValue = ephemeral.id
    }

    /// Own position on > 15 m movement (at most every 10 s), else a 60 s heartbeat. Most of a crowd
    /// stands still at a stage: the heartbeat, not movement, dominates mesh traffic (SPEC §6.5).
    private func publishLocation(force: Bool) {
        guard let me, var fix = myFix else { return }
        if demoMode { fix.timestamp = .now; myFix = fix }
        if !force, let last = lastPublish {
            let age = Date.now.timeIntervalSince(last.at)
            let moved = SiteMap.distance(last.fix, fix) >= 15
            guard age >= 60 || (moved && age >= 10) else { return }
        }
        lastPublish = (.now, fix)
        if let old = latestLocPacket[me.id] { gossip.drop(old.id) }
        if let p = originate(.loc(memberId: me.id, name: me.name, color: UInt8(me.colorIndex), fix: fix)) {
            latestLocPacket[me.id] = (p.id, p.timestamp)
        }
        updateRecapLines()
    }

    @discardableResult
    private func originate(_ payload: Payload) -> Packet? {
        guard !sessionStopped, let crypto, let p = try? crypto.packet(payload, sender: ephemeral.id) else { return nil }
        gossip.originate(p)
        if let inMemorySend { inMemorySend(p.encoded) } else { mesh.broadcast(p.encoded) }
        return p
    }

    /// A new neighbour: hand it everything still alive (store-and-forward), ours and SOS first.
    private func syncLink(_ link: UUID) {
        for p in gossip.outbox().reversed() { mesh.send(p.encoded, to: link, essential: gossip.isPriority(p.id)) }
    }

    func receive(_ data: Data) {
        guard !sessionStopped, let p = Packet(data) else { return }
        let priority = p.type == .sos || (crypto?.owns(p) ?? false)
        guard case let .new(relay) = gossip.receive(p, priority: priority) else { return }
        let payload = crypto?.open(p)
        if payload?.involvesSimulation == true { gossip.drop(p.id); return }
        if let relay { self.relay(relay, priority: priority) }
        guard let payload else { return }
        handle(payload, packet: p)
    }

    /// Scripted traffic uses the same codec and UI, but never enters the BLE relay queue.
    func receiveSimulated(_ data: Data) {
        guard simulatedFriends, let p = Packet(data), let payload = crypto?.open(p),
              payload.involvesSimulation else { return }
        handle(payload, packet: p)
    }

    /// Ours and SOS go out at once. Strangers' packets wait a random jitter and are dropped if enough
    /// neighbours already rebroadcast them (counter-based suppression, see `Gossip`).
    private func relay(_ p: Packet, priority: Bool) {
        guard !priority else { mesh.broadcast(p.encoded); return }
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(Double.random(in: Gossip.relayJitter)))
            guard let self, self.gossip.shouldRelay(p.id) else { return }
            self.mesh.broadcast(p.encoded, essential: false)
        }
    }

    private func handle(_ payload: Payload, packet p: Packet) {
        guard let me else { return }
        switch payload {
        case let .loc(id, name, color, fix):
            guard id != me.id else { return }
            let simulated = SimulatedFriends.ids.contains(id)
            if p.hops == 0 || simulated { ephToMember[p.sender] = id }
            if !simulated {
                if let prev = latestLocPacket[id], prev.ts >= p.timestamp {
                    gossip.drop(p.id)
                } else {
                    if let prev = latestLocPacket[id] { gossip.drop(prev.id) }
                    latestLocPacket[id] = (p.id, p.timestamp)
                }
            }
            var m = members[id] ?? Member(id: id, name: name, colorIndex: Int(color))
            guard members[id] != nil || members.count < GroupInfo.maxStars - 1 else { return }
            m.name = name; m.colorIndex = Int(color)
            if (m.fix?.timestamp ?? .distantPast) <= fix.timestamp {
                m.fix = fix
                m.source = p.hops == 0 ? .direct : .relayed
                m.hops = p.hops
            }
            members[id] = m
            updateRecapLines()
            if !simulated { save() }

        case let .msg(msg):
            guard msg.from != me.id, msg.to == nil || msg.to == me.id,
                  !messages.contains(where: { $0.id == msg.id }) else { return }
            var m = msg
            m.hops = p.hops
            messages.append(m)
            messages.sort { $0.timestamp < $1.timestamp }
            unread += 1
            recap.offlineMessages += 1
            if msg.involvesSimulation {
                simulatedUnread += 1
            } else {
                originate(.ack(messageId: msg.id, by: me.id))
            }
            notify(title: name(of: msg.from), body: "„\(msg.displayText)”")
            save()

        case let .ack(mid, by):
            guard messages.contains(where: { $0.id == mid && $0.from == me.id }) else { return }
            delivered[mid, default: []].insert(by)

        case let .meet(point):
            // Never replace a real pin with the automatic Ferris wheel invitation.
            if let current = meetingPoint, !SimulatedFriends.ids.contains(current.setBy) {
                guard !payload.involvesSimulation, point.timestamp > current.timestamp else { return }
            }
            meetingPoint = point
            rsvps = [point.setBy: true]
            if point.setBy != me.id {
                pendingProposal = point
                let when = point.at.map { " la \($0.formatted(date: .omitted, time: .shortened))" } ?? ""
                notify(title: "\(name(of: point.setBy)) propune", body: "\(point.label)\(when). Vii?")
            }
            save()
            syncLiveActivity(force: true)

        case let .niTok(from, to, token):
            // Relays can deliver an old token after a newer one: never run against a dead session.
            guard to == me.id, p.timestamp >= latestTokenTS[from, default: 0] else { return }
            latestTokenTS[from] = p.timestamp
            // Notify once per search, not on every resend.
            if finder.peer != from, incomingFinder != from {
                incomingFinder = from
                notify(title: name(of: from), body: "\(name(of: from)) te caută — deschide ca să vă găsiți")
            }
            finder.receive(token: token, from: from)

        case let .sos(request):
            guard !sosRequests.contains(where: { $0.id == request.id }) else { return }
            var received = request
            received.hops = p.hops
            received.status = .received
            sosRequests.append(received)
            uploadSOS(received)
            notify(title: "Cerere pentru personal", body: request.kind.title)

        case let .demoSchedule(anchor):
            applyDemoSchedule(anchor, packet: p)

        case let .rsvp(point, by, going):
            guard point == meetingPoint?.timestamp, by != me.id else { return }
            rsvps[by] = going
        }
    }

    private func uploadSOS(_ request: SOSRequest) {
        guard !sosGatewayURL.isEmpty, var components = URLComponents(string: sosGatewayURL),
              components.scheme == "http" || components.scheme == "https",
              let base = components.url else { return }
        components.path = "/" + base.path.trimmingCharacters(in: CharacterSet(charactersIn: "/"))
        components.path += components.path == "/" ? "v1/sos" : "/v1/sos"
        guard let url = components.url else { return }
        struct Body: Encodable {
            let sosId: UUID; let kind: String; let lat: Double?; let lon: Double?
            let timestamp: Date; let hops: Int
        }
        var req = URLRequest(url: url)
        req.httpMethod = "POST"
        req.setValue("application/json", forHTTPHeaderField: "Content-Type")
        let body = Body(sosId: request.id, kind: request.kind.rawValue,
                        lat: request.lat, lon: request.lon, timestamp: request.timestamp, hops: request.hops)
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        req.httpBody = try? encoder.encode(body)
        Task { _ = try? await URLSession.shared.data(for: req) }
    }

    private func refreshSOSAcknowledgements() {
        guard !sosGatewayURL.isEmpty, let components = URLComponents(string: sosGatewayURL),
              let base = components.url else { return }
        var urlParts = URLComponents(url: base, resolvingAgainstBaseURL: false)
        urlParts?.path = "/v1/sos"
        guard let url = urlParts?.url else { return }
        Task { [weak self] in
            guard let (data, response) = try? await URLSession.shared.data(from: url),
                  (response as? HTTPURLResponse)?.statusCode == 200,
                  let decoded = try? JSONDecoder().decode([GatewaySOS].self, from: data) else { return }
            for entry in decoded where entry.status == "preluată" {
                guard let index = self?.sosRequests.firstIndex(where: { $0.id.uuidString == entry.sosId }) else { continue }
                self?.sosRequests[index].status = .acknowledged
            }
        }
    }

    private struct GatewaySOS: Decodable {
        let sosId: String
        let status: String
    }

    private func updateRSSI(eph: Data, rssi: Double) {
        guard let id = ephToMember[eph], var m = members[id] else { return }
        let before = m.proximity
        m.rssi = rssi
        m.lastBLESeenAt = .now
        m.proximity = Proximity.from(rssi: rssi)
        if m.proximity == .veryClose, before >= .far { recap.reunions += 1 }
        members[id] = m
    }

    private func updateRecapLines() {
        let longest = members.values.compactMap { member -> Double? in
            if demoMode, member.fix.map(SiteMap.contains) != true { return nil }
            return distance(to: member)
        }.max() ?? 0
        recap.longestLineMeters = max(recap.longestLineMeters, longest)
    }

    // MARK: - Live Activity

    func syncLiveActivity(force: Bool) {
        guard !sessionStopped, inMemorySend == nil, let group, let set = nextSet else { return }
        let n = nearestMember
        let state = ConstellationActivityAttributes.ContentState(
            nextSetArtist: set.artist, nextSetStage: "\(set.stage) • \(set.festival)",
            nextSetStart: set.start, nextSetEnd: set.end,
            nearestFriendName: n?.name, nearestFriendColorIndex: n?.colorIndex,
            nearestFriendDistanceMeters: n.flatMap { distance(to: $0) },
            nearestFriendProximity: n?.proximity.rawValue,
            nearestFriendFixAt: n?.fix?.timestamp,
            meetingPointLabel: meetingPoint?.label,
            meetingPointDistanceMeters: meetingPoint.flatMap { p in myFix.map { SiteMap.distance(($0.lat, $0.lon), (p.lat, p.lon)) } })
        liveActivity.sync(group: group.name, state: state,
                          staleDate: n?.fix?.timestamp.addingTimeInterval(Self.staleAfter), force: force)
    }

    // MARK: - Notifications

    private func notify(title: String, body: String) {
        guard inMemorySend == nil else { return }
        let c = UNMutableNotificationContent()
        c.title = title; c.body = body; c.sound = .default
        UNUserNotificationCenter.current().add(UNNotificationRequest(identifier: UUID().uuidString, content: c, trigger: nil))
    }

    // MARK: - Persistence (one JSON file, SPEC §6.2)

    private struct Saved: Codable {
        var me: Me?
        var group: GroupInfo?
        var sessionStopped: Bool?   // absent in previous versions
        var members: [Member]
        var messages: [ChatMessage]
        var meetingPoint: MeetingPoint?
        var recap: RecapStats
        var savedAt: Date
    }

    private static let fileURL = URL.documentsDirectory.appending(path: "constellation.json")

    /// Keep a real friend's last GPS position across rehearsals, including an app restart.
    private func groupMember(_ member: Member) -> Member {
        guard demoMode else { return member }
        var restored = member
        restored.fix = preDemoFixes[member.id]
        return restored
    }

    private func save() {
        guard inMemorySend == nil else { return }
        let realMembers = members.values.filter { !SimulatedFriends.ids.contains($0.id) }.map(groupMember)
        let s = Saved(me: me, group: group, sessionStopped: sessionStopped, members: realMembers,
                      messages: messages.filter { !$0.involvesSimulation && !localDemoMessages.contains($0.id) },
                      meetingPoint: meetingPoint.flatMap { SimulatedFriends.ids.contains($0.setBy) ? nil : $0 },
                      recap: groupRecap, savedAt: .now)
        try? JSONEncoder().encode(s).write(to: Self.fileURL, options: .atomic)
    }

    /// Packets carried for others, kept apart from the group file: iOS may kill a backgrounded app
    /// without warning, so this is written every 15 s when it changed.
    // ponytail: up to 15 s of fresh relays lost on a kill; write on every hold if that matters.
    private static let gossipURL = URL.documentsDirectory.appending(path: "gossip.bin")

    private func saveGossip(force: Bool = false) {
        guard inMemorySend == nil else { return }
        var persisted = gossip
        if demoMode {
            // Demo mode is transient. A relaunch must not advertise yesterday's start or positions.
            for p in gossip.held.values where (p.type == .demo || p.type == .loc) && crypto?.owns(p) == true {
                persisted.drop(p.id)
            }
        }
        let data = persisted.archive()
        guard force || data != savedGossip else { return }
        do {
            try data.write(to: Self.gossipURL, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            savedGossip = data
        } catch {}
    }

    private func load() {
        guard let data = try? Data(contentsOf: Self.fileURL),
              let s = try? JSONDecoder().decode(Saved.self, from: data) else { return }
        me = s.me
        // Night data auto-expires after 24 h (SPEC §6.10).
        guard Date.now.timeIntervalSince(s.savedAt) < 86400 else { return }
        group = s.group
        sessionStopped = group != nil && s.sessionStopped == true
        members = Dictionary(uniqueKeysWithValues: s.members.filter { !SimulatedFriends.ids.contains($0.id) }.map { var m = $0; m.proximity = .outOfRange; m.rssi = nil; return (m.id, m) })
        messages = s.messages.filter { !$0.involvesSimulation }
        meetingPoint = s.meetingPoint.flatMap { SimulatedFriends.ids.contains($0.setBy) ? nil : $0 }
        groupRecap = s.recap
    }

    private static func wholeSecond(_ d: Date) -> Date { Date(timeIntervalSince1970: d.timeIntervalSince1970.rounded(.down)) }
}

private extension ChatMessage {
    @MainActor var involvesSimulation: Bool {
        SimulatedFriends.ids.contains(from) || to.map(SimulatedFriends.ids.contains) == true
    }
}

private extension Payload {
    @MainActor var involvesSimulation: Bool {
        switch self {
        case .loc(let id, _, _, _), .ack(_, let id), .rsvp(_, let id, _):
            SimulatedFriends.ids.contains(id)
        case .msg(let message): message.involvesSimulation
        case .meet(let point): SimulatedFriends.ids.contains(point.setBy)
        default: false
        }
    }
}

/// Shows local notifications as banners even while the app is open.
final class NotificationPresenter: NSObject, UNUserNotificationCenterDelegate {
    static let shared = NotificationPresenter()

    nonisolated func userNotificationCenter(_ center: UNUserNotificationCenter, willPresent notification: UNNotification,
                                            withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void) {
        completionHandler([.banner, .sound])
    }
}
