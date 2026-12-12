import AVFoundation
import Foundation
import NearbyInteraction

/// UWB "final approach" (SPEC §6.7). Tokens travel as encrypted `niTok` packets over the mesh.
/// Handshake rule: send our token on start and whenever the peer's token changes (peer restarted).
/// While we search and are not ranging, our token is resent every few seconds, so a token lost
/// in the mesh or a peer that restarted its session never leaves both phones waiting forever.
@Observable
@MainActor
final class NearbyFinder: NSObject {
    enum State: Equatable { case idle, waiting, ranging, suspended, lost, unsupported, denied }

    private(set) var peer: UUID?
    private(set) var state: State = .idle
    private(set) var distance: Float?
    /// Horizontal angle to the peer in radians (0 = straight ahead), nil outside the direction cone.
    private(set) var azimuth: Float?
    /// The user has the Finder open. A passive session (someone is looking for us) ranges without
    /// the camera, so no camera prompt or camera light appears while the user is on another screen.
    private(set) var isActive = false
    /// What Camera Assistance still needs from the user before the arrow can lock, nil when nothing.
    private(set) var convergenceHint: String?
    /// Camera access is off: on iPhone 14 and later this means distance without an arrow.
    private(set) var cameraDenied = false

    /// (to, archived token) → sent by the store as a `niTok` packet.
    @ObservationIgnored var sendToken: ((UUID, Data) -> Void)?

    @ObservationIgnored private var session: NISession?
    @ObservationIgnored private var peerTokenData: Data?
    @ObservationIgnored private(set) var isSimulated = false
    /// Camera Assistance of the configuration the current session runs, nil before the first run.
    @ObservationIgnored private var runningAssist: Bool?
    /// AR setup failed during this search: retry without the camera until the next search.
    @ObservationIgnored private var cameraFailed = false
    @ObservationIgnored private var lastTokenSent = Date.distantPast
    @ObservationIgnored private var wanted: UUID?

    nonisolated static let resendInterval: TimeInterval = 8

    static var supportsDistance: Bool { NISession.deviceCapabilities.supportsPreciseDistanceMeasurement }
    static var supportsDirection: Bool { NISession.deviceCapabilities.supportsDirectionMeasurement }
    static var supportsCameraAssist: Bool { NISession.deviceCapabilities.supportsCameraAssistance }

    /// iPhone 14 and later report no UWB direction to a peer phone without Camera Assistance.
    private var wantsCamera: Bool {
        Self.supportsCameraAssist && isActive && !cameraFailed
            && AVCaptureDevice.authorizationStatus(for: .video) == .authorized
    }

    /// The session holds (or is about to hold) the camera through ARKit: a second camera user,
    /// such as the live preview, would interrupt it and freeze the arrow.
    var usesCamera: Bool { !isSimulated && isActive && (runningAssist ?? wantsCamera) }

    /// We start looking for `member` (the Finder is open).
    func start(with member: UUID) {
        guard Self.supportsDistance else { peer = member; state = .unsupported; return }
        isActive = true
        wanted = member
        if Self.supportsCameraAssist, AVCaptureDevice.authorizationStatus(for: .video) == .notDetermined {
            // Ask in context, before ranging starts, so the arrow is not lost to a later prompt.
            state = .waiting
            Task {
                _ = await AVCaptureDevice.requestAccess(for: .video)
                guard self.isActive, self.wanted == member else { return }
                self.begin(with: member)
            }
            return
        }
        begin(with: member)
    }

    private func begin(with member: UUID) {
        cameraDenied = Self.supportsCameraAssist
            && [.denied, .restricted].contains(AVCaptureDevice.authorizationStatus(for: .video))
        // A passive session for this peer ran without the camera: a fresh session (new token) adds it.
        if peer != member || session == nil || (runningAssist != nil && runningAssist != wantsCamera) {
            reset(for: member)
        }
        state = peerTokenData == nil ? .waiting : state
        sendMyToken()
    }

    /// A peer's token arrived. Starts a session if needed (they are looking for us).
    func receive(token data: Data, from member: UUID) {
        guard Self.supportsDistance, !isSimulated else { return }
        // Our own search for someone else is not interrupted by a third friend looking for us.
        if isActive, let peer, peer != member { return }
        if peer != member || session == nil { reset(for: member) }
        guard data != peerTokenData else { return }
        peerTokenData = data
        sendMyToken()
        run()
    }

