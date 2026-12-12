import ActivityKit
import Foundation

/// Local Live Activity, no push (SPEC §6.8). Countdown runs on its own via Text(timerInterval:);
/// we only push nearest-friend / meeting-point changes, throttled.
@MainActor
final class LiveActivityController {
    private var activity: Activity<ConstellationActivityAttributes>?
    private var lastState: ConstellationActivityAttributes.ContentState?
    private var lastPush = Date.distantPast
    private var operation: Task<Void, Never>?
    private var generation = 0

    func sync(group: String, state: ConstellationActivityAttributes.ContentState, staleDate: Date?, force: Bool) {
        guard ActivityAuthorizationInfo().areActivitiesEnabled else { return }
        let content = ActivityContent(state: state, staleDate: staleDate)
        if activity == nil {
            activity = Activity<ConstellationActivityAttributes>.activities.first
        }
        guard let activity, activity.activityState == .active || activity.activityState == .stale else {
            let attrs = ConstellationActivityAttributes(groupName: group, festivalName: "NIBIRU", festivalTintHex: "FFA0D1")
            self.activity = try? Activity.request(attributes: attrs, content: content, pushType: nil)
            lastState = state; lastPush = .now
            return
        }
        guard Self.shouldUpdate(from: lastState, to: state, elapsed: Date.now.timeIntervalSince(lastPush),
                                force: force) else { return }
        // A throttled refresh must not cancel an update that is already queued.
        generation += 1
        let currentGeneration = generation
        lastState = state; lastPush = .now
        let id = activity.id
        let previous = operation
        operation = Task {
            await previous?.value
            guard self.generation == currentGeneration,
                  let activity = Self.find(id), activity.activityState == .active || activity.activityState == .stale else { return }
            await activity.update(content)
        }
    }

    static func shouldUpdate(from previous: ConstellationActivityAttributes.ContentState?,
                             to state: ConstellationActivityAttributes.ContentState,
                             elapsed: TimeInterval, force: Bool) -> Bool {
        guard let previous else { return true }
        guard previous != state else { return false }
        return force || elapsed >= 10 || previous.nextSetStart != state.nextSetStart
            || previous.nearestFriendName != state.nearestFriendName
    }

    func end() {
        generation += 1
        let previous = operation
        let activityIDs = Activity<ConstellationActivityAttributes>.activities.map(\.id)
        activity = nil
        lastState = nil
        operation = Task.detached {
            await previous?.value
            for id in activityIDs {
                await Self.find(id)?.end(nil, dismissalPolicy: .immediate)
            }
        }
    }

    nonisolated private static func find(_ id: String) -> Activity<ConstellationActivityAttributes>? {
        Activity<ConstellationActivityAttributes>.activities.first { $0.id == id }
    }
}
