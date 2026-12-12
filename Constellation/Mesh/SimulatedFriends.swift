import CoreGraphics
import Foundation

/// Demo fallback, level 2 (SPEC §8.5): fictive friends that produce real encrypted packets and inject
/// them into the same receive path BLE uses (decode → gossip → decrypt → store). Works in the
/// simulator (no Bluetooth) and on a single iPhone.
@MainActor
final class SimulatedFriends {
    struct Friend {
        let id: UUID
        let name: String
        let color: UInt8
        let eph = Data.random(8)
        var at: CGPoint                 // site point
        var route: [CGPoint]
        var leg = 0
        var hops: UInt8 = 0
        var frozenFixAge: TimeInterval?  // stale friend: never moves, old fix
        var target: CGPoint?            // walking to me or to the meeting point
    }

    static let ids: Set<UUID> = [mihaiId, ioanaId, raduId, biancaId]
    private static let mihaiId = UUID(uuidString: "5EED0000-0000-4000-8000-00000000A001")!
    private static let ioanaId = UUID(uuidString: "5EED0000-0000-4000-8000-00000000A002")!
    private static let raduId = UUID(uuidString: "5EED0000-0000-4000-8000-00000000A003")!
    private static let biancaId = UUID(uuidString: "5EED0000-0000-4000-8000-00000000A004")!

    // Demo knobs.
    static let walkSpeed = 6.0          // m/s on the map, fast enough to see during a pitch
    static let approachSpeed = 1.2      // m/s in final approach
    static let approachStartMeters = 25.0 // about 20 s to reunion at approachSpeed
    static let broadcastInterval = 75  // seconds between varied demo messages
    private static let broadcasts: [(id: UUID, preset: Preset)] = [
        (mihaiId, .atStage), (raduId, .needWater), (biancaId, .imOK),
    ]
    static var metersPerPoint: Double { SiteMap.metersPerPixel }

    private let crypto: GroupCrypto
    private let inject: (Data) -> Void
    private let rssi: (Data, Double) -> Void
    private let myPoint: () -> CGPoint?
    private let finder: NearbyFinder

    private var friends: [UUID: Friend]
    private var approaching: UUID?
    private var timer: Timer?
    private var tick = 0

