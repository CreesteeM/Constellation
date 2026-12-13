import SwiftUI

struct EmptyConversation: View {
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var appeared = false

    var body: some View {
        VStack(spacing: 10) {
            ZStack {
                Circle().fill(Nibiru.pink.opacity(0.09))
                Circle().stroke(Nibiru.pink.opacity(0.25), lineWidth: 1)
                Image(systemName: "bubble.left.and.bubble.right.fill")
                    .font(.system(size: 31))
                    .foregroundStyle(Nibiru.pink, Nibiru.purple)
                Image(systemName: "sparkle")
                    .foregroundStyle(Nibiru.pinkText)
                    .offset(x: 32, y: -27)
                    .symbolEffect(.bounce, value: appeared)
            }
            .frame(width: 82, height: 82)
            .accessibilityHidden(true)
            .padding(.bottom, 6)
            Text("Trimite primul mesaj").font(.title3.bold())
            Text("Alege o replică rapidă sau scrie-le prietenilor tăi. Merge și fără semnal.")
                .font(.subheadline)
                .foregroundStyle(Nibiru.textMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
        .multilineTextAlignment(.center)
        .frame(maxWidth: 265)
        .onAppear { appeared = !reduceMotion }
    }
}