    /// Called every few seconds by the store.
    func tick(now: Date = .now) {
        guard Self.shouldResend(active: isActive && !isSimulated, state: state,
                                lastSent: lastTokenSent, now: now), let peer else { return }
        if session == nil { reset(for: peer) }
        sendMyToken()
    }

    nonisolated static func shouldResend(active: Bool, state: State, lastSent: Date, now: Date) -> Bool {
        guard active, [.waiting, .lost].contains(state) else { return false }
        return now.timeIntervalSince(lastSent) >= resendInterval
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
        isActive = false
        wanted = nil
        session?.invalidate()
        session = nil
        peer = nil
        peerTokenData = nil
        runningAssist = nil
        cameraFailed = false
        convergenceHint = nil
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
        runningAssist = nil
        convergenceHint = nil
        distance = nil; azimuth = nil
        state = .waiting
    }

    private func sendMyToken() {
        guard let peer, let token = session?.discoveryToken,
              let data = try? NSKeyedArchiver.archivedData(withRootObject: token, requiringSecureCoding: true)
        else { return }
        lastTokenSent = .now
        sendToken?(peer, data)
    }

    private func run() {
        guard let session, let data = peerTokenData,
              let token = try? NSKeyedUnarchiver.unarchivedObject(ofClass: NIDiscoveryToken.self, from: data)
        else { return }
        let config = NINearbyPeerConfiguration(peerToken: token)
        if Self.supportsCameraAssist { config.isCameraAssistanceEnabled = wantsCamera }
        runningAssist = config.isCameraAssistanceEnabled
        session.run(config)
        if state != .ranging { state = .waiting }
    }
}

extension NearbyFinder: @MainActor NISessionDelegate {
    func session(_ session: NISession, didUpdate nearbyObjects: [NINearbyObject]) {
        guard session === self.session, let o = nearbyObjects.first else { return }
        state = .ranging
        distance = o.distance
        if let h = o.horizontalAngle {
            azimuth = h
            convergenceHint = nil
        } else if let d = o.direction {
            azimuth = asin(max(-1, min(1, d.x)))
        } else {
            azimuth = nil
        }
    }

    func session(_ session: NISession, didRemove nearbyObjects: [NINearbyObject], reason: NINearbyObject.RemovalReason) {
        guard session === self.session else { return }
        distance = nil; azimuth = nil
        if reason == .timeout { state = .lost; run(); return }
        // The peer closed its session. Searching: `tick` resends our token so it can come back.
        // Passive: nobody is looking any more, release the session.
        if isActive { state = .lost } else { stop() }
    }

    func sessionWasSuspended(_ session: NISession) {
        guard session === self.session else { return }
        state = .suspended
    }

    func sessionSuspensionEnded(_ session: NISession) {
        guard session === self.session else { return }
        state = .waiting
        run()
    }

    func session(_ session: NISession, didUpdateAlgorithmConvergence convergence: NIAlgorithmConvergence, for object: NINearbyObject?) {
        guard session === self.session else { return }
        switch convergence.status {
        case .converged:
            convergenceHint = nil
        case let .notConverged(reasons):
            if reasons.contains(.insufficientLighting) {
                convergenceHint = "E prea întuneric pentru cameră. Caută puțină lumină."
            } else if reasons.contains(.insufficientHorizontalSweep) {
                convergenceHint = "Mișcă telefonul încet stânga-dreapta."
            } else if reasons.contains(.insufficientVerticalSweep) {
                convergenceHint = "Mișcă telefonul încet sus-jos."
            } else {
                convergenceHint = "Fă câțiva pași, cu camera din spate spre coleg."
            }
        default:
            convergenceHint = nil
        }
    }

    func session(_ session: NISession, didInvalidateWith error: Error) {
        guard session === self.session else { return }
        self.session = nil
        if runningAssist == true, let peer {
            // Camera access or AR setup failed. Retry this search without the camera so distance
            // (and direction on phones that measure it without ARKit) stays available.
            cameraFailed = true
            reset(for: peer)
            sendMyToken()
            return
        }
        runningAssist = nil
        distance = nil; azimuth = nil
        if (error as? NIError)?.code == .userDidNotAllow { state = .denied; return }
        // Searching: `tick` builds a fresh session and resends. Passive: drop it.
        if isActive { state = .lost } else { stop() }
    }
}
