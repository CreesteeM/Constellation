import SwiftUI

/// Quick presets and short messages over the mesh (SPEC F6).
struct MessagesSheet: View {
    @Environment(ConstellationStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Binding var recipient: UUID?
    @State private var showSOS = false
    @State private var draft = ""
    private static let quickReplies: [Preset] = [
        .atStage, .whereAreYou, .imOK, .meetAtPin, .needWater, .lowBattery, .goingHome, .comeHere
    ]

    private var canSend: Bool { !draft.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }
    private var arrival: Animation? {
        reduceMotion ? nil : .spring(duration: 0.32, bounce: 0.16)
    }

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
                        .lineLimit(1).minimumScaleFactor(0.8)
                        .contentTransition(.opacity)
                        .animation(arrival, value: recipient)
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
                    .frame(maxWidth: .infinity, minHeight: 48)
                    .background(LinearGradient(colors: [Color(hex: 0xAD1436), Color(hex: 0x891027)],
                                               startPoint: .leading, endPoint: .trailing), in: .capsule)
                    .overlay { Capsule().stroke(Nibiru.danger.opacity(0.55), lineWidth: 1) }
            }
            .padding(.horizontal, Nibiru.Space.l)

            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(spacing: Nibiru.Space.m) {
                        ForEach(store.messages) { message in
                            bubble(message)
                                .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(
                                    scale: 0.84, anchor: message.from == store.me?.id ? .bottomTrailing : .bottomLeading)))
                                .id(message.id)
                        }
                    }
                    .padding(.horizontal, Nibiru.Space.l)
                    .padding(.vertical, Nibiru.Space.l)
                    .animation(arrival, value: store.messages.last?.id)
                }
                .defaultScrollAnchor(.bottom, for: .alignment)
                .scrollDismissesKeyboard(.interactively)
                .overlay {
                    if store.messages.isEmpty {
                        EmptyConversation()
                            .allowsHitTesting(false)
                            .transition(.opacity)
                    }
                }
                .animation(arrival, value: store.messages.isEmpty)
                .onAppear {
                    if let id = store.messages.last?.id { proxy.scrollTo(id, anchor: .bottom) }
                }
                .onChange(of: store.messages.last?.id) { _, id in
                    if let id { withAnimation(arrival) { proxy.scrollTo(id, anchor: .bottom) } }
                }
                .sensoryFeedback(.selection, trigger: store.messages.last?.id) { _, id in
                    id != nil && store.messages.last?.from == store.me?.id
                }
            }

            GlassEffectContainer(spacing: 6) {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(Self.quickReplies, id: \.self) { p in
                            GlassChip(title: p.text) { store.send(p, to: recipient) }
                        }
                    }
                    .padding(.horizontal, Nibiru.Space.l)
                    .padding(.vertical, Nibiru.Space.s)
                }
            }
            HStack(alignment: .bottom, spacing: Nibiru.Space.s) {
                TextField("Scrie un mesaj…", text: $draft, axis: .vertical)
                    .lineLimit(1...3)
                    .autocorrectionDisabled(false)
                    .textInputAutocapitalization(.sentences)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 11)
                    .background(Nibiru.card, in: .rect(cornerRadius: Nibiru.Radius.base))
                    .submitLabel(.send)
                    .onSubmit { store.send(text: draft, to: recipient); draft = "" }
                    .onChange(of: draft) { _, value in
                        // A pasted newline would break the bubble: Return sends instead (onSubmit).
                        if value.contains("\n") { draft = value.replacingOccurrences(of: "\n", with: " ") }
                        else if value.count > 80 { draft = String(value.prefix(80)) }
                    }
                Button("Trimite", systemImage: "arrow.up") {
                    store.send(text: draft, to: recipient)
                    draft = ""
                }
                .labelStyle(.iconOnly)
                .font(.system(size: 17, weight: .bold))
                .foregroundStyle(canSend ? Nibiru.onPink : Nibiru.textMuted)
                .frame(width: 46, height: 46)
                .background(canSend ? Nibiru.pink : Nibiru.separator, in: .circle)
                .scaleEffect(canSend || reduceMotion ? 1 : 0.94)
                .animation(arrival, value: canSend)
                .disabled(!canSend)
                .accessibilityLabel("Trimite mesajul")
            }
            .padding(.horizontal, Nibiru.Space.l)
            .padding(.bottom, Nibiru.Space.m)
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
        let color = Nibiru.star(store.colorIndex(of: m.from))
        HStack(alignment: .top, spacing: 10) {
            if !mine {
                StarBadge(initial: store.name(of: m.from), colorIndex: store.colorIndex(of: m.from))
                    .padding(.top, 5).accessibilityHidden(true)
            }
            VStack(alignment: mine ? .trailing : .leading, spacing: 5) {
                VStack(alignment: .leading, spacing: 3) {
                    if !mine {
                        Text(store.name(of: m.from)).font(.caption.bold()).foregroundStyle(color)
                    }
                    Text(m.displayText).font(.body.weight(.medium))
                        .foregroundStyle(mine ? Nibiru.onPink : Nibiru.text)
                }
                .padding(.horizontal, 16).padding(.vertical, 11)
                .background(mine ? Nibiru.pink : Nibiru.card, in: .rect(cornerRadius: 19))
                .overlay {
                    RoundedRectangle(cornerRadius: 19).stroke(color.opacity(mine ? 0 : 0.35), lineWidth: 1)
                }
                Text(m.to != nil ? "\(meta) • privat" : meta)
                    .font(.caption2.weight(.medium)).foregroundStyle(Nibiru.textMuted)
                    .padding(.horizontal, 5)
                    .contentTransition(.opacity)
                    .animation(arrival, value: store.delivered[m.id])
            }
        }
        .accessibilityElement(children: .combine)
        .padding(mine ? .leading : .trailing, 30)
        .frame(maxWidth: .infinity, alignment: mine ? .trailing : .leading)
    }
}
