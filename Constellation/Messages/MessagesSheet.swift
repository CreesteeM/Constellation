import SwiftUI

/// Quick preset messages over the mesh (SPEC F6). No free text in v1.
struct MessagesSheet: View {
    @Environment(ConstellationStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Binding var recipient: UUID?
    @State private var showSOS = false

    var body: some View {
        VStack(spacing: 0) {
            HStack {
                Text("Mesaje").nibiruDisplay(28)
                Spacer()
                Menu {
                    Button("Toată constelația") { recipient = nil }
                    ForEach(store.sortedMembers) { m in Button(m.name) { recipient = m.id } }
                } label: {
                    Label("Către: \(recipient.map { store.name(of: $0) } ?? "toți")", systemImage: "chevron.down")
                        .font(.system(size: 14, weight: .semibold)).foregroundStyle(Nibiru.text)
                        .padding(.horizontal, 14).padding(.vertical, 8)
                        .glassEffect(.regular.interactive(), in: .capsule)
                }
                Button("Închide", systemImage: "xmark") { dismiss() }
                    .labelStyle(.iconOnly).font(.system(size: 14, weight: .bold))
                    .frame(width: 40, height: 40).glassEffect(.regular.interactive(), in: .circle)
                    .accessibilityLabel("Închide mesajele")
            }
            .padding(Nibiru.Space.xl)

            Button { showSOS = true } label: {
                Label("Cere ajutorul personalului", systemImage: "cross.case.fill")
                    .font(.system(size: 16, weight: .bold))
                    .foregroundStyle(.white)
                    .frame(maxWidth: .infinity, minHeight: 52)
                    .background(Color(red: 0.78, green: 0.08, blue: 0.22), in: .capsule)
            }
            .padding(.horizontal, Nibiru.Space.l)

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: Nibiru.Space.m) {
                        if store.messages.isEmpty {
                            Text("Niciun mesaj încă. Ce trimiți ajunge prin telefoanele din jur, chiar fără semnal.")
                                .font(.system(size: 15)).foregroundStyle(Nibiru.textMuted)
                                .multilineTextAlignment(.center).padding(.top, 40)
                        }
                        ForEach(store.messages) { bubble($0).id($0.id) }
                    }
                    .padding(.horizontal, Nibiru.Space.l)
                }
                .onAppear { proxy.scrollTo(store.messages.last?.id, anchor: .bottom) }
                .onChange(of: store.messages.count) { withAnimation { proxy.scrollTo(store.messages.last?.id, anchor: .bottom) } }
            }

            ScrollView(.horizontal, showsIndicators: false) {
                ScrollView(.horizontal, showsIndicators: false) {
                    GlassEffectContainer(spacing: 6) {
                        HStack(spacing: 6) {
                            ForEach(Preset.allCases, id: \.self) { p in
                                GlassChip(title: p.text) { store.send(p, to: recipient) }
                            }
                        }
                        .padding(.horizontal, Nibiru.Space.l)
                        .padding(.vertical, Nibiru.Space.m)
                    }
                }
            }
        }
        .background(StarfieldBackground(starCount: 50))
        .presentationDetents([.large])
        .onAppear { store.markMessagesRead() }
        .onChange(of: store.messages.count) { store.markMessagesRead() }
        .sheet(isPresented: $showSOS) { SOSRequestSheet() }
    }

    @ViewBuilder
    private func bubble(_ m: ChatMessage) -> some View {
        let mine = m.from == store.me?.id
        let meta = mine ? "\(m.timestamp.ageText()) • \(store.sentStatus(m))"
            : "\(m.timestamp.ageText()) • \(m.hops == 0 ? "direct" : "prin \(m.hops) \(m.hops == 1 ? "telefon" : "telefoane")")"
        VStack(alignment: mine ? .trailing : .leading, spacing: 4) {
            if !mine {
                Text(store.name(of: m.from)).font(.system(size: 12, weight: .bold))
                    .foregroundStyle(Nibiru.star(store.colorIndex(of: m.from)))
            }
            Text(m.preset.text)
                .font(.system(size: 16, weight: .semibold))
                .foregroundStyle(mine ? .black : Nibiru.text)
                .padding(.horizontal, 14).padding(.vertical, 10)
                .background(mine ? Nibiru.pink : Nibiru.card, in: .rect(cornerRadius: Nibiru.Radius.sm))
                .overlay(alignment: .leading) {
                    if !mine { Capsule().fill(Nibiru.star(store.colorIndex(of: m.from))).frame(width: 3).padding(.vertical, 8) }
                }
            Text(m.to != nil ? "\(meta) • privat" : meta).font(.system(size: 11)).foregroundStyle(Nibiru.textMuted)
        }
        .frame(maxWidth: .infinity, alignment: mine ? .trailing : .leading)
    }
}
