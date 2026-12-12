import SwiftUI

/// "X propune" pop-up on Liquid Glass: a friend's meeting point with a time, answered with one tap.
/// "Mai târziu" only closes the card: the point stays on the map and in the bottom card.
struct ProposalOverlay: View {
    @Environment(ConstellationStore.self) private var store
    let point: MeetingPoint

    var body: some View {
        GeometryReader { geo in
            ZStack {
                Color.black.opacity(0.28).ignoresSafeArea()
                    .onTapGesture { later() }
                    .accessibilityLabel("Mai târziu")
                    .accessibilityAddTraits(.isButton)
                card.padding(.horizontal, Nibiru.Space.l)
                .frame(maxHeight: geo.size.height * 0.5, alignment: .center)
            }
        }
    }

    private var card: some View {
        let proposer = store.name(of: point.setBy)
        let color = Nibiru.star(store.colorIndex(of: point.setBy))
        return VStack(alignment: .leading, spacing: Nibiru.Space.m) {
            HStack(spacing: Nibiru.Space.s) {
                Text(String(proposer.prefix(1)))
                    .font(.system(size: 17, weight: .bold)).foregroundStyle(.white)
                    .frame(width: 40, height: 40)
                    .background(.black.opacity(0.35), in: .circle)
                    .overlay(Circle().stroke(color, lineWidth: 2.5))
                Text("\(proposer) propune")
                    .font(.system(size: 17, weight: .semibold)).foregroundStyle(.white.opacity(0.85))
            }
            Text(point.label)
                .font(.system(size: 30, weight: .bold)).foregroundStyle(.white)
                .lineLimit(2).minimumScaleFactor(0.7)
            Label(details, systemImage: "mappin")
                .font(.system(size: 15)).foregroundStyle(.white.opacity(0.65))
            HStack(spacing: Nibiru.Space.s) {
                Button("Vin") { withAnimation(.snappy) { store.answerProposal(going: true) } }
                    .foregroundStyle(Nibiru.onPink)
                    .glassEffect(.regular.tint(Nibiru.pink).interactive(), in: .capsule)
                Button("Nu vin") { withAnimation(.snappy) { store.answerProposal(going: false) } }
                    .foregroundStyle(.white)
                    .glassEffect(.regular.interactive(), in: .capsule)
                Button("Mai târziu") { later() }
                    .foregroundStyle(.white)
                    .glassEffect(.regular.interactive(), in: .capsule)
            }
            .font(.system(size: 17, weight: .bold))
            .buttonStyle(ProposalButtonStyle())
            .padding(.top, Nibiru.Space.xs)
            tally
        }
        .padding(Nibiru.Space.xl)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.regular, in: .rect(cornerRadius: Nibiru.Radius.lg))
    }

    /// Live count of the group's answers (the proposer counts as coming).
    private var tally: some View {
        let going = store.rsvps.values.filter { $0 }.count
        let notGoing = store.rsvps.count - going
        return HStack(spacing: Nibiru.Space.m) {
            Text("Vin \(going)").foregroundStyle(Nibiru.pink)
            Text("Nu vin \(notGoing)").foregroundStyle(.white.opacity(0.6))
        }
        .font(.system(size: 15, weight: .semibold))
        .monospacedDigit()
        .contentTransition(.numericText())
        .animation(.snappy, value: store.rsvps)
    }

    private func later() { withAnimation(.snappy) { store.pendingProposal = nil } }

    private var details: String {
        var parts = ["punct de întâlnire"]
        parts.append(point.at.map { $0.formatted(date: .omitted, time: .shortened) } ?? "acum")
        if let fix = store.myFix {
            parts.append(MapScreen.meters(SiteMap.distance((fix.lat, fix.lon), (point.lat, point.lon))))
        }
        return parts.joined(separator: " · ")
    }
}

private struct ProposalButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .padding(.horizontal, 18).frame(minHeight: 48)
            .opacity(configuration.isPressed ? 0.8 : 1)
    }
}
