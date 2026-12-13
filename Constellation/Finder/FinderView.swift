import SwiftUI
import UIKit
import VisionKit

/// Final approach (SPEC F4 / §7.4): UWB arrow + distance; falls back to BLE hot/cold.
struct FinderView: View {
    @Environment(ConstellationStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    let memberId: UUID

    @State private var pulse = false
    @State private var cameraPreview = false
    @State private var showCameraPermissionGuide = false
    @State private var cameraUnavailable = false
    @State private var requestSent = false
    @AppStorage("finder.cameraPermissionExplained") private var cameraPermissionExplained = false

    var body: some View {
        let finder = store.finder
        let m = store.members[memberId]
        let color = Nibiru.star(m?.colorIndex ?? 0)
        let d = finder.distance
        let found = (d ?? .infinity) < 1
        let proximity = rangingProximity(finder) ?? m?.proximity ?? .outOfRange

        ZStack {
            if cameraPreview {
                if DataScannerViewController.isSupported && !cameraUnavailable {
                    FinderCameraPreview {
                        withAnimation(.snappy) { cameraUnavailable = true }
                    }
                        .ignoresSafeArea()
                        .overlay(.black.opacity(0.35))
                        .overlay(alignment: .top) {
                            LinearGradient(colors: [.black.opacity(0.65), .clear], startPoint: .top, endPoint: .bottom)
                                .frame(height: 190)
                                .ignoresSafeArea(edges: .top)
                        }
                        .overlay(alignment: .bottom) {
                            LinearGradient(colors: [.clear, .black.opacity(0.7)], startPoint: .top, endPoint: .bottom)
                                .frame(height: 250)
                                .ignoresSafeArea(edges: .bottom)
                        }
                } else {
                    Nibiru.bg.ignoresSafeArea()
                }
            } else {
                Nibiru.bg.ignoresSafeArea()
                RadialGradient(colors: [color.opacity(glowOpacity(d)), color.opacity(0.09), .clear],
                               center: .center, startRadius: 18, endRadius: 315)
                    .scaleEffect(pulse && !reduceMotion ? 1.08 : 0.94)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 2.2).repeatForever(autoreverses: true), value: pulse)
                    .ignoresSafeArea()
            }

            if cameraPreview && cameraUnavailable {
                cameraUnavailableCard
                    .padding(Nibiru.Space.xl)
            }

            VStack(spacing: Nibiru.Space.xl) {
                VStack(spacing: 4) {
                    HStack(spacing: 6) {
                        NibiruCaption(text: "Ultimii metri")
                        if finder.isSimulated {
                            Text("DEMO")
                                .font(.system(size: 10, weight: .heavy))
                                .foregroundStyle(.black)
                                .padding(.horizontal, 7).padding(.vertical, 3)
                                .background(Nibiru.pink, in: .capsule)
                        }
                    }
                    Text(m?.name ?? "").nibiruDisplay(34)
                }
                .padding(.top, Nibiru.Space.xxl)
                Spacer()

                    if cameraPreview && !found {
                        VStack(spacing: 14) {
                            HStack(spacing: 8) {
                                Circle()
                                    .fill(finder.azimuth == nil ? Color(hex: 0xFFD268) : Nibiru.pink)
                                    .frame(width: 8, height: 8)
                                Text(finder.azimuth == nil
                                     ? (finder.state == .ranging ? "CAUTĂ DIRECȚIA" : "CONECTARE UWB")
                                     : "DIRECȚIE FIXATĂ")
                                    .font(.system(size: 11, weight: .heavy, design: .rounded))
                                    .tracking(1)
                                Spacer(minLength: 4)
                                Text(m?.name ?? "Colegul tău")
                                    .font(.system(size: 13, weight: .semibold))
                                    .lineLimit(1)
                            }

                            ZStack {
                                Circle().stroke(.white.opacity(0.18), lineWidth: 1)
                                    .frame(width: 142, height: 142)
                                Circle().stroke(.white.opacity(0.09), lineWidth: 1)
                                    .frame(width: 98, height: 98)
                                if let az = finder.azimuth {
                                    Image(systemName: "location.north.fill")
                                        .font(.system(size: 66, weight: .bold))
                                        .foregroundStyle(LinearGradient(colors: [.white, Nibiru.pink], startPoint: .top, endPoint: .bottom))
                                        .rotationEffect(.radians(Double(az)))
                                        .shadow(color: Nibiru.pink.opacity(0.8), radius: 16)
                                        .animation(reduceMotion ? nil : .spring(response: 0.42, dampingFraction: 0.72), value: az)
                                        .symbolEffect(.pulse, options: .repeating, isActive: !reduceMotion)
                                } else {
                                    TimelineView(.animation(minimumInterval: 1.0 / 30.0, paused: reduceMotion)) { timeline in
                                        let phase = timeline.date.timeIntervalSinceReferenceDate
                                            .truncatingRemainder(dividingBy: 2.4) / 2.4
                                        Image(systemName: "location.north.fill")
                                            .font(.system(size: 72, weight: .bold))
                                            .foregroundStyle(LinearGradient(colors: [.white, Nibiru.pink], startPoint: .top, endPoint: .bottom))
                                            .rotationEffect(.degrees(reduceMotion ? 0 : phase * 360))
                                            .shadow(color: Nibiru.pink.opacity(0.8), radius: 16)
                                    }
                                }
                            }
                            .frame(height: 142)

                            Text(cameraGuidance(state: finder.state, hasDirection: finder.azimuth != nil,
                                                found: found, name: m?.name))
                                .font(.system(size: 14, weight: .semibold))
                                .multilineTextAlignment(.center)
                                .fixedSize(horizontal: false, vertical: true)
                            if let d {
                                Text(String(format: "%.1f m", d).replacingOccurrences(of: ".", with: ","))
                                    .font(Nibiru.number(30))
                                VStack(spacing: 4) {
                                    ProgressView(value: max(0, min(1, 1 - Double(d) / 10)))
                                        .tint(Nibiru.pink)
                                        .animation(.easeInOut(duration: 0.5), value: d)
                                    HStack {
                                        Text("10 m")
                                        Spacer()
                                        Text("1 m")
                                    }
                                    .font(.system(size: 10, weight: .medium, design: .rounded))
                                    .foregroundStyle(.white.opacity(0.65))
                                }
                                .frame(width: 190)
                            }
                        }
                        .padding(18)
                        .frame(maxWidth: 310)
                        .background(.ultraThinMaterial.opacity(0.88), in: .rect(cornerRadius: 26))
                        .overlay(RoundedRectangle(cornerRadius: 26).stroke(.white.opacity(0.14), lineWidth: 1))
                    }

                if found || !cameraPreview {
                    ZStack {
                        if found {
                            ReunionView(color: color).transition(.opacity)
                        } else {
                            VStack(spacing: 18) {
                                if let az = finder.azimuth {
                                    FinderDial(azimuth: az, distance: d, color: color)
                                        .frame(maxWidth: 232, maxHeight: 232)
                                } else {
                                    rings(color)
                                }
                                if let d {
                                    Text("\(d.formatted(.number.precision(.fractionLength(1)).locale(Locale(identifier: "ro_RO")))) m")
                                        .font(Nibiru.number(68)).lineLimit(1).minimumScaleFactor(0.65)
                                        .contentTransition(.numericText(value: Double(d)))
                                        .animation(reduceMotion ? nil : .snappy(duration: 0.27), value: d)
                                }
                            }
                            .transition(reduceMotion ? .opacity : .scale(scale: 0.82).combined(with: .opacity))
                        }
                    }
                    .animation(reduceMotion ? nil : .smooth(duration: 0.32), value: found)
                }

                VStack(spacing: 8) {
                    if !cameraPreview && !found {
                        Text(proximity.label).font(.system(size: 17, weight: .semibold))
                            .contentTransition(.opacity)
                            .animation(reduceMotion ? nil : .easeOut(duration: 0.22), value: proximity)
                        ProximityBar(proximity: proximity).frame(width: 200)
                    }
                    if !cameraPreview && !found {
                        Text(statusText(finder.state, hasDirection: finder.azimuth != nil))
                            .font(.system(size: 14)).foregroundStyle(Nibiru.textMuted).multilineTextAlignment(.center)
                    }
                    if !found && !cameraPreview && finder.azimuth == nil {
                        Text(finder.cameraDenied && !finder.isSimulated
                             ? "Fără acces la cameră, iPhone-ul măsoară doar distanța."
                             : finder.convergenceHint ?? "Ține telefonul vertical și rotește-te încet")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundStyle(finder.convergenceHint == nil ? Nibiru.textMuted : Nibiru.pink)
                            .multilineTextAlignment(.center)
                            .lineLimit(2)
                            .padding(.top, 4)
                    }
                }
                Spacer()

                GlassEffectContainer(spacing: Nibiru.Space.m) {
                    VStack(spacing: Nibiru.Space.m) {
                        if !found && finder.state != .ranging && finder.state != .unsupported {
                            Button {
                                store.resendFindRequest(memberId)
                                requestSent = true
                            } label: {
                                Label(requestSent ? "Cerere trimisă" : "Trimite din nou cererea",
                                      systemImage: requestSent ? "checkmark" : "bell.badge")
                                    .font(.system(size: 15, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.nibiruGlass)
                            .disabled(requestSent)
                            .task(id: requestSent) {
                                guard requestSent else { return }
                                try? await Task.sleep(for: .seconds(4))
                                requestSent = false
                            }
                            .accessibilityHint("Repornește căutarea și îi trimite colegului o notificare.")
                        }

                        if finder.cameraDenied && !finder.isSimulated && !found {
                            Link(destination: URL(string: UIApplication.openSettingsURLString)!) {
                                Label("Permite camera pentru săgeată", systemImage: "camera")
                                    .font(.system(size: 15, weight: .semibold))
                                    .frame(maxWidth: .infinity)
                            }
                            .buttonStyle(.nibiruGlass)
                        }

                        // Camera Assistance already holds the camera; a live preview would stop the arrow.
                        if !finder.usesCamera && !found {
                        Button {
                            if cameraPreview {
                                withAnimation(.easeInOut(duration: 0.25)) { cameraPreview = false }
                            } else if cameraPermissionExplained && DataScannerViewController.isAvailable {
                                cameraUnavailable = false
                                withAnimation(.easeInOut(duration: 0.25)) { cameraPreview = true }
                            } else {
                                showCameraPermissionGuide = true
                            }
                        } label: {
                            Label(cameraPreview ? "Oprește camera" : "Pornește camera live", systemImage: cameraPreview ? "video.slash" : "video")
                                .font(.system(size: 15, weight: .semibold))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.nibiruGlass)
                        .accessibilityHint("Arată imaginea camerei cu o săgeată animată spre coleg.")
                        }

                        if cameraPreview && !DataScannerViewController.isSupported {
                            Text("Camera nu este disponibilă pe acest dispozitiv sau accesul este oprit în Setări.")
                                .font(.system(size: 12, weight: .medium))
                                .foregroundStyle(Nibiru.textMuted)
                                .multilineTextAlignment(.center)
                        }
                        Button("Gata, ne-am găsit") { dismiss() }
                            .buttonStyle(.nibiruPink)
                            .frame(maxWidth: .infinity)
                    }
                }
            }
            .padding(Nibiru.Space.xl)
        }
        .sensoryFeedback(.impact(weight: .heavy), trigger: found) { _, new in new }
        .sensoryFeedback(.impact(weight: .light), trigger: Int(d ?? 0))
        .onChange(of: found) { _, isFound in
            if isFound { store.markReunion(with: memberId) }
        }
        .onAppear {
            pulse = !reduceMotion
            // Also when a passive session (they looked for us first) already runs: opening the Finder
            // turns it into our own search, with the camera and automatic resends.
            let f = store.finder
            if f.peer != memberId || f.state == .idle || !(f.isActive || f.isSimulated) { store.startFinding(memberId) }
        }
        .onDisappear { store.stopFinding() }
        .onChange(of: store.finder.usesCamera) { _, uses in
            if uses { withAnimation(.easeInOut(duration: 0.25)) { cameraPreview = false } }
        }
        .sheet(isPresented: $showCameraPermissionGuide) {
            CameraPermissionGuide {
                cameraPermissionExplained = true
                cameraUnavailable = false
                cameraPreview = true
                showCameraPermissionGuide = false
            }
        }
    }

    private var cameraUnavailableCard: some View {
        VStack(spacing: Nibiru.Space.m) {
            Image(systemName: "camera.fill").font(.system(size: 30)).foregroundStyle(Nibiru.pink)
            Text("Accesul la cameră e oprit").nibiruDisplay(22).multilineTextAlignment(.center)
            Text("Activează-l din Configurări → Constellation → Cameră, apoi revino aici.")
                .font(.system(size: 14)).foregroundStyle(Nibiru.textMuted).multilineTextAlignment(.center)
            Link(destination: URL(string: UIApplication.openSettingsURLString)!) {
                Label("Deschide Configurări", systemImage: "arrow.up.forward.app")
                    .font(.system(size: 15, weight: .bold)).frame(maxWidth: .infinity)
            }
            .buttonStyle(.nibiruPink)
        }
        .padding(22)
        .frame(maxWidth: 340)
        .background(Nibiru.card, in: .rect(cornerRadius: 26))
        .overlay(RoundedRectangle(cornerRadius: 26).stroke(Nibiru.pinkBorder, lineWidth: 1))
    }

    private func rangingProximity(_ finder: NearbyFinder) -> Proximity? {
        guard finder.state == .ranging, let distance = finder.distance else { return nil }
        if distance < 3 { return .veryClose }
        if distance < 10 { return .near }
        if distance < 30 { return .far }
        return .outOfRange
    }

    private func glowOpacity(_ d: Float?) -> Double {
        guard let d else { return 0.25 }
        return 0.25 + 0.23 * Double(max(0, 1 - d / 10))
    }

    private func rings(_ color: Color) -> some View {
        ZStack {
            ForEach(0 ..< 3, id: \.self) { i in
                Circle().stroke(color.opacity(0.6 - Double(i) * 0.15), lineWidth: 2)
                    .frame(width: CGFloat(80 + i * 60))
                    .scaleEffect(pulse && !reduceMotion ? 0.85 : 1.05)
                    .animation(reduceMotion ? nil : .easeInOut(duration: 1.4).repeatForever().delay(Double(i) * 0.2), value: pulse)
            }
        }
        .frame(height: 220)
    }

    private func cameraGuidance(state: NearbyFinder.State, hasDirection: Bool, found: Bool, name: String?) -> String {
        if found { return "Ești la mai puțin de un metru de \(name ?? "colegul tău")!" }
        switch state {
        case .unsupported: return "Telefonul nu are UWB. Folosește indicatorul Bluetooth de pe harta prietenilor."
        case .denied: return "Permite Interacțiunea în apropiere în Configurări ca să primești direcția."
        case .waiting: return "Așteptăm colegul. Ține Constellation deschisă și pe telefonul lui."
        case .suspended: return "Revino în aplicație ca să continui căutarea."
        case .lost: return "Semnalul s-a pierdut. Apropie-te și rotește-te încet pentru reconectare."
        case .idle: return "Pornește căutarea UWB ca să primești direcția."
        case .ranging:
            return hasDirection
                ? "Ține telefonul îndreptat după săgeată și mergi încet spre \(name ?? "colegul tău")."
                : "Rotește-te încet pe loc, cu telefonul vertical. Săgeata se oprește când UWB fixează direcția."
        }
    }

    private func statusText(_ s: NearbyFinder.State, hasDirection: Bool) -> String {
        switch s {
        case .unsupported: "Telefonul ăsta nu are Ultra Wideband. Urmează indicatorul cald/rece."
        case .denied: "Permite Interacțiunea în apropiere din Setări ca să vezi săgeata."
        case .waiting: "Așteptăm telefonul prietenului… trebuie să aibă aplicația deschisă."
        case .suspended: "Revino în aplicație ca să continui."
        case .lost: "Ați ieșit din raza UWB — revino la cald/rece."
        case .idle: ""
        case .ranging: hasDirection ? "Urmează săgeata." : "Apropie-te la câțiva metri, ține camera din spate spre coleg și rotește-te încet pentru a fixa direcția."
        }
    }
}

private struct CameraPermissionGuide: View {
    let onContinue: () -> Void
    @State private var arrowMoves = false
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        VStack(spacing: Nibiru.Space.l) {
            HStack {
                NibiruCaption(text: "Un pas spre coleg")
                Spacer()
                Image(systemName: "camera.fill").foregroundStyle(Nibiru.pink)
            }
            .padding(.top, Nibiru.Space.xl)

            Text("Pornește camera live").nibiruDisplay(30).multilineTextAlignment(.center)
            Text("Camera îți arată imaginea în direct, cu săgeata UWB peste ea. Nu facem poze și nu înregistrăm video.")
                .font(.system(size: 15)).foregroundStyle(Nibiru.textMuted)
                .multilineTextAlignment(.center)

            VStack(spacing: 0) {
                Image(systemName: "camera.fill").font(.system(size: 25)).foregroundStyle(Nibiru.pink)
                    .padding(.bottom, 10)
                Text("„Constellation” dorește acces la cameră")
                    .font(.system(size: 17, weight: .bold)).multilineTextAlignment(.center)
                Text("Ca să-ți arate imaginea live în timp ce te ghidezi spre coleg.")
                    .font(.system(size: 13)).foregroundStyle(Nibiru.textMuted)
                    .multilineTextAlignment(.center).padding(.top, 6)
                Divider().overlay(Nibiru.separator).padding(.top, 16)
                HStack(spacing: 0) {
                    Text("Nu permite")
                        .font(.system(size: 14, weight: .medium)).foregroundStyle(Nibiru.textMuted)
                        .frame(maxWidth: .infinity).padding(.vertical, 12)
                    Rectangle().fill(Nibiru.separator).frame(width: 1, height: 40)
                    VStack(spacing: 2) {
                        Image(systemName: "arrow.down")
                            .font(.system(size: 13, weight: .heavy)).foregroundStyle(Nibiru.pink)
                            .offset(y: arrowMoves && !reduceMotion ? 3 : -2)
                        Text("Permite")
                            .font(.system(size: 14, weight: .bold)).foregroundStyle(Nibiru.pink)
                    }
                    .frame(maxWidth: .infinity).padding(.vertical, 6)
                }
            }
            .padding(.horizontal, 18).padding(.top, 18)
            .background(.white, in: .rect(cornerRadius: 20))

            Button(action: onContinue) {
                Text("Afișează permisiunea")
                    .font(.system(size: 16, weight: .bold)).frame(maxWidth: .infinity)
            }
            .buttonStyle(.nibiruPink)
            Text("Când apare fereastra iOS, apasă „Permite”.")
                .font(.system(size: 12, weight: .medium)).foregroundStyle(Nibiru.textMuted)
                .multilineTextAlignment(.center)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, Nibiru.Space.xl)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(StarfieldBackground(starCount: 34))
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .onAppear {
            guard !reduceMotion else { return }
            withAnimation(.easeInOut(duration: 0.55).repeatForever(autoreverses: true)) {
                arrowMoves = true
            }
        }
    }
}
