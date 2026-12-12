import SwiftUI

/// Short-lived request for event staff. The user chooses whether to share location.
struct SOSRequestSheet: View {
    @Environment(ConstellationStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var shareLocation = true
    @State private var gatewayURL = ""

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 20) {
                HStack(alignment: .top) {
                    Text("Cere ajutor").nibiruDisplay(28)
                        .fixedSize(horizontal: false, vertical: true)
                    Spacer()
                    Button("Închide") { dismiss() }
                        .font(.system(size: 14, weight: .semibold)).foregroundStyle(Nibiru.pink)
                        .fixedSize()
                        .frame(minHeight: 44)
                }
                Text("Cererea ajunge la personal prin telefoanele din apropiere.")
                    .font(.system(size: 14)).foregroundStyle(Nibiru.textMuted)
                    .fixedSize(horizontal: false, vertical: true)

                VStack(spacing: 10) {
                    ForEach(SOSKind.allCases, id: \.self) { kind in
                        SOSHoldButton(kind: kind) {
                            store.setSOSGatewayURL(gatewayURL)
                            store.requestStaffHelp(kind, shareLocation: shareLocation)
                            dismiss()
                        }
                    }
                }

                Toggle(isOn: $shareLocation) {
                    Text("Atașează poziția mea")
                        .fixedSize(horizontal: false, vertical: true)
                }
                .tint(Nibiru.pink)
                .font(.system(size: 14, weight: .medium))
                if shareLocation {
                    Text("Poziția exactă e criptată pentru constelația ta, iar telefoanele care o retransmit nu o pot citi. Dacă cererea ajunge la gateway-ul demo, persoanele care îl operează pot vedea coordonatele.")
                        .font(.system(size: 12)).foregroundStyle(Nibiru.textMuted)
                        .fixedSize(horizontal: false, vertical: true)
                }

                Text("Pentru pericol imediat, contactează serviciile de urgență. Această funcție nu este un serviciu de urgență.")
                    .font(.system(size: 12, weight: .medium))
                    .foregroundStyle(Nibiru.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
                if let latest = store.sosRequests.last {
                    HStack(spacing: 8) {
                        Circle().fill(latest.status == .acknowledged ? Color.green : Nibiru.pink).frame(width: 8, height: 8)
                        Text(statusText(latest.status)).font(.system(size: 13, weight: .semibold))
                            .fixedSize(horizontal: false, vertical: true)
                        Spacer()
                        Text(latest.timestamp.ageText()).font(.system(size: 12)).foregroundStyle(Nibiru.textMuted)
                    }
                    .padding(12)
                    .background(Nibiru.card, in: .rect(cornerRadius: 12))
                }
                DisclosureGroup {
                    VStack(alignment: .leading, spacing: 7) {
                        Text("Gateway pe Mac (opțional)").font(.system(size: 13, weight: .bold))
                            .fixedSize(horizontal: false, vertical: true)
                        TextField("http://adresa-Mac-ului:8787", text: $gatewayURL)
                            .textInputAutocapitalization(.never)
                            .autocorrectionDisabled()
                            .keyboardType(.URL)
                            .padding(12)
                            .background(Nibiru.card, in: .rect(cornerRadius: 12))
                        Text("Fără gateway, cererea se transmite doar prin mesh și nu este confirmată de personal.")
                            .font(.system(size: 12)).foregroundStyle(Nibiru.textMuted)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.top, Nibiru.Space.s)
                } label: {
                    Text("Setări pentru demo")
                        .font(.system(size: 14, weight: .semibold))
                }
                .tint(Nibiru.pink)
            }
            .padding(Nibiru.Space.xl)
        }
        .background(StarfieldBackground(starCount: 35))
        .presentationDetents([.large])
        .onAppear { gatewayURL = store.sosGatewayURL }
    }

    private func statusText(_ status: SOSStatus) -> String {
        switch status {
        case .pending: "Cerere trimisă • se așteaptă gateway-ul"
        case .received: "Cerere primită prin mesh"
        case .acknowledged: "Personalul a preluat cererea"
        }
    }
}

