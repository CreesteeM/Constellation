# AI_USAGE — Constellation (HACKSTAGE, Art. 5.2)

## Instrumente AI
| Instrument | Model / versiune | Folosit pentru |
|---|---|---|
| Claude Code (desktop) | Claude Opus 5.5 (`claude-opus-5-5`) | Scaffold proiect, module iOS, dashboard |
| Codex | GPT-6 | Logo și iconiță Constellation (vector + Icon Composer) |

## Module generate sau asistate de AI
| Modul / folder | Generat / asistat | Agent | Note |
|---|---|---|---|
| `README.md`, `docs/demo-constellation.mp4`, `docs/screenshots/` | asistat | Codex GPT-6 | Ghid pentru demo pe unul sau două telefoane, pornire și teste, filmare și capturi din simulatorul iPhone 17 și dashboard-ul offline cu date fictive |
| `Constellation/Recap/`, `ConstellationTests/RecapTests.swift` | asistat | Codex GPT-6 | Desenarea constelației și reflexia pe card, aceleași date în previzualizare și la distribuire, teste pentru stelele suprapuse după regăsire și exportul la 1080 × 1920 |
| `Constellation/Messages/` | asistat | Codex GPT-6 | Tranziții pentru mesaje și livrare, replici rapide mai ușor de găsit și ecran de conversație goală |
| `Constellation/Finder/`, `ConstellationTests/FinderTests.swift` | asistat | Codex GPT-6 | Cadranul de apropiere, traseul scurt al săgeții, animația de regăsire și testul pentru trecerea între unghiuri |
| `Constellation/Map/`, `ConstellationTests/StarLayoutTests.swift` | asistat | Codex GPT-6 | Mișcare sincronizată a stelelor și liniilor, încadrare și poziționare a etichetelor, teste pentru deplasări și coliziuni |
| `dashboard/index.html` | asistat | Codex GPT-6 | Demo offline cu date simulate și conectare la gateway doar pentru adresele cu token de sesiune |
| `ConstellationWidget/`, `Constellation/LiveActivity/`, `ConstellationTests/ActivityAttributesTests.swift` | asistat | Codex GPT-6 | Afișarea prietenului apropiat, a distanței și a punctului de întâlnire în Live Activity, test pentru frecvența actualizărilor |
| `Constellation/Core/ConstellationStore.swift`, `ConstellationTests/DemoTests.swift` | asistat | Codex GPT-6 | Poziții distincte și cronometru comun în demo, separarea prietenilor simulați de grupul real, resetarea între repetiții și teste cu două instanțe ale aplicației |
| `SPEC.md` | scris înainte de eveniment (fără cod), cercetare asistată de AI | — | Permis de Art. 5.2 |
| `AGENTS.md`, `CLAUDE.md` | asistat | Claude Code | |
| `Constellation-Logo.svg`, `Constellation/AppIcon.icon` | generate în Codex și Icon Composer | Codex | Logo vectorial și iconiță iOS în Icon Composer, pe negru cu stele roz `#FFA0D1`; fără marca NIBIRU |
| `Constellation/Map/MapScreen.swift` | asistat | Codex GPT-6 | Harta oficială ca fundal, cu markere și etichete pentru locațiile din legendă (Claude Code) |
| `Constellation/Map/SiteTerrain.swift` | asistat | Codex GPT-6 | Unificarea conturului mării între harta festivalului și împrejurimi, folosind geometria coastei OSM |
| `Constellation/Map/POIMarkers.swift`, POI-urile din `SiteMap.swift` | generat, integrat de Claude Code | Codex GPT (orchestrat de Claude Code) | Markere SF Symbols per tip; locațiile din legenda hărții oficiale plasate pe hartă |
| `dashboard/index.html` | generat | Claude Code | Dashboard F8: heatmap Canvas 2D pe harta oficială, generator simulat, suprimare k, flux SOS fictiv |
| `Constellation/Core`, `Constellation/Mesh`, `Constellation/Messages`, `dashboard/gateway.py`, flux SOS live din `dashboard/index.html` | asistat | Codex GPT-6 | Cerere de ajutor BLE, gateway HTTP local, confirmare staff și UI; prototip de demo |
| `Config/Constellation-Info.plist`, `project.yml` | asistat | Codex GPT-6 | Descrierea permisiunii de rețea locală și excepția ATS strict pentru gateway-ul LAN de demo |
| `Constellation/Mesh/BLEMesh.swift`, `Constellation/Location/LocationService.swift`, `Constellation/Core/ConstellationStore.swift`, `Constellation/Messages/SOSRequestSheet.swift`, `ConstellationTests/BLEMeshLifecycleTests.swift` | asistat | Codex GPT-6 | Oprirea BLE/locației și ștergerea stării relay la ieșirea din grup; explicație corectă despre confidențialitatea poziției SOS; test pentru oprirea și repornirea transportului |

