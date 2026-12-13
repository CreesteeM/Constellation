import SwiftUI

/// The finished artwork is always available to the renderer, even during the preview animation.
struct RecapPreview: View {
    let snapshot: RecapCard.Snapshot
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var revealed = false

    var body: some View {
        GeometryReader { geo in
            let scale = min(geo.size.width / 360, geo.size.height / 640)
            RecapCard(snapshot: snapshot, progress: reduceMotion || revealed ? 1 : 0)
                .frame(width: 360, height: 640)
                .animation(reduceMotion ? nil : .easeInOut(duration: 1.35), value: revealed)
                .overlay {
                    if !reduceMotion {
                        LinearGradient(colors: [.clear, .white.opacity(0.05), .white.opacity(0.22),
                                                .white.opacity(0.06), .clear],
                                       startPoint: .leading, endPoint: .trailing)
                            .frame(width: 130, height: 830)
                            .rotationEffect(.degrees(24))
                            .offset(x: revealed ? 440 : -440)
                            .blendMode(.screen)
                            .animation(.easeInOut(duration: 1.25).delay(0.65), value: revealed)
                            .allowsHitTesting(false)
                    }
                }
                .clipShape(.rect(cornerRadius: 28))
                .overlay { RoundedRectangle(cornerRadius: 28).stroke(.white.opacity(0.18), lineWidth: 1) }
                .scaleEffect(scale)
                .position(x: geo.size.width / 2, y: geo.size.height / 2)
        }
        .task(id: reduceMotion) {
            guard !reduceMotion else { revealed = true; return }
            // Let the menu close and the sheet settle before drawing the first connection.
            do { try await Task.sleep(for: .milliseconds(430)) } catch { return }
            revealed = true
        }
    }
}
