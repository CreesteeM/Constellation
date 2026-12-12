import SwiftUI

/// Onboarding (SPEC §7.4): name → create a constellation or join with QR.
struct OnboardingView: View {
    @Environment(ConstellationStore.self) private var store
    @State private var name = ""
    @State private var joining = false
    @State private var planetBreathing = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @FocusState private var nameFocused: Bool

    private var trimmed: String { name.trimmingCharacters(in: .whitespaces) }

    var body: some View {
        ZStack {
            StarfieldBackground()
            planet
            VStack(alignment: .leading, spacing: Nibiru.Space.xl) {
                Spacer()
                VStack(alignment: .leading, spacing: 6) {
                    Text("Adună-ți").nibiruDisplay(44).foregroundStyle(Nibiru.text)
                    NibiruHighlight(text: "Constelația", size: 44)
                }
                Text("la NIBIRU nu-ți pierzi niciodată constelația")
                    .font(.system(size: 17))
                    .foregroundStyle(Nibiru.textMuted)

                VStack(alignment: .leading, spacing: Nibiru.Space.s) {
                    NibiruCaption(text: "Cum te strigă prietenii?")
                    TextField("", text: $name, prompt: Text("Numele tău").foregroundStyle(Nibiru.textMuted))
                        .font(.system(size: 17, weight: .semibold))
                        .foregroundStyle(Nibiru.text)
                        .focused($nameFocused)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.words)
                        .submitLabel(.done)
                        .padding(.horizontal, 20)
                        .frame(height: 54)
                        .background(Nibiru.card, in: .capsule)
                        .overlay(Capsule().stroke(nameFocused ? Nibiru.pinkBorder : Nibiru.separator, lineWidth: 1))
                }

                GlassEffectContainer(spacing: Nibiru.Space.m) {
                    Button("Creează constelația") { store.createGroup(myName: trimmed) }
                        .buttonStyle(.nibiruPink)
                        .disabled(trimmed.isEmpty)
                        .opacity(trimmed.isEmpty ? 0.5 : 1)
                }
                Button("Intră cu QR", systemImage: "qrcode.viewfinder") {
                    nameFocused = false
                    joining = true
                }
                .buttonStyle(.nibiruGlass)
                // Friends see your name on your star: joining needs one too.
                .disabled(trimmed.isEmpty)
                .opacity(trimmed.isEmpty ? 0.5 : 1)
                .accessibilityIdentifier("onboarding.joinWithQR")
                .sensoryFeedback(.selection, trigger: joining)
            }
            .padding(.horizontal, Nibiru.Space.xl)
            .padding(.bottom, Nibiru.Space.xl)
        }
        .onAppear {
            if name.isEmpty { name = store.me?.name ?? "" }
            guard !reduceMotion else { return }
            planetBreathing = true
        }
        .animation(.easeInOut(duration: 4).repeatForever(autoreverses: true), value: planetBreathing)
        .sheet(isPresented: $joining) {
            JoinSheet { info in
                joining = false
                store.join(info, myName: trimmed)
            }
        }
    }

    /// Pink gradient "planet" — our own shape, not the NIBIRU asset.
    private var planet: some View {
        Circle()
            .fill(RadialGradient(colors: [Color(hex: 0xFFD6EC), Nibiru.pink, Nibiru.pinkPressed, Nibiru.purple.opacity(0.7)],
                                 center: UnitPoint(x: 0.35, y: 0.3), startRadius: 4, endRadius: 170))
            .frame(width: 260, height: 260)
            .shadow(color: Nibiru.pink.opacity(0.6), radius: 60)
            .offset(x: 110, y: -230)
            .scaleEffect(planetBreathing ? 1.045 : 0.97)
            .opacity(planetBreathing ? 0.92 : 0.76)
            .allowsHitTesting(false)
    }
}

#Preview {
    OnboardingView().environment(ConstellationStore())
}