    init(crypto: GroupCrypto, finder: NearbyFinder,
         inject: @escaping (Data) -> Void, rssi: @escaping (Data, Double) -> Void, myPoint: @escaping () -> CGPoint?) {
        self.crypto = crypto; self.finder = finder
        self.inject = inject; self.rssi = rssi; self.myPoint = myPoint
        let poi = SiteMap.poi
        friends = [
            Self.mihaiId: Friend(id: Self.mihaiId, name: "Mihai", color: 1, at: poi("Nibiru Arena"),
                                 route: [poi("Nibiru Arena"), poi("Muzeul Planetelor"), poi("Roata panoramică"),
                                         poi("Berăria Nibiru by Ursus"), poi("Parc de distracții"), poi("Nibiru Central Stage"),
                                         poi("Nibiru Space Theatre"), poi("The Fool Stand-up Comedy"), poi("Hype Play")],
                                 hops: 1),   // arrives through one stranger's phone: the map shows the relay spark
            Self.ioanaId: Friend(id: Self.ioanaId, name: "Ioana", color: 2, at: poi("Berăria Nibiru by Ursus"),
                                 route: [], hops: 2, frozenFixAge: 12 * 60),
            Self.raduId: Friend(id: Self.raduId, name: "Radu", color: 3, at: poi("Acces rapid N"),
                                route: [poi("Parc de distracții"), poi("Berăria Nibiru by Ursus"), poi("Acces rapid N")]),
            Self.biancaId: Friend(id: Self.biancaId, name: "Bianca", color: 5, at: poi("Hype Play"),
                                  route: [poi("Nibiru Space Theatre"), poi("Eclipse Music Spot"), poi("Hype Play")]),
        ]
        timer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            MainActor.assumeIsolated { self?.step() }
        }
        for f in friends.values { sendLocation(f) }
        proposeSoon()
    }

    func stop() {
        timer?.invalidate()
        timer = nil
    }

    func contains(_ id: UUID) -> Bool { friends[id] != nil }

    /// A message from me: the addressed (or first) friend acks and answers.
    func react(to msg: ChatMessage) {
        guard let f = friends[msg.to ?? Self.mihaiId], f.frozenFixAge == nil else { return }
        send(.ack(messageId: msg.id, by: f.id), from: f)
        let reply: Preset = switch msg.preset {
        case .whereAreYou: .atStage
        case .needWater: .comeHere
        case .meetAtPin: .imOK
        case .comeHere: .imOK
        default: .imOK
        }
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(3))
            guard let self, let f = self.friends[f.id] else { return }
            self.send(.msg(ChatMessage(id: UUID(), from: f.id, to: nil, preset: reply, timestamp: Self.now())), from: f)
        }
    }

    /// Mihai heads to a new meeting point.
    func meetingPointChanged(_ p: MeetingPoint) {
        friends[Self.mihaiId]?.target = SiteMap.point(lat: p.lat, lon: p.lon)
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(2))
            guard let self, let f = self.friends[Self.mihaiId] else { return }
            self.send(.rsvp(point: p.timestamp, by: f.id, going: true), from: f)
        }
    }

    /// Demo: Mihai proposes the Ferris wheel in 15 min, so the proposal pop-up shows on one phone.
    private func proposeSoon() {
        Task { [weak self] in
            try? await Task.sleep(for: .seconds(10))
            guard let self, self.timer != nil, let f = self.friends[Self.mihaiId] else { return }
            let wheel = SiteMap.poi("Roata panoramică")
            let c = SiteMap.coordinate(wheel)
            self.friends[f.id]?.target = wheel
            self.send(.meet(MeetingPoint(lat: c.latitude, lon: c.longitude, label: "La roata mare", setBy: f.id,
                                         timestamp: Self.now(), at: Self.now().addingTimeInterval(15 * 60))), from: f)
        }
    }

    /// "Găsește-l" on a simulated friend: they walk towards me; the UWB arrow is simulated.
    func approach(_ id: UUID) {
        guard var f = friends[id] else { return }
        approaching = id
        finder.startSimulated(id)
        if let me = myPoint() {
            let dx = f.at.x - me.x, dy = f.at.y - me.y
            let bearing = hypot(dx, dy) > 0 ? atan2(dx, -dy) : .pi / 4 - SiteMap.upBearingDeg * .pi / 180
            let radius = Self.approachStartMeters / Self.metersPerPoint
            f.at = CGPoint(x: me.x + sin(bearing) * radius, y: me.y - cos(bearing) * radius)
            f.target = me
            friends[id] = f
            sendLocation(f)
            feedFinder(f, me: me, meters: distance(f.at, me))
        }
    }

    func stopApproach() { approaching = nil }

    // MARK: - Private

    private func step() {
        tick += 1
        let me = myPoint()
        for id in friends.keys {
            let isApproaching = id == approaching
            guard var f = friends[id], f.frozenFixAge == nil || isApproaching else { continue }
            if isApproaching, let me {
                f.target = me
            }
            let speed = isApproaching && distance(f.at, me) < 40 ? Self.approachSpeed : Self.walkSpeed
            let goal = f.target ?? (f.route.isEmpty ? f.at : f.route[f.leg % f.route.count])
            let stopAt = isApproaching ? 0.6 / Self.metersPerPoint : 2
            let d = hypot(goal.x - f.at.x, goal.y - f.at.y)
            let stepPts = speed / Self.metersPerPoint
            if d <= max(stepPts, stopAt) {
                if !isApproaching {
                    if f.target != nil { f.target = nil } else { f.leg += 1 }
                }
                if d > stopAt { f.at = goal }
            } else {
                f.at.x += (goal.x - f.at.x) / d * stepPts
                f.at.y += (goal.y - f.at.y) / d * stepPts
            }
            friends[id] = f

            // Bluetooth "hot/cold" from map distance (~30 m radius).
            let meters = distance(f.at, me)
            if meters < 35 { rssi(f.eph, -45 - meters * 1.3) }
            if isApproaching { feedFinder(f, me: me, meters: meters) }
            if tick % (isApproaching ? 2 : 5) == 0 { sendLocation(f) }
        }
        if tick % Self.broadcastInterval == 0 {
            let broadcast = Self.broadcasts[(tick / Self.broadcastInterval - 1) % Self.broadcasts.count]
            if let f = friends[broadcast.id] {
                send(.msg(ChatMessage(id: UUID(), from: f.id, to: nil, preset: broadcast.preset, timestamp: Self.now())), from: f)
            }
        }
        if tick % 30 == 0, let f = friends[Self.ioanaId] { sendLocation(f) }
    }

    private func feedFinder(_ f: Friend, me: CGPoint?, meters: Double) {
        let rangingLimit = NearbyFinder.supportsCameraAssist ? 60.0 : 30.0
        guard let me else { return }
        // ponytail: bearing relative to map north (no compass); real UWB gives device-relative direction.
        let az = atan2(f.at.x - me.x, -(f.at.y - me.y))
        // Demo reads are deliberately capped so the Finder has a useful first reading right away;
        // Demo always supplies a bearing so the arrow can be tested away from the grounds.
        // Camera Assistance only extends the simulated ranging distance.
        finder.simulate(distance: Float(min(meters, rangingLimit)),
                        azimuth: meters > 0.3 ? Float(az) : nil)
    }

    private func distance(_ a: CGPoint, _ b: CGPoint?) -> Double {
        guard let b else { return .infinity }
        return hypot(a.x - b.x, a.y - b.y) * Self.metersPerPoint
    }

    private func sendLocation(_ f: Friend) {
        let c = SiteMap.coordinate(f.at)
        // Ioana stays stale except while explicitly demonstrating a reunion with her.
        let fixAge = f.id == approaching ? 0 : (f.frozenFixAge ?? 0)
        let fix = Fix(lat: c.latitude, lon: c.longitude, accuracy: 6,
                      timestamp: .now.addingTimeInterval(-fixAge), battery: f.frozenFixAge == nil ? 0.64 : 0.11)
        send(.loc(memberId: f.id, name: f.name, color: f.color, fix: fix), from: f)
    }

    private func send(_ payload: Payload, from f: Friend) {
        guard var p = try? crypto.packet(payload, sender: f.eph) else { return }
        p.ttl -= min(f.hops, p.ttl - 1)          // arrives "through" N phones
        inject(p.encoded)
    }

    private static func now() -> Date { Date(timeIntervalSince1970: Date.now.timeIntervalSince1970.rounded(.down)) }
}
