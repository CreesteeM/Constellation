import CoreImage.CIFilterBuiltins
import SwiftUI
import VisionKit

/// QR code image for the join payload (error correction M, SPEC F1).
struct QRCodeView: View {
    let text: String

    var body: some View {
        if let image = Self.render(text) {
            Image(decorative: image, scale: 1).interpolation(.none).resizable().scaledToFit()
        }
    }

    static func render(_ text: String) -> CGImage? {
        let f = CIFilter.qrCodeGenerator()
        f.message = Data(text.utf8)
        f.correctionLevel = "M"
        guard let out = f.outputImage?.transformed(by: CGAffineTransform(scaleX: 10, y: 10)) else { return nil }
        return CIContext().createCGImage(out, from: out.extent)
    }
}

/// Shows the constellation's QR so friends can join offline.
struct InviteSheet: View {
    @Environment(ConstellationStore.self) private var store
    @Environment(\.dismiss) private var dismiss
    @State private var copied = false

    var body: some View {
        VStack(spacing: Nibiru.Space.xl) {
            HStack {
                NibiruCaption(text: "Invită stele")
                Spacer()
                Button("Închide", systemImage: "xmark") { dismiss() }
                    .labelStyle(.iconOnly)
                    .font(.system(size: 14, weight: .bold))
                    .frame(width: 40, height: 40)
                    .glassEffect(.regular.interactive(), in: .circle)
                    .accessibilityLabel("Închide invitația")
            }
            Text(store.group?.name ?? "").nibiruDisplay(28).multilineTextAlignment(.center)
            if let url = store.group?.joinURL {
                QRCodeView(text: url)
                    .padding(Nibiru.Space.xl)
                    .background(.white, in: .rect(cornerRadius: Nibiru.Radius.base))
                    .frame(maxWidth: 300)
                Text("Arată-le prietenilor codul ăsta. Merge și fără semnal.")
                    .font(.system(size: 15)).foregroundStyle(Nibiru.textMuted).multilineTextAlignment(.center)
                Button(copied ? "Cod copiat" : "Copiază codul", systemImage: copied ? "checkmark" : "doc.on.doc") {
                    UIPasteboard.general.string = url
                    withAnimation(.snappy) { copied = true }
                }
                .buttonStyle(.nibiruGlass)
                .sensoryFeedback(.success, trigger: copied)
            }
        }
        .padding(Nibiru.Space.xl)
        .frame(maxHeight: .infinity)
        .background(StarfieldBackground(starCount: 60))
        .presentationDetents([.large])
    }
}

/// Join: scan the QR in-app (DataScanner), or paste the code as a fallback.
struct JoinSheet: View {
    let onJoin: (GroupInfo) -> Void
    @Environment(\.dismiss) private var dismiss
    @State private var pasted = ""
    @State private var error: String?
    @State private var cameraExplained = false
    @State private var cameraUnavailable = false

    // `isAvailable` is false until camera access is granted, so gating on it prevents
    // the first-time scanner presentation that triggers Apple's permission prompt.
    private var scannerSupported: Bool { DataScannerViewController.isSupported }

