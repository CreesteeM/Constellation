import SwiftUI

/// Shared by the Lock Screen and expanded Dynamic Island. ActivityKit supplies the stale flag.
struct ActivityDetails: View {
    let state: ConstellationActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 5) {
            if let name = state.nearestFriendName {
                HStack(spacing: 6) {
                    Image(systemName: "star.fill")
                        .foregroundStyle(Nibiru.star(state.nearestFriendColorIndex ?? 0))
                        .accessibilityHidden(true)
                    Text(name).bold()
                    if isStale {
                        Text("Semnal pierdut").foregroundStyle(Nibiru.pinkText)
                    } else if let meters = state.nearestFriendDistanceMeters {
                        Text("·  \(Self.distance(meters))")
                    } else if let proximity {
                        Text(proximity)
                    }
                    Spacer(minLength: 0)
                    if let fix = state.nearestFriendFixAt {
                        Text("acum \(fix, style: .relative)")
                            .foregroundStyle(Nibiru.textMuted)
                            .multilineTextAlignment(.trailing)
                    }
                }
                .accessibilityElement(children: .combine)
            }
            if let label = state.meetingPointLabel {
                HStack(spacing: 6) {
                    Image(systemName: "mappin.circle.fill")
                        .foregroundStyle(Nibiru.pink)
                        .accessibilityLabel("Întâlnire")
                    Text(label)
                    Spacer(minLength: 0)
                    if let meters = state.meetingPointDistanceMeters {
                        Text(Self.distance(meters)).foregroundStyle(Nibiru.textMuted)
                    }
                }
                .accessibilityElement(children: .combine)
            }
        }
        .font(.subheadline)
        .lineLimit(1)
        .minimumScaleFactor(0.78)
        .privacySensitive()
        .environment(\.locale, Locale(identifier: "ro_RO"))
    }

    private var proximity: String? {
        switch state.nearestFriendProximity {
        case "veryClose": "Foarte aproape"
        case "near": "Aproape"
        case "far": "Departe"
        default: nil
        }
    }

    static func distance(_ meters: Double) -> String {
        if meters < 1 { return "sub 1 m" }
        if meters < 1000 { return "\(Int(meters.rounded())) m" }
        let km = (meters / 1000).formatted(.number.precision(.fractionLength(1)).locale(Locale(identifier: "ro_RO")))
        return "\(km) km"
    }
}
