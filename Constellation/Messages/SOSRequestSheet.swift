import SwiftUI

/// Short-lived request for event staff. The user chooses whether to share location.
struct SOSRequestSheet: View {
    @Environment(ConstellationStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var shareLocation = false
    @State private var gatewayURL = ""

    var body: some View {
        VStack(alignment: .leading, spacing: 20) {
            HStack {
                VStack(alignment: .leading, spacing: 5) {
                    Text("Cere ajutor").nibiruDisplay(28)
                    Text("Cererea ajunge la personal prin telefoanele din apropiere.")
                        .font(.system(size: 14)).foregroundStyle(Nibiru.textMuted)
                }
                Spacer()
                Button("Închide") { dismiss() }
                    .font(.system(size: 14, weight: .semibold)).foregroundStyle(Nibiru.pink)
            }

            VStack(spacing: 10) {
                ForEach(SOSKind.allCases, id: \.self) { kind in
                    Button {
                        store.setSOSGatewayURL(gatewayURL)
                        store.requestStaffHelp(kind, shareLocation: shareLocation)
                        dismiss()
                    } label: {
                        HStack(spacing: 12) {
                            Image(systemName: icon(for: kind)).font(.system(size: 19, weight: .bold))
                            Text(kind.title).font(.system(size: 16, weight: .semibold))
                            Spacer()
                            Image(systemName: "arrow.up.right").font(.system(size: 13, weight: .bold))
                        }
                        .foregroundStyle(.white)
                        .padding(16)
                        .background(Color(red: 0.72, green: 0.08, blue: 0.20), in: .rect(cornerRadius: 16))
                    }
                    .buttonStyle(.plain)
                }
            }

            Toggle("Atașează poziția mea", isOn: $shareLocation)
                .tint(Nibiru.pink)
                .font(.system(size: 14, weight: .medium))
            if shareLocation {
                Text("Poziția exactă va fi inclusă în mesajul criptat pentru constelația ta și poate fi văzută de telefoanele care îl retransmit.")
                    .font(.system(size: 12)).foregroundStyle(Nibiru.textMuted)
                    .fixedSize(horizontal: false, vertical: true)
            }

            VStack(alignment: .leading, spacing: 7) {
                Text("Gateway pe Mac (opțional)").font(.system(size: 13, weight: .bold))
                TextField("http://adresa-Mac-ului:8787", text: $gatewayURL)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .keyboardType(.URL)
                    .padding(12)
                    .background(Nibiru.card, in: .rect(cornerRadius: 12))
                Text("Fără gateway, cererea se transmite doar prin mesh și nu este confirmată de personal.")
                    .font(.system(size: 12)).foregroundStyle(Nibiru.textMuted)
            }

            Text("Pentru pericol imediat, contactează serviciile de urgență. Această funcție nu este un serviciu de urgență.")
                .font(.system(size: 12, weight: .medium))
                .foregroundStyle(Nibiru.textMuted)
                .fixedSize(horizontal: false, vertical: true)
            if let latest = store.sosRequests.last {
                HStack(spacing: 8) {
                    Circle().fill(latest.status == .acknowledged ? Color.green : Nibiru.pink).frame(width: 8, height: 8)
                    Text(statusText(latest.status)).font(.system(size: 13, weight: .semibold))
                    Spacer()
                    Text(latest.timestamp.ageText()).font(.system(size: 12)).foregroundStyle(Nibiru.textMuted)
                }
                .padding(12)
                .background(Nibiru.card, in: .rect(cornerRadius: 12))
            }
            Spacer(minLength: 0)
        }
        .padding(24)
        .background(StarfieldBackground(starCount: 35))
        .presentationDetents([.medium, .large])
        .onAppear { gatewayURL = store.sosGatewayURL }
    }

    private func icon(for kind: SOSKind) -> String {
        switch kind {
        case .medical: "cross.case.fill"
        case .lost: "person.crop.circle.badge.questionmark"
        case .unsafe: "hand.raised.fill"
        }
    }

    private func statusText(_ status: SOSStatus) -> String {
        switch status {
        case .pending: "Cerere trimisă • se așteaptă gateway-ul"
        case .received: "Cerere primită prin mesh"
        case .acknowledged: "Personalul a preluat cererea"
        }
    }
}