/// SOS is sent only after a continuous three-second hold; lifting early resets the progress.
private struct SOSHoldButton: View {
    let kind: SOSKind
    let onSend: () -> Void

    @State private var startedAt: Date?
    @State private var sendTask: Task<Void, Never>?
    @State private var didSend = false

    private let holdDuration: TimeInterval = 3
    private let radius: CGFloat = 16
    private let danger = Color(red: 0.72, green: 0.08, blue: 0.20)

    var body: some View {
        GeometryReader { geometry in
            TimelineView(.animation(minimumInterval: 1 / 30, paused: startedAt == nil)) { timeline in
                let elapsed = startedAt.map { min(holdDuration, timeline.date.timeIntervalSince($0)) } ?? 0
                let progress = elapsed / holdDuration
                ZStack(alignment: .bottomLeading) {
                    RoundedRectangle(cornerRadius: radius).fill(danger)
                    GeometryReader { proxy in
                        Rectangle()
                            .fill(Nibiru.pink.opacity(0.58))
                            .frame(width: proxy.size.width * progress)
                    }
                    .clipShape(RoundedRectangle(cornerRadius: radius))
                    HStack(spacing: 12) {
                        Image(systemName: icon).font(.system(size: 19, weight: .bold))
                        VStack(alignment: .leading, spacing: 2) {
                            Text(kind.title).font(.system(size: 16, weight: .semibold))
                                .multilineTextAlignment(.leading)
                            Text(startedAt == nil ? "Ține apăsat 3 secunde" : "Se trimite în \(max(0, Int(ceil(holdDuration - elapsed))))…")
                                .font(.system(size: 12, weight: .medium)).foregroundStyle(.white.opacity(0.78))
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        Image(systemName: "arrow.up.right").font(.system(size: 13, weight: .bold))
                    }
                    .foregroundStyle(.white)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                    Capsule().fill(.white.opacity(0.75))
                        .frame(width: geometry.size.width * progress, height: 3)
                        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomLeading)
                        .padding(.horizontal, radius)
                        .padding(.bottom, 5)
                }
                .contentShape(RoundedRectangle(cornerRadius: radius))
                .gesture(
                    DragGesture(minimumDistance: 0, coordinateSpace: .local)
                        .onChanged { value in
                            let bounds = CGRect(origin: .zero, size: geometry.size)
                            if bounds.contains(value.location) {
                                if startedAt == nil { beginHold() }
                            } else if startedAt != nil {
                                cancelHold()
                            }
                        }
                        .onEnded { _ in
                            if !didSend { cancelHold() }
                        }
                )
            }
        }
        .frame(height: 68)
        .accessibilityElement()
        .accessibilityAddTraits(.isButton)
        .accessibilityLabel("\(kind.title). Ține apăsat trei secunde pentru a trimite.")
        .accessibilityAction(named: Text("Trimite cererea SOS")) { sendNow() }
        .onDisappear { cancelHold() }
    }

    private var icon: String {
        switch kind {
        case .medical: "cross.case.fill"
        case .lost: "person.crop.circle.badge.questionmark"
        case .unsafe: "hand.raised.fill"
        }
    }

    private func beginHold() {
        guard !didSend else { return }
        startedAt = .now
        sendTask?.cancel()
        sendTask = Task { @MainActor in
            do { try await Task.sleep(for: .seconds(holdDuration)) }
            catch { return }
            guard startedAt != nil, !didSend else { return }
            didSend = true
            onSend()
        }
    }

    private func cancelHold() {
        sendTask?.cancel()
        sendTask = nil
        startedAt = nil
    }

    private func sendNow() {
        guard !didSend else { return }
        didSend = true
        sendTask?.cancel()
        onSend()
    }
}
