import SwiftUI

/// Onboarding shell (SPEC §7.4). Actions get wired to the store once it exists.
struct OnboardingView: View {
    @State private var name = ""
    @FocusState private var nameFocused: Bool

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
                    VStack(spacing: Nibiru.Space.m) {
                        Button("Creează constelația") {}
                            .buttonStyle(.nibiruPink)
                        Button("Intră cu QR", systemImage: "qrcode.viewfinder") {}
                            .buttonStyle(.nibiruGlass)
                    }
                }
                .disabled(name.trimmingCharacters(in: .whitespaces).isEmpty)
                .opacity(name.trimmingCharacters(in: .whitespaces).isEmpty ? 0.5 : 1)
            }
            .padding(.horizontal, Nibiru.Space.xl)
            .padding(.bottom, Nibiru.Space.xl)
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
            .allowsHitTesting(false)
    }
}

#Preview {
    OnboardingView()
}
