# Constellation — reguli pentru agenți

1. Citește `SPEC.md` înainte de orice. E sursa de adevăr (funcții §5, arhitectură §6, design §7).
2. Lucrezi **doar în folderul tău** (tabelul din SPEC §6.2 / §8.2). Ai nevoie de un model nou? Cere-l lead-ului în `Constellation/Shared/`.
3. Nu atingi `*.xcodeproj/project.pbxproj`, Info.plist, entitlements, `Shared/`, `App/`, `Resources/` (doar lead-ul).
4. iOS 26+, SwiftUI, Swift 6. **Fără dependențe externe în iOS.** Doar: CoreBluetooth, NearbyInteraction, CoreLocation, ActivityKit, CryptoKit, VisionKit, CoreImage, SwiftUI, UserNotifications.
5. Ecranele citesc din `ConstellationStore` (`@Observable`). Scrierile trec prin store, niciodată direct în transport.
6. Logica netrivială (codec, dedup, proiecție, crypto) are **un** test rulabil (Swift Testing).
7. Copy în română, cu „tu”, NIBIRU mereu cu majuscule (SPEC §7.5). Date doar fictive.
8. Commit-uri mici, pe branch-ul tău (`agent/<litera>-<modul>`). Integrează lead-ul.
9. Marchează în `AI_USAGE.md` ce ai generat (o linie per modul).
10. Build înainte de commit: `xcodebuild -scheme Constellation -destination 'generic/platform=iOS Simulator' build`.
