import Foundation
import Testing
@testable import Constellation

struct FinderTests {
    /// Our token is resent only while we search and have no ranging yet, and not more often than the interval.
    @Test func tokenResendRules() {
        let t0 = Date(timeIntervalSince1970: 1_800_000_000)
        let later = t0.addingTimeInterval(NearbyFinder.resendInterval)
        let soon = t0.addingTimeInterval(NearbyFinder.resendInterval - 1)

        #expect(NearbyFinder.shouldResend(active: true, state: .waiting, lastSent: t0, now: later))
        #expect(NearbyFinder.shouldResend(active: true, state: .lost, lastSent: t0, now: later))
        #expect(!NearbyFinder.shouldResend(active: true, state: .waiting, lastSent: t0, now: soon))
        #expect(!NearbyFinder.shouldResend(active: false, state: .waiting, lastSent: t0, now: later))
        for state in [NearbyFinder.State.ranging, .idle, .suspended, .denied, .unsupported] {
            #expect(!NearbyFinder.shouldResend(active: true, state: state, lastSent: t0, now: later))
        }
    }
}