## Biblioteci și asset-uri terțe
| Nume | Licență | Unde |
|---|---|---|
| MapLibre GL JS (versiune fixată) | BSD-3-Clause | `dashboard/vendor/` |
| Space Grotesk (variable, google/fonts) | SIL OFL 1.1 | `Shared/Fonts/` (+ `SpaceGrotesk-OFL.txt`) |

## Date
- **Harta NIBIRU:** harta oficială 2026 de pe nibiru.net/harta (`harta-oficiala-2026-v2.webp`), inclusă ca `Constellation/Resources/nibiru_map.webp`. Material NIBIRU, **permisiunea de folosire trebuie confirmată cu organizatorul** (regula HACKSTAGE privind materialele terților).
- **Georeferențiere:** din OpenStreetMap (© contribuitorii OpenStreetMap, ODbL): Str. Henri Coandă × Str. Emil Costinescu, calea ferată 800, conturul „Nibiru” (events_venue); pinul Google Maps „NIBIRU Costinesti” de pe nibiru.net/cum-ajungi.
- **Program:** artiști și scene reale de pe nibiru.net (calendar 2027, Galaxia Festival 2026/2027, Promenada Center Stage, Berăria Nibiru). Orele de pe Arena sunt ilustrative.
- Poziții, prieteni simulați (Mihai, Ioana), heatmap, SOS: **fictive**.

