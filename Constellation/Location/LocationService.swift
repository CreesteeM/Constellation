import CoreLocation
import UIKit

/// Own position via GPS — works without mobile data (SPEC §6.6, layer 1).
@MainActor
final class LocationService {
    var onFix: ((Fix) -> Void)?
    private var task: Task<Void, Never>?
    private var session: CLServiceSession?
    /// Keeps live updates flowing in the background with when-in-use auth (SPEC §6.1).
    /// Must be created while in the foreground; needs the `location` background mode.
    private var background: CLBackgroundActivitySession?
    private var runID: UUID?

    func start() {
        guard task == nil else { return }
        let runID = UUID()
        self.runID = runID
        UIDevice.current.isBatteryMonitoringEnabled = true
        session = CLServiceSession(authorization: .whenInUse)
        background = CLBackgroundActivitySession()
        task = Task { [weak self] in
            do {
                for try await update in CLLocationUpdate.liveUpdates(.otherNavigation) {
                    guard !Task.isCancelled, let self, self.runID == runID else { break }
                    guard let loc = update.location else { continue }
                    let level = UIDevice.current.batteryLevel
                    self.onFix?(Fix(lat: loc.coordinate.latitude, lon: loc.coordinate.longitude,
                                    accuracy: loc.horizontalAccuracy, timestamp: loc.timestamp,
                                    battery: level >= 0 ? Double(level) : nil))
                }
            } catch {}
            guard let self, self.runID == runID else { return }
            self.endRun(runID)
        }
    }

    /// Ends location collection and its background activity when the person leaves the group.
    func stop() {
        let task = self.task
        self.task = nil
        runID = nil
        task?.cancel()
        endSessions()
    }

    private func endRun(_ runID: UUID) {
        guard self.runID == runID else { return }
        self.runID = nil
        task = nil
        endSessions()
    }

    private func endSessions() {
        session?.invalidate()
        session = nil
        background?.invalidate()
        background = nil
        UIDevice.current.isBatteryMonitoringEnabled = false
    }

    static var battery: Double? {
        let l = UIDevice.current.batteryLevel
        return l >= 0 ? Double(l) : nil
    }
}