    var body: some View {
        VStack(spacing: Nibiru.Space.l) {
            HStack {
                NibiruCaption(text: "Intră în constelație")
                Spacer()
                Button("Închide", systemImage: "xmark") { dismiss() }
                    .labelStyle(.iconOnly).font(.system(size: 14, weight: .bold))
                    .frame(width: 40, height: 40).glassEffect(.regular.interactive(), in: .circle)
                    .accessibilityLabel("Închide scanarea")
            }.padding(.top, Nibiru.Space.xl)
            if scannerSupported {
                if cameraExplained {
                    QRScanner(onCode: { code in
                        if let info = GroupInfo(joinURL: code) { onJoin(info) } else { error = "Codul ăsta nu e o constelație." }
                    }, onUnavailable: {
                        cameraUnavailable = true
                        error = "Accesul la cameră nu este disponibil. Activează-l în Configurări sau lipește codul primit."
                    })
                    .clipShape(.rect(cornerRadius: Nibiru.Radius.base))
                    .frame(maxHeight: 380)
                    if cameraUnavailable {
                        Text("Lipește codul primit mai jos pentru a continua.")
                            .font(.footnote).foregroundStyle(Nibiru.textMuted)
                    }
                } else {
                    NibiruCard {
                        VStack(spacing: Nibiru.Space.m) {
                            Image(systemName: "camera.viewfinder")
                                .font(.system(size: 34)).foregroundStyle(Nibiru.pink)
                            Text("Scanează codul prietenului tău")
                                .font(.system(size: 19, weight: .semibold)).foregroundStyle(Nibiru.text)
                            Text("Constellation folosește camera doar ca să citească QR-ul de invitație. Apasă „Permite” în fereastra Apple care urmează.")
                                .font(.system(size: 15)).foregroundStyle(Nibiru.textMuted)
                                .multilineTextAlignment(.center)
                            Button("Deschide camera", systemImage: "arrow.right") {
                                withAnimation(.snappy) { cameraExplained = true }
                            }
                            .buttonStyle(.nibiruPink)
                        }
                        .frame(maxWidth: .infinity).padding(.vertical, Nibiru.Space.l)
                    }
                    .frame(maxHeight: 380)
                }
            } else {
                NibiruCard {
                    Text("Camera nu poate scana aici. Lipește codul primit de la prieteni.")
                        .foregroundStyle(Nibiru.textMuted)
                }
            }
            HStack(spacing: Nibiru.Space.s) {
                TextField("", text: $pasted, prompt: Text("Lipește codul").foregroundStyle(Nibiru.textMuted))
                    .autocorrectionDisabled().textInputAutocapitalization(.never)
                    .padding(.horizontal, 18).frame(height: 50)
                    .background(Nibiru.card, in: .capsule)
                Button("Intră") {
                    if let info = GroupInfo(joinURL: pasted) { onJoin(info) } else { error = "Codul ăsta nu e o constelație." }
                }
                .font(.system(size: 16, weight: .bold)).foregroundStyle(.black)
                .padding(.horizontal, 20).frame(height: 50)
                .background(Nibiru.pink, in: .capsule)
            }
            if let error { Text(error).font(.footnote).foregroundStyle(Nibiru.danger) }
            Spacer()
        }
        .padding(.horizontal, Nibiru.Space.xl)
        .background(Nibiru.bg)
        .presentationDetents([.large])
    }
}

/// VisionKit QR scanner: accepts the first valid code.
struct QRScanner: UIViewControllerRepresentable {
    let onCode: (String) -> Void
    let onUnavailable: () -> Void

    func makeUIViewController(context: Context) -> DataScannerViewController {
        let vc = DataScannerViewController(recognizedDataTypes: [.barcode(symbologies: [.qr])],
                                           qualityLevel: .balanced, recognizesMultipleItems: false,
                                           isHighFrameRateTrackingEnabled: false, isHighlightingEnabled: true)
        vc.delegate = context.coordinator
        do { try vc.startScanning() }
        catch { context.coordinator.onUnavailable() }
        return vc
    }

    func updateUIViewController(_ vc: DataScannerViewController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(onCode: onCode, onUnavailable: onUnavailable) }

    final class Coordinator: NSObject, DataScannerViewControllerDelegate {
        let onCode: (String) -> Void
        let onUnavailable: () -> Void
        private var done = false
        init(onCode: @escaping (String) -> Void, onUnavailable: @escaping () -> Void) {
            self.onCode = onCode
            self.onUnavailable = onUnavailable
        }

        func dataScanner(_ scanner: DataScannerViewController, didAdd items: [RecognizedItem], allItems: [RecognizedItem]) {
            for item in items {
                guard !done, case let .barcode(b) = item, let s = b.payloadStringValue, GroupInfo(joinURL: s) != nil else { continue }
                done = true
                scanner.stopScanning()
                onCode(s)
            }
        }
    }
}
