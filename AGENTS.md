# Constellation — reguli pentru agenți

1. Citește `SPEC.md` înainte de orice. E sursa de adevăr (funcții §5, arhitectură §6, design §7).
2. Lucrezi **doar în folderul tău** (tabelul din SPEC §6.2 / §8.2). Ai nevoie de un model nou? Cere-l lead-ului în `Constellation/Shared/`.
3. Nu atingi `project.yml`, `*.xcodeproj`, `Config/` (Info.plist), `Shared/` (la rădăcină, comun app + widget), `Constellation/App/`, `Constellation/Resources/` (doar lead-ul). Proiectul se generează cu `xcodegen generate`. Folderele sunt sincronizate: un fișier nou într-un folder existent intră automat în target, fără regenerare. Testele merg în `ConstellationTests/<Modul>Tests.swift`.
4. iOS 26+, SwiftUI, Swift 6. **Fără dependențe externe în iOS.** Doar: CoreBluetooth, NearbyInteraction, CoreLocation, ActivityKit, CryptoKit, VisionKit, CoreImage, SwiftUI, UserNotifications.
5. Ecranele citesc din `ConstellationStore` (`@Observable`). Scrierile trec prin store, niciodată direct în transport.
6. Logica netrivială (codec, dedup, proiecție, crypto) are **un** test rulabil (Swift Testing).
7. Copy în română, cu „tu”, NIBIRU mereu cu majuscule (SPEC §7.5). Date doar fictive.
8. Commit-uri mici, pe branch-ul tău (`agent/<litera>-<modul>`). Integrează lead-ul.
9. Marchează în `AI_USAGE.md` ce ai generat (o linie per modul).
10. Test înainte de commit: `xcodebuild -scheme Constellation -destination 'platform=iOS Simulator,name=iPhone 17' test`.
11. După schimbări de interfață, construiește, rulează aplicația pe simulatorul iPhone 17 și verifică ecranul modificat în aplicație. Pentru funcțiile BLE, verifică și pe două iPhone-uri fizice.
