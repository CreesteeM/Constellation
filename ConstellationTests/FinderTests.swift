import Foundation
import Testing
@testable import Constellation

struct FinderTests {
    @Test func needleCrossesNorthByTheShortestArc() {
        let degrees = Double.pi / 180
        let forward = FinderDial.heading(from: 179 * degrees, toward: -179 * degrees)
        let backward = FinderDial.heading(from: -179 * degrees, toward: 179 * degrees)
        #expect(abs(forward - 181 * degrees) < 0.0001)
        #expect(abs(backward + 181 * degrees) < 0.0001)
        #expect(abs(FinderDial.heading(from: forward, toward: -179 * degrees) - forward) < 0.0001)
    }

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
