import CoreLocation
import UIKit

/// Own position via GPS — works without mobile data (SPEC §6.6, layer 1).
@MainActor
final class LocationService {
    var onFix: ((Fix) -> Void)?
    private var task: Task<Void, Never>?
    private var session: CLServiceSession?

    func start() {
        guard task == nil else { return }
        UIDevice.current.isBatteryMonitoringEnabled = true
        session = CLServiceSession(authorization: .whenInUse)
        task = Task { [weak self] in
            do {
                for try await update in CLLocationUpdate.liveUpdates(.otherNavigation) {
                    guard let loc = update.location else { continue }
                    let level = UIDevice.current.batteryLevel
                    self?.onFix?(Fix(lat: loc.coordinate.latitude, lon: loc.coordinate.longitude,
                                     accuracy: loc.horizontalAccuracy, timestamp: loc.timestamp,
                                     battery: level >= 0 ? Double(level) : nil))
                }
            } catch {}
        }
    }

    static var battery: Double? {
        let l = UIDevice.current.batteryLevel
        return l >= 0 ? Double(l) : nil
    }
}
