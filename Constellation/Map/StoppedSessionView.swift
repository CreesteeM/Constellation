import SwiftUI

struct StoppedSessionView: View {
    @Environment(ConstellationStore.self) private var store

    var body: some View {
        ScrollView {
            VStack(spacing: Nibiru.Space.xl) {
                Image(systemName: "power")
                    .font(.system(size: 42, weight: .medium))
                    .foregroundStyle(Nibiru.pink)
                    .frame(width: 104, height: 104)
                    .background(Nibiru.pink.opacity(0.13), in: .circle)
                    .accessibilityHidden(true)

                VStack(spacing: Nibiru.Space.m) {
                    if let group = store.group { NibiruCaption(text: group.name) }
                    Text("Sesiune oprită")
                        .nibiruDisplay(30)
                        .accessibilityAddTraits(.isHeader)
                    Text("Nu mai distribui locația. Conexiunile cu prietenii și Live Activity sunt oprite.")
                        .foregroundStyle(Nibiru.textMuted)
                    Text("Rămâi în grup și îți păstrezi mesajele.")
                        .font(.subheadline)
                }

                Button("Reia sesiunea", systemImage: "play.fill") { store.resumeSession() }
                    .buttonStyle(.nibiruPink)
                    .padding(.top, Nibiru.Space.s)
            }
            .multilineTextAlignment(.center)
            .padding(Nibiru.Space.xl)
            .frame(maxWidth: 450)
            .frame(maxWidth: .infinity)
        }
        .defaultScrollAnchor(.center)
        .background {
            RadialGradient(colors: [Nibiru.purple.opacity(0.24), Nibiru.bg],
                           center: .top, startRadius: 0, endRadius: 460)
                .ignoresSafeArea()
        }
    }
}
