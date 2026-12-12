import SwiftUI
import CoreLocation

/// Explains location and notification prompts individually after a constellation is joined.
struct PermissionGuideView: View {
    @Environment(ConstellationStore.self) private var store
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var step = 0
    @State private var iconVisible = false
    @State private var busy = false
    @State private var pointingAtSystemChoice = false
    @State private var arrowPhase = false

    private let items: [(String, String, String, String)] = [
        ("dot.radiowaves.left.and.right", "Rămâi aproape de gașcă", "Bluetooth-ul găsește telefoanele prietenilor din apropiere și ține constelația conectată fără internet.", "Continuă"),
        ("location.fill", "Găsește-ți prietenii", "Poziția ta ajută constelația să-ți arate prietenii pe hartă, chiar și fără semnal.", "Continuă"),
        ("bell.badge.fill", "Primește semnale utile", "Notificările te pot anunța când primești un mesaj sau cineva te caută.", "Gata")
    ]

    var body: some View {
        ZStack {
            StarfieldBackground()
            VStack(spacing: 24) {
                Spacer()
                Image(systemName: step < items.count ? items[step].0 : "checkmark")
                    .font(.system(size: 42, weight: .medium))
                    .foregroundStyle(Nibiru.pink)
                    .frame(width: 112, height: 112)
                    .background(Nibiru.pink.opacity(0.13), in: Circle())
                    .scaleEffect(iconVisible ? 1 : 0.72)
                    .opacity(iconVisible ? 1 : 0)
                    .overlay(alignment: .bottomTrailing) {
                        if step < items.count {
                            Image(systemName: "arrow.down.right")
                                .font(.system(size: 20, weight: .bold))
                                .foregroundStyle(.white)
                                .padding(9).background(Nibiru.pink, in: Circle())
                                .offset(x: 8, y: 8)
                        }
                    }
                Text(step < items.count ? items[step].1 : "Totul e pregătit")
                    .nibiruDisplay(30).multilineTextAlignment(.center)
                Text(step < items.count ? items[step].2 : "Constelația ta te așteaptă.")
                    .font(.system(size: 16)).foregroundStyle(Nibiru.textMuted)
                    .multilineTextAlignment(.center)
                Spacer()
                Button(step < items.count ? items[step].3 : "Deschide harta") {
                    Task { await advance() }
                }
                .buttonStyle(.nibiruPink).disabled(busy)
                Text(step < items.count ? "Pasul \(step + 1) din \(items.count)" : "")
                    .font(.footnote).foregroundStyle(Nibiru.textMuted)
            }
            .padding(.horizontal, Nibiru.Space.xl)
            .padding(.vertical, 32)
            .frame(maxWidth: 480)
            if pointingAtSystemChoice {
                GeometryReader { proxy in
                    VStack(spacing: 6) {
                        Image(systemName: "arrow.up")
                            .font(.system(size: 30, weight: .heavy))
                            .foregroundStyle(Nibiru.pink)
                            .offset(y: arrowPhase ? -7 : 2)
                        Text(step == 1 ? "Alege «Allow While Using App»" : "Alege «Allow»")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundStyle(.white)
                            .padding(.horizontal, 12).padding(.vertical, 8)
                            .background(.black.opacity(0.86), in: .capsule)
                    }
                    .frame(maxWidth: .infinity)
                    // The system alert covers the middle of the screen; keep the pointer just below it,
                    // aimed at the lower permission action, where it stays visible behind the alert.
                    .position(x: proxy.size.width * (step == 1 ? 0.5 : 0.74),
                              y: proxy.size.height * 0.74)
                }
                .allowsHitTesting(false)
                .accessibilityLabel(step == 1 ? "Alege În timpul utilizării aplicației în fereastra sistemului" : "Alege Permite în fereastra sistemului")
                .task {
                    guard !reduceMotion else { return }
                    withAnimation(.easeInOut(duration: 0.65).repeatForever(autoreverses: true)) { arrowPhase = true }
                }
            }
        }
        .task { animateIcon() }
        .animation(reduceMotion ? nil : .spring(response: 0.48, dampingFraction: 0.72), value: step)
    }

    @MainActor private func advance() async {
        guard !busy else { return }
        busy = true
        defer { busy = false }
        if step == 0 {
            pointingAtSystemChoice = true
            store.requestBluetoothForOnboarding()
            let deadline = ContinuousClock.now.advanced(by: .seconds(30))
            while !store.bluetoothPermissionResolved && ContinuousClock.now < deadline {
                try? await Task.sleep(for: .milliseconds(200))
            }
            pointingAtSystemChoice = false
        } else if step == 1 {
            pointingAtSystemChoice = true
            store.requestLocationForOnboarding()
            let locationManager = CLLocationManager()
            while locationManager.authorizationStatus == .notDetermined {
                try? await Task.sleep(for: .milliseconds(250))
            }
            pointingAtSystemChoice = false
        } else if step == 2 {
            pointingAtSystemChoice = true
            await store.requestNotificationsForOnboarding()
            pointingAtSystemChoice = false
        }
        if step < items.count - 1 {
            step += 1
            animateIcon()
        } else {
            store.finishPermissionGuide()
        }
    }

    private func animateIcon() {
        iconVisible = false
        guard !reduceMotion else { iconVisible = true; return }
        withAnimation(.spring(response: 0.48, dampingFraction: 0.72).delay(0.08)) { iconVisible = true }
    }
}
