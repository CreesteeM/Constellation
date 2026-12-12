import Foundation
import NearbyInteraction

/// UWB "final approach" (SPEC §6.7). Tokens travel as encrypted `niTok` packets over the mesh.
/// Handshake rule: send our token on start and whenever the peer's token changes (peer restarted).
@Observable
@MainActor
final class NearbyFinder: NSObject {
    enum State: Equatable { case idle, waiting, ranging, suspended, lost, unsupported, denied }

    private(set) var peer: UUID?
    private(set) var state: State = .idle
    private(set) var distance: Float?
    /// Horizontal angle to the peer in radians (0 = straight ahead), nil outside the direction cone.
    private(set) var azimuth: Float?
    var cameraAssist = false { didSet { if oldValue != cameraAssist { run() } } }

    /// (to, archived token) → sent by the store as a `niTok` packet.
    @ObservationIgnored var sendToken: ((UUID, Data) -> Void)?

    @ObservationIgnored private var session: NISession?
    @ObservationIgnored private var peerTokenData: Data?
    @ObservationIgnored private(set) var isSimulated = false

    static var supportsDistance: Bool { NISession.deviceCapabilities.supportsPreciseDistanceMeasurement }
    static var supportsDirection: Bool { NISession.deviceCapabilities.supportsDirectionMeasurement }
    static var supportsCameraAssist: Bool { NISession.deviceCapabilities.supportsCameraAssistance }

    /// We start looking for `member`.
    func start(with member: UUID) {
        guard Self.supportsDistance else { peer = member; state = .unsupported; return }
        if peer != member || session == nil { reset(for: member) }
        state = peerTokenData == nil ? .waiting : state
        sendMyToken()
    }

    /// A peer's token arrived. Starts a session if needed (they are looking for us).
    func receive(token data: Data, from member: UUID) {
        guard Self.supportsDistance else { return }
        if peer != member || session == nil { reset(for: member) }
        guard data != peerTokenData else { return }
        peerTokenData = data
        sendMyToken()
        run()
    }

    /// Demo: a simulated friend; distance/direction come from `simulate`.
    func startSimulated(_ member: UUID) {
        stop()
        peer = member
        isSimulated = true
        state = .waiting
    }

    func simulate(distance: Float, azimuth: Float?) {
        guard isSimulated else { return }
        state = .ranging
        self.distance = distance
        self.azimuth = azimuth
    }

    func stop() {
        isSimulated = false
        session?.invalidate()
        session = nil
        peer = nil
        peerTokenData = nil
        distance = nil; azimuth = nil
        state = .idle
    }

    private func reset(for member: UUID) {
        session?.invalidate()
        let s = NISession()
        s.delegate = self
        session = s
        peer = member
        peerTokenData = nil
        distance = nil; azimuth = nil
        state = .waiting
    }

    private func sendMyToken() {
        guard let peer, let token = session?.discoveryToken,
              let data = try? NSKeyedArchiver.archivedData(withRootObject: token, requiringSecureCoding: true)
        else { return }
        sendToken?(peer, data)
    }

    private func run() {
        guard let session, let data = peerTokenData,
              let token = try? NSKeyedUnarchiver.unarchivedObject(ofClass: NIDiscoveryToken.self, from: data)
        else { return }
        let config = NINearbyPeerConfiguration(peerToken: token)
        if Self.supportsCameraAssist { config.isCameraAssistanceEnabled = cameraAssist }
        session.run(config)
        if state != .ranging { state = .waiting }
    }
}

extension NearbyFinder: @MainActor NISessionDelegate {
    func session(_ session: NISession, didUpdate nearbyObjects: [NINearbyObject]) {
        guard let o = nearbyObjects.first else { return }
        state = .ranging
        distance = o.distance
        if let h = o.horizontalAngle {
            azimuth = h
        } else if let d = o.direction {
            azimuth = asin(max(-1, min(1, d.x)))
        } else {
            azimuth = nil
        }
    }

    func session(_ session: NISession, didRemove nearbyObjects: [NINearbyObject], reason: NINearbyObject.RemovalReason) {
        state = .lost
        distance = nil; azimuth = nil
        if reason == .timeout { run() }
    }

    func sessionWasSuspended(_ session: NISession) { state = .suspended }

    func sessionSuspensionEnded(_ session: NISession) { run() }

    func session(_ session: NISession, didInvalidateWith error: Error) {
        guard session === self.session else { return }
        if cameraAssist, (error as? NIError)?.code == .invalidARConfiguration, let peer {
            // Camera access or AR setup can fail on a device. Restart ranging without
            // assistance so the distance-only experience remains available.
            self.session = nil
            cameraAssist = false
            reset(for: peer)
            sendMyToken()
            return
        }
        self.session = nil
        let denied = (error as? NIError)?.code == .userDidNotAllow
        state = denied ? .denied : .lost
    }
}
