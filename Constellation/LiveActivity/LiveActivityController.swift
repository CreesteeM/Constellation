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
        generation += 1
        let currentGeneration = generation
        let content = ActivityContent(state: state, staleDate: staleDate)
        if activity == nil {
            activity = Activity<ConstellationActivityAttributes>.activities.first
        }
        guard let activity, activity.activityState == .active else {
            let attrs = ConstellationActivityAttributes(groupName: group, festivalName: "NIBIRU", festivalTintHex: "FFA0D1")
            self.activity = try? Activity.request(attributes: attrs, content: content, pushType: nil)
            lastState = state; lastPush = .now
            return
        }
        let setChanged = lastState?.nextSetStart != state.nextSetStart
        guard state != lastState, force || setChanged || Date.now.timeIntervalSince(lastPush) > 10 else { return }
        lastState = state; lastPush = .now
        let id = activity.id
        let previous = operation
        operation = Task {
            await previous?.value
            guard self.generation == currentGeneration,
                  let activity = Self.find(id), activity.activityState == .active else { return }
            await activity.update(content)
        }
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
