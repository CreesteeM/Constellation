# AI_USAGE — Constellation (HACKSTAGE, Art. 5.2)

## Instrumente AI
| Instrument | Model / versiune | Folosit pentru |
|---|---|---|
| Claude Code (desktop) | Claude Opus 5.5 (`claude-opus-5-5`) | Scaffold proiect, module iOS, dashboard |
| Codex | GPT-6 | Logo și iconiță Constellation (vector + Icon Composer) |

## Module generate sau asistate de AI
| Modul / folder | Generat / asistat | Agent | Note |
|---|---|---|---|
| `SPEC.md` | scris înainte de eveniment (fără cod), cercetare asistată de AI | — | Permis de Art. 5.2 |
| `AGENTS.md`, `CLAUDE.md` | asistat | Claude Code | |
| `Constellation-Logo.svg`, `Constellation/AppIcon.icon` | generate în Codex și Icon Composer | Codex | Logo vectorial și iconiță iOS în Icon Composer, pe negru cu stele roz `#FFA0D1`; fără marca NIBIRU |
| `Constellation/Map/MapScreen.swift` | asistat | Codex GPT-6 | Harta oficială ca fundal, cu markere și etichete pentru locațiile din legendă (Claude Code) |
| `Constellation/Map/POIMarkers.swift`, POI-urile din `SiteMap.swift` | generat, integrat de Claude Code | Codex GPT (orchestrat de Claude Code) | Markere SF Symbols per tip; locațiile din legenda hărții oficiale plasate pe hartă |
| `dashboard/index.html` | generat | Claude Code | Dashboard F8: heatmap Canvas 2D pe harta oficială, generator simulat, suprimare k, flux SOS fictiv |
| `Constellation/Core`, `Constellation/Mesh`, `Constellation/Messages`, `dashboard/gateway.py`, flux SOS live din `dashboard/index.html` | asistat | Codex GPT-6 | Cerere de ajutor BLE, gateway HTTP local, confirmare staff și UI; prototip de demo |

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
| `Constellation/Map/MapScreen.swift` | asistat | Codex GPT-6 | Încadrare inițială mai apropiată pe zona festivalului și fundal continuu în afara hărții |
| `Constellation/LiveActivity/LiveActivityController.swift` | asistat | Codex GPT-6 | Capturează identificatorii activităților pentru închidere serializată, compatibilă Swift 6 |
| `Constellation/Group/GroupSheets.swift`, `Constellation/Messages/MessagesSheet.swift`, `Constellation/Recap/RecapSheet.swift` | asistat | Codex GPT-6 | Închidere explicită pentru sheet-uri, feedback la copierea invitației, chip-uri scrollabile și controale mai ușor de folosit |
| `Constellation/Finder/FinderView.swift` | asistat | Codex GPT-6 | Comutator accesibil pentru ARKit Camera Assistance și fallback explicit pentru dispozitive/demo fără suport |
| `Constellation/Finder/FinderView.swift`, `Constellation/Mesh/SimulatedFriends.swift` | asistat | Codex GPT-6 | Camera Assistance simulată în modul demo, rază extinsă pentru săgeată și marcaj vizibil DEMO |
| `Constellation/Finder/FinderView.swift` | asistat | Codex GPT-6 | Instrucțiuni UWB pentru ambele persoane; afișarea reciprocă a distanței și direcției |