## Conținut generat de AI
- _de etichetat aici orice imagine / text generat._
| `Constellation/App/OnboardingView.swift` | asistat | Codex GPT-6 | Respirație subtilă pentru planeta onboarding; oprită când Reduce Motion e activ |
| `Constellation/LiveActivity/LiveActivityController.swift` | asistat | Codex GPT-6 | Serializare și invalidare update-uri după încheiere; închide toate activitățile Constellation active |
| `README.md` | generat | Codex GPT-6 | Documentație GitHub în română pentru prototipul iOS și dashboard |
| `docs/screenshots/map-demo.png` | captură | Codex GPT-6 | Captură din simulatorul iPhone 17 pentru galeria README; date fictive |
| `Constellation/Map/MapScreen.swift` | asistat | Codex GPT-6 | Microanimații tactile pentru controalele hărții, etichete VoiceOver și tranziție animată pentru modul de plasare pin |
| `Constellation/Map/ProposalCard.swift`, `Constellation/Map/MapScreen.swift` | asistat | Codex GPT-6 | Cardul propunerii este centrat pe ecran și limitat la aproximativ jumătate din înălțime |
| `Constellation/Map/SiteTerrain.swift`, `Constellation/Map/MapScreen.swift` | asistat | Codex GPT-6 | Paleta terenului hărții schimbată la negru-plum, mov și accente roz pentru a se potrivi interfeței aplicației |
| `Constellation/Location/SiteMap.swift` | asistat | Codex GPT-6 | Opțiuni pentru propunerile de grup: shot-uri, concert KISS FM, apă, mâncare, pauză, scenă, loc liniștit și ieșire |
| `Constellation/Map/MapScreen.swift` | asistat | Codex GPT-6 | Încadrare inițială mai apropiată pe zona festivalului și fundal continuu în afara hărții |
| `Constellation/Map/MapScreen.swift`, `ConstellationTests/MeshTests.swift` | asistat | Codex GPT-6 | Zoom-ul cu două degete păstrează punctul de focalizare sub degete; test pentru păstrarea punctului pe hartă |
| `Constellation/LiveActivity/LiveActivityController.swift` | asistat | Codex GPT-6 | Capturează identificatorii activităților pentru închidere serializată, compatibilă Swift 6 |
| `Constellation/Group/GroupSheets.swift`, `Constellation/Messages/MessagesSheet.swift`, `Constellation/Recap/RecapSheet.swift` | asistat | Codex GPT-6 | Închidere explicită pentru sheet-uri, feedback la copierea invitației, chip-uri scrollabile și controale mai ușor de folosit |
| `Constellation/Messages/SOSRequestSheet.swift` | asistat | Codex GPT-6 | Confirmarea SOS cere apăsare continuă de 3 secunde și afișează progresul până la trimitere |
| `Constellation/Finder/FinderView.swift` | asistat | Codex GPT-6 | Comutator accesibil pentru ARKit Camera Assistance și fallback explicit pentru dispozitive/demo fără suport |
| `Constellation/Finder/FinderView.swift`, `Constellation/Mesh/SimulatedFriends.swift` | asistat | Codex GPT-6 | Camera Assistance simulată în modul demo, rază extinsă pentru săgeată și marcaj vizibil DEMO |
| `Constellation/Finder/FinderView.swift`, `Constellation/Mesh/SimulatedFriends.swift` | asistat | Codex GPT-6 | Săgeata direcțională simulată este afișată implicit la găsirea prietenilor; asistența cameră extinde raza de măsurare |
| `Constellation/Finder/FinderView.swift` | asistat | Codex GPT-6 | Instrucțiuni UWB pentru ambele persoane; afișarea reciprocă a distanței și direcției |
| `Constellation/Finder/NearbyFinder.swift`, `Constellation/Finder/FinderView.swift` | asistat | Codex GPT-6 | Camera Assistance pornește automat pe dispozitivele compatibile; explică alinierea UWB și revine la măsurarea distanței când AR nu pornește |
| `Constellation/Finder/FinderView.swift`, `Constellation/Finder/FinderCameraPreview.swift` | asistat | Codex GPT-6 | Preview live VisionKit cu săgeată UWB animată și progres vizual către coleg |
| `Constellation/Finder/FinderView.swift`, `Constellation/Finder/FinderCameraPreview.swift` | asistat | Codex GPT-6 | Ghid vizual pentru permisiunea camerei, gestionarea refuzului și deschiderea configurărilor |
| `Constellation/Finder/FinderView.swift` | asistat | Codex GPT-6 | Eliminarea controlului separat de Camera Assistance; rămâne doar meniul camerei live |
| `Constellation/Finder/NearbyFinder.swift`, `Constellation/Finder/FinderCameraPreview.swift` | asistat | Codex GPT-6 | Oprirea Camera Assistance UWB automate și reducerea scanării preview-ului la coduri QR pentru a evita conflictul camerei |
| `Constellation/Finder/FinderView.swift` | asistat | Codex GPT-6 | HUD de cameră cu stări distincte pentru căutare, direcție fixată și apropiere de coleg |
| `Constellation/Finder/NearbyFinder.swift` | asistat | Codex GPT-6 | Corectarea conversiei vectorului UWB în unghiul săgeții |
| `Constellation/Messages/`, `Constellation/Core/Models.swift`, `Constellation/Mesh/Packet.swift` | asistat | Codex GPT-6 | Mesaje text libere cu limită de 80 de caractere, transportate criptat și afișate în conversație |
| `Constellation/Map/MapScreen.swift` | asistat | Codex GPT-6 | Plasarea pinului prin atingerea hărții și listă de prieteni cu locație, acțiune de ghidare UWB și prieteni demo |
| `Constellation/Core/ConstellationStore.swift`, `Constellation/Mesh/Packet.swift`, `ConstellationTests/MeshTests.swift` | asistat | Codex GPT-6 | Sincronizarea prin BLE a momentului de pornire și oprire a programului demo în constelație |
| `Constellation/Map/SiteTerrain.swift` | asistat | Codex GPT-6 | Prima versiune de decor exterior a fost înlocuită cu geometrie OSM în rândul următor |
| `Constellation/Map/SiteContextData.swift`, `Constellation/Map/SiteTerrain.swift`, `Constellation/Map/MapAboutSheet.swift` | asistat | Codex GPT-6 | Drumuri, clădiri, cale ferată, zone verzi, plajă, lac și coastă din Costinești proiectate din OpenStreetMap; stilizate cu paleta hărții, date ODbL 1.0, atribuire în Despre aplicație |
| `SPEC.md` | asistat | Codex GPT-6 | Răspuns de prezentare despre rolul backend-ului într-un pilot cu NIBIRU |
| `Constellation/Map/ProposalCard.swift`, `Constellation/Map/MapScreen.swift`, `Constellation/Core/`, `Constellation/Mesh/Packet.swift`, `Constellation/Mesh/SimulatedFriends.swift`, `ConstellationTests/MeshTests.swift` | asistat | Claude Opus 5.5 | Propunere de întâlnire cu oră („X propune”), pop-up cu Vin / Nu vin, răspunsuri RSVP prin BLE și propunere demo de la Mihai |
| `Constellation/Mesh/Gossip.swift`, `Constellation/Mesh/BLEMesh.swift`, `Constellation/Mesh/GroupCrypto.swift`, `Constellation/Core/ConstellationStore.swift`, `ConstellationTests/MeshTests.swift` | asistat | Claude Opus 5.5 | Mesh la scară de mulțime: timeout la conexiuni, scanare fără duplicate, backpressure la scrieri, suprimare după numărul de copii, un loc per expeditor, prioritate pentru grup și SOS, cadență cu heartbeat de 60 s |
| `Constellation/Mesh/BLEMesh.swift`, `Constellation/Location/LocationService.swift` | asistat | Claude Opus 5.5 | State restoration BLE (central + peripheral) și `CLBackgroundActivitySession` pentru poziție în background |
| `Constellation/Map/MapScreen.swift`, `Constellation/Map/ProposalCard.swift`, `Constellation/Mesh/SimulatedFriends.swift`, `Constellation/Schedule/Schedule.swift`, `dashboard/index.html` | asistat | Claude Opus 5.5 | Card de propunere pe Liquid Glass (Vin / Nu vin / Mai târziu, numărătoare live); linii de constelație cu glow și gradient în culorile stelelor, scântei pe linie la fiecare poziție nouă cu „prin N telefoane”, artiști fictivi în program |
| `Constellation/Mesh/Gossip.swift`, `Constellation/Core/ConstellationStore.swift`, `ConstellationTests/MeshTests.swift`, `README.md` | asistat | Claude Opus 5.5 | Pachetele duse pentru alții salvate pe disc (`gossip.bin`) și restaurate la pornire; secțiunea despre mesh din README |
| `Constellation/Mesh/SimulatedFriends.swift`, `Constellation/Finder/FinderView.swift`, `Constellation/Core/ConstellationStore.swift` | asistat | Codex GPT-6 (orchestrat de Claude Code) | Demo „Găsește-l” pornește de la 25 m; Radu și Bianca ca prieteni simulați; mesaje demo variate; cald/rece din distanța UWB; buton cameră glass; regăsiri numărate în recap |
| `Constellation/Recap/RecapSheet.swift`, `Constellation/Messages/SOSRequestSheet.swift`, `Constellation/Map/MapAboutSheet.swift` | asistat | Codex GPT-6 (orchestrat de Claude Code) | Recap randat la 360×640 și scalat, dată în română, singular/plural; sheet SOS derulabil cu poziție implicită și setări demo ascunse; „Cum funcționează” și confidențialitate în Despre |
| `Constellation/Map/MapScreen.swift`, `Constellation/Map/SiteTerrain.swift` | asistat | Claude Opus 5.5 | Pentru demo-ul de prezentare: steaua proprie se mută prin tragere (nu la tap), confirmare la ieșirea din constelație, recentrare care încadrează toate stelele, zoom maxim 2,5×, etichete POI ascunse sub stele, badge-uri vizibile, „N stele pe hartă”, marea fără margine vizibilă |
| `dashboard/index.html` | asistat | Claude Opus 5.5 | Dashboard pentru pitch: doar terenul festivalului din harta oficială (fără titlu, logo și legendă NIBIRU), heatmap cu hotspot-uri rotunde fără ceață uniformă, pornire pe pauză la 23:35 cu un SOS activ, zoom pe SOS fără bandă neagră |
| `Constellation/Map/MapScreen.swift` | asistat | Codex GPT-6 | Panou de propunere mai înalt, cu sugestii pe categorii, emoji și selecții Liquid Glass |
| `Constellation/Map/MapScreen.swift` | asistat | Codex GPT-6 | Insigne cu simboluri SF stilizate în roz și mov, cu accente stelare, în locul emoji-urilor standard |
| `Constellation/Finder/NearbyFinder.swift`, `Constellation/Finder/FinderView.swift`, `Constellation/Core/ConstellationStore.swift`, `ConstellationTests/FinderTests.swift` | asistat | Claude Opus 5.5 | UWB mai robust: retrimitere automată a tokenului cât timp cauți, tokenuri vechi ignorate, cerere explicită pentru cameră, fallback fără cameră la orice eroare AR, sesiune pasivă fără cameră, indicații de mișcare pentru fixarea săgeții, camera live ascunsă cât timp ARKit folosește camera |
| `Constellation/Core/ConstellationStore.swift`, `Constellation/App/OnboardingView.swift`, `Constellation/Messages/MessagesSheet.swift`, `Constellation/Map/MapScreen.swift`, `Constellation/Map/MemberSheet.swift`, `Constellation/Finder/FinderView.swift`, `Constellation/Location/SiteMap.swift`, `ConstellationTests/MeshTests.swift` | asistat | Claude Opus 5.5 | QA: bannere în foreground după repornire, fără nume gol la intrarea cu QR, Return trimite mesajul, eticheta de întâlnire încape în pachet (test), ieșirea din grup și oprirea demo-ului șterg starea și poziția fictivă, pinul nou apare deasupra panoului, copy neutru în Finder |
| `Constellation/Map/`, `ConstellationTests/TerrainTests.swift` | asistat | Codex GPT-6 | Gesturi separate de deplasare și zoom, reutilizarea geometriei, randarea terenului și marcajelor într-un singur Canvas, test pentru filtrarea marcajelor de la marginile ecranului |
| `Constellation/Core/ConstellationStore.swift`, `ConstellationTests/SessionTests.swift` | asistat | Codex GPT-6 | Oprire și reluare manuală a sesiunii, păstrarea grupului și a stării de oprire, curățarea serviciilor la notificarea de terminare și test pentru traficul din pauză |
| `Constellation/Map/MapScreen.swift`, `Constellation/Map/StoppedSessionView.swift` | asistat | Codex GPT-6 | Comanda „Oprește sesiunea” din meniul hărții și ecranul cu „Reia sesiunea” |
