import ActivityKit
import SwiftUI
import WidgetKit

@main
struct ConstellationWidgetBundle: WidgetBundle {
    var body: some Widget {
        ConstellationLiveActivity()
    }
}

struct ConstellationLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ConstellationActivityAttributes.self) { context in
            let state = context.state
            VStack(alignment: .leading, spacing: 9) {
                HStack(spacing: 8) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text("URMĂTORUL SET").font(.caption.bold()).foregroundStyle(Nibiru.pinkText)
                        Text(state.nextSetArtist).font(.headline)
                        Text(state.nextSetStage.replacingOccurrences(of: "Nibiru", with: "NIBIRU"))
                            .font(.caption).foregroundStyle(Nibiru.textMuted)
                    }
                    Spacer(minLength: 0)
                    Text(timerInterval: min(.now, state.nextSetStart)...state.nextSetStart, countsDown: true)
                        .font(Nibiru.number(30))
                        .multilineTextAlignment(.trailing)
                        .frame(width: 108)
                }
                .lineLimit(1)
                .minimumScaleFactor(0.75)
                if state.nearestFriendName != nil || state.meetingPointLabel != nil {
                    Divider().overlay(Nibiru.separator)
                    ActivityDetails(state: state, isStale: context.isStale)
                }
            }
            .padding(.horizontal, 18)
            .padding(.vertical, 13)
            .foregroundStyle(Nibiru.text)
            .activityBackgroundTint(Nibiru.bg.opacity(0.86))
        } dynamicIsland: { context in
            let state = context.state
            let timer = min(Date.now, state.nextSetStart)...state.nextSetStart
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(state.nextSetArtist).font(.headline)
                        Text(state.nextSetStage.replacingOccurrences(of: "Nibiru", with: "NIBIRU"))
                            .font(.caption).foregroundStyle(Nibiru.textMuted)
                    }
                    .lineLimit(1)
                    .minimumScaleFactor(0.75)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(timerInterval: timer, countsDown: true)
                        .font(Nibiru.number(24)).multilineTextAlignment(.trailing)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    ActivityDetails(state: state, isStale: context.isStale)
                }
            } compactLeading: {
                HStack(spacing: 3) {
                    Image(systemName: "star.fill")
                        .foregroundStyle(Nibiru.star(state.nearestFriendColorIndex ?? 0))
                        .accessibilityLabel(state.nearestFriendName ?? "Constellation")
                    if let meters = state.nearestFriendDistanceMeters, !context.isStale {
                        Text(ActivityDetails.distance(meters)).font(.caption2.bold())
                    }
                }
            } compactTrailing: {
                Text(timerInterval: timer, countsDown: true)
                    .monospacedDigit().minimumScaleFactor(0.72).frame(width: 48)
            } minimal: {
                Image(systemName: "star.fill").foregroundStyle(Nibiru.pink).accessibilityLabel("Constellation")
            }
        }
    }
}
