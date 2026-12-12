import SwiftUI

/// Pink highlighter block behind a word, like nibiru.net (`--primary` bg, radius 0.16em).
struct NibiruHighlight: View {
    let text: String
    var size: CGFloat = 34

    var body: some View {
        Text(text)
            .nibiruDisplay(size)
            .foregroundStyle(Nibiru.onPink)
            .padding(.horizontal, size * 0.18)
            .padding(.vertical, size * 0.02)
            .background(Nibiru.pink, in: .rect(cornerRadius: size * 0.16))
    }
}

/// Primary CTA: filled pink capsule, sentence case, bold.
struct PinkPillButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(Nibiru.onPink)
            .frame(maxWidth: .infinity, minHeight: 54)
            .background(configuration.isPressed ? Nibiru.pinkPressed : Nibiru.pink, in: .capsule)
    }
}

/// Secondary CTA / controls: Liquid Glass capsule, white text (SPEC §7.3).
struct GlassPillButtonStyle: ButtonStyle {
    var selected = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 16, weight: .bold))
            .foregroundStyle(Nibiru.text)
            .frame(maxWidth: .infinity, minHeight: 54)
            .glassEffect(selected ? .regular.tint(Nibiru.pink.opacity(0.35)).interactive() : .regular.interactive(),
                         in: .capsule)
    }
}

extension ButtonStyle where Self == PinkPillButtonStyle {
    static var nibiruPink: PinkPillButtonStyle { .init() }
}

extension ButtonStyle where Self == GlassPillButtonStyle {
    static var nibiruGlass: GlassPillButtonStyle { .init() }
}

/// Small glass chip (presets, filters). Group adjacent chips in a `GlassEffectContainer`.
struct GlassChip: View {
    let title: String
    var selected = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
                .font(.system(size: 14, weight: .semibold))
                .foregroundStyle(Nibiru.text)
                .padding(.horizontal, 14)
                .padding(.vertical, 9)
        }
        .buttonStyle(.plain)
        .glassEffect(selected ? .regular.tint(Nibiru.pink.opacity(0.35)).interactive() : .regular.interactive(),
                     in: .capsule)
    }
}

/// Opaque content card (#111, radius 24). Content stays opaque, glass is only for controls.
struct NibiruCard<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        content
            .padding(Nibiru.Space.l)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Nibiru.card, in: .rect(cornerRadius: Nibiru.Radius.base))
    }
}

/// Caption label in pink uppercase, e.g. "URMĂTORUL SET".
struct NibiruCaption: View {
    let text: String
    var body: some View {
        Text(text)
            .font(.system(size: 12, weight: .bold))
            .textCase(.uppercase)
            .tracking(0.6)
            .foregroundStyle(Nibiru.pinkText)
    }
}

/// A member star: coloured disc with initial; `isMe` gets a bigger breathing pink halo.
struct StarBadge: View {
    let initial: String
    let colorIndex: Int
    var isMe = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var breathe = false

    var body: some View {
        let size: CGFloat = isMe ? 34 : 26
        ZStack {
            if isMe {
                Circle().fill(Nibiru.pink)
                    .frame(width: size * 2.2, height: size * 2.2)
                    .blur(radius: 14)
                    .opacity(breathe ? 0.7 : 0.35) // glow-breathe
            }
            Circle().fill(Nibiru.star(colorIndex))
                .frame(width: size, height: size)
                .shadow(color: Nibiru.star(colorIndex).opacity(0.8), radius: 8)
            Text(initial.prefix(1).uppercased())
                .font(.system(size: size * 0.45, weight: .bold))
                .foregroundStyle(.black)
        }
        .onAppear {
            guard isMe, !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 2.4).repeatForever(autoreverses: true)) { breathe = true }
        }
    }
}
