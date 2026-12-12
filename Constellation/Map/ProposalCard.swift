import SwiftUI

/// "X propune" pop-up: a friend's meeting point with a time, answered with one tap (Vin / Nu vin).
/// Answers from the rest of the group float underneath as tilted chips.
struct ProposalOverlay: View {
    @Environment(ConstellationStore.self) private var store
    let point: MeetingPoint

    var body: some View {
        let proposer = store.name(of: point.setBy)
        let color = store.colorIndex(of: point.setBy)

        ZStack {
            Color.black.opacity(0.55).ignoresSafeArea()
                .onTapGesture { store.pendingProposal = nil }
                .accessibilityLabel("Mai târziu")
                .accessibilityAddTraits(.isButton)

            VStack(spacing: Nibiru.Space.xl) {
                HStack(alignment: .top, spacing: Nibiru.Space.m) {
                    VStack(spacing: -6) {
                        StarBadge(initial: proposer, colorIndex: color, isMe: true)
                            .scaleEffect(2.1)
                            .frame(width: 80, height: 80)
                        Text(proposer)
                            .font(.system(size: 14, weight: .bold)).foregroundStyle(.black)
                            .padding(.horizontal, 10).padding(.vertical, 3)
                            .background(Nibiru.star(color), in: .rect(cornerRadius: 8))
                            .rotationEffect(.degrees(-3))
                    }
                    Text("Hai \(point.label.lowercased())?!")
                        .font(.system(size: 19, weight: .bold)).foregroundStyle(.white)
                        .padding(.horizontal, 18).padding(.vertical, 12)
                        .background(Nibiru.hotPink, in: .capsule)
                        .padding(.top, 14)
                    Spacer(minLength: 0)
                }

                card(proposer: proposer)

                answers
            }
            .padding(.horizontal, Nibiru.Space.xl)
        }
    }

    private func card(proposer: String) -> some View {
        VStack(alignment: .leading, spacing: Nibiru.Space.s) {
            Label("\(proposer) propune", systemImage: "star.fill")
                .font(.system(size: 15, weight: .bold)).foregroundStyle(Nibiru.hotPink)
            Text(point.label)
                .nibiruDisplay(34).foregroundStyle(.black)
                .lineLimit(2).minimumScaleFactor(0.6)
            Label(details, systemImage: "mappin")
                .font(.system(size: 15)).foregroundStyle(.black.opacity(0.55))
            HStack(spacing: Nibiru.Space.s) {
                Button("Vin") { withAnimation(.snappy) { store.answerProposal(going: true) } }
                    .font(.system(size: 17, weight: .bold)).foregroundStyle(Nibiru.onPink)
                    .padding(.horizontal, 26).frame(minHeight: 48)
                    .background(Nibiru.pink, in: .capsule)
                Button("Nu vin") { withAnimation(.snappy) { store.answerProposal(going: false) } }
                    .font(.system(size: 17, weight: .bold)).foregroundStyle(.black.opacity(0.7))
                    .padding(.horizontal, 22).frame(minHeight: 48)
                    .background(Color.black.opacity(0.07), in: .capsule)
            }
            .buttonStyle(.plain)
            .padding(.top, Nibiru.Space.s)
        }
        .padding(Nibiru.Space.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.white, in: .rect(cornerRadius: Nibiru.Radius.base))
        .rotationEffect(.degrees(-1))
    }

    private var details: String {
        var parts = ["punct de întâlnire"]
        parts.append(point.at.map { $0.formatted(date: .omitted, time: .shortened) } ?? "acum")
        if let fix = store.myFix {
            parts.append(MapScreen.meters(SiteMap.distance((fix.lat, fix.lon), (point.lat, point.lon))))
        }
        return parts.joined(separator: " · ")
    }

    /// Everyone who answered except the proposer (who is implicitly coming).
    private var answers: some View {
        let others = store.rsvps.filter { $0.key != point.setBy }.sorted { $0.key.uuidString < $1.key.uuidString }
        return HStack(spacing: Nibiru.Space.m) {
            ForEach(Array(others.enumerated()), id: \.element.key) { i, entry in
                let c = store.colorIndex(of: entry.key)
                HStack(spacing: 6) {
                    StarBadge(initial: store.name(of: entry.key), colorIndex: c).scaleEffect(0.8)
                    Text(entry.value ? "vin ✓" : "nu vin").font(.system(size: 16, weight: .bold))
                }
                .foregroundStyle(.black)
                .padding(.leading, 4).padding(.trailing, 12).padding(.vertical, 4)
                .background(Nibiru.star(c).opacity(entry.value ? 1 : 0.5), in: .capsule)
                .rotationEffect(.degrees(i.isMultiple(of: 2) ? -5 : 4))
                .transition(.scale.combined(with: .opacity))
            }
        }
        .frame(minHeight: 40)
        .animation(.spring(response: 0.4, dampingFraction: 0.7), value: store.rsvps)
    }
}
