import ActivityKit
import SwiftUI
import WidgetKit

@main
struct ConstellationWidgetBundle: WidgetBundle {
    var body: some Widget {
        ConstellationLiveActivity()
    }
}

// Placeholder UI — agent E replaces it per SPEC §7.4 (Live Activity / Dynamic Island).
struct ConstellationLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: ConstellationActivityAttributes.self) { context in
            HStack {
                VStack(alignment: .leading) {
                    Text("URMĂTORUL SET").font(.caption.bold()).foregroundStyle(Nibiru.pinkText)
                    Text(context.state.nextSetArtist).bold().foregroundStyle(Nibiru.text)
                }
                Spacer()
                Text(timerInterval: Date.now...max(Date.now, context.state.nextSetStart), countsDown: true)
                    .font(Nibiru.number(28))
                    .foregroundStyle(Nibiru.text)
                    .frame(width: 96)
            }
            .padding()
            .activityBackgroundTint(.black.opacity(0.8))
        } dynamicIsland: { context in
            DynamicIsland {
                DynamicIslandExpandedRegion(.leading) { Text(context.state.nextSetArtist) }
                DynamicIslandExpandedRegion(.trailing) {
                    Text(timerInterval: Date.now...max(Date.now, context.state.nextSetStart), countsDown: true)
                        .monospacedDigit()
                }
            } compactLeading: {
                Image(systemName: "star.fill").foregroundStyle(Nibiru.pink)
            } compactTrailing: {
                Text(timerInterval: Date.now...max(Date.now, context.state.nextSetStart), countsDown: true)
                    .monospacedDigit()
                    .frame(width: 44)
            } minimal: {
                Image(systemName: "star.fill").foregroundStyle(Nibiru.pink)
            }
        }
    }
}
