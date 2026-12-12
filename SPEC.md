# Constellation — specificație de proiect pentru HACKSTAGE (NIBIRU, Live & Festivals)

> **Ce este fișierul ăsta.** Spec-ul complet și de sine stătător al aplicației „Constellation”. Se pune în rădăcina unui folder de proiect gol, ca `SPEC.md`, și se dă agenților de cod (Claude Code / Codex) care lucrează în paralel în ziua hackathonului. **Nu conține cod.** Art. 5.2 din regulamentul HACKSTAGE interzice codul scris înainte de eveniment. Aici sunt doar nume de API-uri, chei Info.plist, liste de câmpuri și pași în pseudo-limbaj.
>
> **Legendă de încredere:** **[V]** = verificat într-o sursă primară (documentație Apple, regulament, CSS-ul nibiru.net etc.). **[N]** = neverificat: inferență sau cunoștințe generale, de validat pe device sau în Xcode.

> **TERMEN URGENT:** înscrierea la HACKSTAGE se închide **7 dec 2026, 23:59** **[V]**[^rules]. Echipele selectate sunt anunțate pe **9 dec, 12:00** și trebuie să confirme în 24 h. La confirmare se declară hardware-ul: 2 iPhone-uri și laptop **[V]**[^rules]. O echipă are **2–6 membri** **[V]**, deci e nevoie de cel puțin un coechipier.

---

## 1. TL;DR

**Ce:** Constellation e un strat offline-first pentru iPhone, pentru NIBIRU (Costinești). Fiecare prieten e o stea, iar grupul tău e o constelație desenată pe harta NIBIRU. Stelele sunt unite prin linii, iar linia se întinde când cineva se îndepărtează. Aplicația funcționează **fără semnal**, în patru straturi:
1. **Ultima poziție GPS cunoscută.** GPS-ul merge fără date mobile. Poziția circulă de la telefon la telefon prin BLE, cu timestamp.
2. **Cald/rece prin BLE RSSI**, în raza de ~30 m.
3. **Săgeată UWB (Nearby Interaction)** pe un ecran „final approach”.
4. **Mesaje rapide predefinite**, transmise store-and-forward prin BLE.

Peste ele vin: un **Live Activity** cu countdown până la următorul set și cel mai apropiat prieten, un **dashboard web pentru organizatori** (heatmap anonim + SOS) și un **recap card** de share.

**Pentru cine:** cei ~42.000 de vizitatori pe zi ai NIBIRU (2,6M+ vizite în primul sezon) **[V]**[^zsn-season] și organizatorii care conduc deja un dispecerat central **[V]**[^agerpres].

**De ce câștigă:**
- **Impact (30%):** siguranță (SOS, densitate) plus durerea universală „mi-am pierdut prietenii”.
- **Functionality (25%):** demo live cu două iPhone-uri în **mod avion**.
- **Originality (20%):** metafora constelației plus radiouri stratificate plus relay în stil Find My.
- **Applicability (15%):** nu concurează aplicația oficială NIBIRU. Este **„stratul offline care lipsește din aplicația NIBIRU”** și poate fi livrat ca modul sau SDK în ea. În juriu stau Mihai Ionică (web developer NIBIRU / Beach, Please!) și Andrei Șelaru (CEO Beach, Please!) **[V]**[^hs].

**Linia de pitch:** *„La NIBIRU nu-ți pierzi niciodată constelația.”*

### Pitch-ul într-un paragraf
Primul sezon NIBIRU a avut peste 2,6 milioane de vizite, cu aproximativ 42.000 de oameni pe zi pe aceeași plajă **[V]**[^zsn-season]. Organizatorii Beach, Please! au triplat antenele de telefonie în 2025 **[V]**[^agerpres]: semnalul e o problemă cunoscută la scara asta. Constellation e stratul offline care lipsește din aplicația NIBIRU. Prietenii tăi apar ca stele pe harta festivalului chiar și în mod avion. Pozițiile sar din telefon în telefon prin Bluetooth, o săgeată UWB te duce în ultimii metri, iar Lock Screen-ul îți arată cât mai e până la următorul set și cât de departe e cea mai apropiată stea. Pentru organizatori, fiecare telefon devine un senzor anonim de densitate a mulțimii, plus un canal SOS care merge și când rețeaua nu merge. Fără cont, fără server pentru funcțiile de bază, ca modul în aplicația pe care oamenii o au deja.

### Textul pentru formularul de înscriere
| Câmp | Valoare |
|---|---|
| Nume echipă | **Constellation** |
| Provocare | **Live & Festivals** |
| Idee (EN, 283 caractere) | *Constellation is the offline layer missing from the NIBIRU app. When 40k+ people a day saturate the network, your friends stay on the map: GPS positions hop phone-to-phone over Bluetooth, a UWB arrow guides the last meters, and organizers get an anonymous crowd heatmap and SOS feed.* |

Atenție la Art. 4.5. Proiectul trimis la înscriere pentru evaluarea „calității tehnice a platformei” **nu poate fi proiectul de la eveniment** **[V]**[^rules]. La câmpul de portofoliu, trimite aplicația existentă din App Store (cu Live Activities, widgets, BLE, StoreKit), nu Constellation. Verifică exact ce câmpuri are formularul **[N]**.

---

## 2. Regulile HACKSTAGE care afectează build-ul

### 2.1 Reguli și calendar
| Regulă / dată | Ce înseamnă pentru noi | Sursă |
|---|---|---|
| Eveniment 12–13 dec 2026, HALO Events, București, organizat de Global Records Group. Fond de premii €15.000 (€10k / €3k / €2k) | — | **[V]**[^hs] |
| Locația se închide pe **12 dec la 22:00** și se redeschide pe **13 dec la 09:00** | Nu sunt 24 h continue la fața locului. Ora de start din 12 dec nu e publicată („coming soon”) | **[V]**[^rules] **[N]** ora de start |
| **Predare: 13 dec, 10:00–11:00**. Proiectele întârziate nu intră în jurizare | Predăm la **10:00–10:15**, nu la 10:59 | **[V]**[^rules] |
| Juriul trece pe la echipe în timpul lucrului și alege **max. 11 echipe** pentru demo | Ne trebuie un demo „walkthrough-ready” din **seara de 12 dec** | **[V]**[^rules] |
| Finaliștii au **4 min prezentare live + max. 3 min întrebări**, pe 13 dec, 11:00–13:00 | Vezi scriptul din §10 | **[V]**[^rules] |
| Ponderi: **Impact 30 / Functionality 25 / Originality 20 / Applicability 15 / Presentation 10**. Scor 1–4 pe criteriu. **Sub media ponderată de 2,5 nu se acordă premiu.** Departajare: Impact, apoi Functionality | Un demo spectaculos care nu merge pierde | **[V]**[^rules] |
| **Fără cod scris înainte** de eveniment pentru provocarea aleasă. Se pot aduce ideea, schițele și cercetarea | Spec-ul ăsta e permis. Codul din repetiții **nu se refolosește** | **[V]**[^rules] |
| Bibliotecile open-source sunt permise cu respectarea licenței. **Trebuie documentate bibliotecile, dataseturile, instrumentele AI și părțile generate sau asistate de AI** | Fișier `AI_USAGE.md` în repo (§8.7) | **[V]**[^rules] |
| **Date de test doar fictive.** Fără date personale reale în instrumentele AI. Conținutul AI trebuie etichetat. Muzica, imaginile, numele și mărcile terților au nevoie de permisiune, cu excepția materialelor oferite de organizator | Artiști fictivi în program. Harta NIBIRU: cere permisiunea sau folosește material de la organizator (§12) | **[V]**[^rules] |
| Interzis filmatul sau fotografiatul persoanelor fără consimțământ | Video-ul de backup se filmează doar cu membrii echipei, cu acordul lor | **[V]**[^rules] |
| **IP:** drepturile rămân la echipă. Organizatorul are **opțiune exclusivă 12 luni de a cumpăra drepturile cu €1.000 brut** pe proiect. Proiectul trebuie să rămână accesibil 12 luni. Repo-ul privat trebuie să dea acces de citire juriului | Hotărâți înainte dacă sunteți de acord. Opțiunea nu acoperă părțile open-source | **[V]**[^rules] |
| Participanții folosesc conturile lor AI și le plătesc | Abonamente Claude Code / Codex active și cu limite suficiente | **[V]**[^rules] |

### 2.2 Cum punctează Constellation pe fiecare criteriu
| Criteriu (pondere) | Ce arătăm concret | Risc / cum îl acoperim |
|---|---|---|
| **Impact (30%)** | Problema e universală: 40% din festivalierii UK folosesc deja live location sharing (sondaj comandat de Vodafone) **[V]**[^vodafone26]. Siguranța: heatmap de densitate + SOS. Astroworld a arătat ce înseamnă lipsa vizibilității asupra densității **[V]**[^houston-landing] | Nu afirmăm căderi de rețea nesusținute la NIBIRU. Argumentăm prin scară și prin antenele triplate |
| **Functionality (25%)** | Două telefoane în mod avion: harta se actualizează, mesajul ajunge, cald/rece, săgeata UWB, Live Activity pe Lock Screen | „Mod demo” ascuns cu prieteni simulați (§8.5) și video de backup |
| **Originality (20%)** | Metafora constelației (liniile se întind), localizare stratificată GPS → BLE → UWB, relay criptat în stil Find My, nu chat public | Diferențierea față de FireChat / Bridgefy / bitchat (§4) |
| **Applicability (15%)** | Modul în aplicația NIBIRU, deci densitate de mesh din ziua 1. Dashboard pentru dispeceratul existent (100 camere CCTV legate de dispecerat la BP 2025) **[V]**[^agerpres] | Recunoaștem că integrarea depinde de stack-ul lor (necunoscut, §12) |
| **Presentation (10%)** | Story în 4 min, demo fizic (prietenul se plimbă prin sală), recap card la final | Pitch repetat de 2× dimineața |

---

## 3. Contextul NIBIRU și problema

### 3.1 Cifre pentru pitch (toate raportate de organizator)
| Cifră | Detaliu | Sursă |
|---|---|---|
| **2,6M+ vizite** în primul sezon (2M+ doar NIBIRU) | ~**42.000/zi** în medie, ~50.000/zi cu cele 5 zile Beach, Please!. 300 de evenimente, 500+ artiști | **[V]**[^zsn-season] |
| 282.000 de vizitatori în primele 4 zile. 1.000.000 de vizite pe 10 aug 2026 | — | **[V]**[^zsn-282k][^zsn-1m] |
| Sezonul 2027: **24 iun – 5 sept (74 de zile)** | „74 de zile de entertainment non-stop” | **[V]**[^zsn-season][^nibiru-html] |
| Peste un sfert din turiștii străini înregistrați în Constanța au venit la NIBIRU / BP. Costinești a avut ~+45% creștere turistică | Străinii pe roaming au nevoie de offline | **[V]**[^zsn-foreign][^zsn-growth] |
| Beach, Please! 2025: **de 3 ori mai multe antene** decât în 2024, zone de telefonie fixă gratuită, ~500.000 de participanți în 5 zile, 70% cu vârste 18–25 | Cea mai bună dovadă românească că semnalul e o problemă cunoscută | **[V]**[^agerpres] (comunicat al organizatorului) |
| Siguranță la BP 2025: 800 de agenți de pază, 150 de medici și voluntari, 4 puncte medicale + 2 spitale mobile, **100 de camere CCTV legate de dispeceratul central** | Dashboard-ul nostru completează un dispecerat existent | **[V]**[^agerpres] |
| Aplicația oficială NIBIRU: ~9.000 de descărcări în ziua lansării | Canal de distribuție gata făcut | **[V]**[^zsn-app] (presă derivată de la organizator) |

### 3.2 Pain points
| Problemă | Dovadă | Ce face Constellation |
|---|---|---|
| Rețea aglomerată când zeci de mii de oameni stau într-o celulă | Antenele triplate la BP 2025 **[V]**[^agerpres]. Explicația fizică generală (o antenă servește foarte mulți oameni) **[V]**[^guardian] | Totul merge peer-to-peer, fără rețea |
| Te pierzi de prieteni | 40% folosesc live location, 80% spun că rețeaua contează pentru a ține legătura cu prietenii **[V]**[^vodafone26]. Find My / Snap Map / Life360 au toate nevoie de conectivitate | Constelația pe hartă, cald/rece, săgeată UWB, punct de întâlnire |
| Cozi și toalete aglomerate, vizibilitate slabă asupra densității | Astroworld: nu exista nicio metodă de monitorizare a densității în secțiunea fatală (expert în litigiu) **[V]**[^houston-landing][^texas] | Heatmap anonim pentru organizatori |
| Vrei să postezi amintiri | 74% plănuiesc să posteze amintiri, 76% spun că 2026 va fi sezonul în care vor posta cel mai mult **[V]**[^vodafone26] | Recap card de share |

**Nu spunem** că „rețeaua a căzut la NIBIRU”. Nu am găsit nicio sursă pentru căderi de semnal la NIBIRU sau BP **[V: absența a fost verificată]**. Construim argumentul pe scară și pe investiția organizatorilor.

### 3.3 Ce face deja aplicația oficială NIBIRU
- iOS „Nibiru” (id6787697821, `com.nibiru.nibiru`), publicată de LIVE EVENTS OPERATIONS SRL. v1.0 lansată pe 8 iul 2026, rating 4,3 (30 de recenzii), **min. iOS 15.1** **[V]**[^itunes].
- Funcții listate: calendar (150+ evenimente), lineup zilnic, cumpărare de bilete, bilete scanabile la poartă, pase Promenadă, ghid de locații **[V]**[^nibiru-appstore]. Plata la checkout e procesată prin BT iPay **[V]**[^nibiru-appstore].
- **Conflict de surse:** zilesinopti menționează „hartă interactivă” și notificări în timp real **[V]**[^zsn-app]. Listing-ul din App Store nu le menționează, iar site-ul are doar o hartă statică (`/harta`) **[V]**[^nibiru-html]. **Ce nu se vede în listing:** funcții sociale, găsirea prietenilor, mod offline **[N]**. De verificat instalând aplicația înainte de eveniment (§9).

---

## 4. Prior art și de ce suntem diferiți

| Produs | Ce a demonstrat | Lecția pentru noi | Sursă |
|---|---|---|---|
| **FireChat** (Open Garden) | ~100.000 de utilizatori noi în 22 h la Hong Kong în 2014. Un fact-check a găsit însă dovezi de folosire reală a mesh-ului într-un singur articol din zeci. Oprit din ~2018 | Cererea apare în vârfuri, dar retenția zilnică lipsește. Noi suntem **legați de eveniment** și distribuiți într-o aplicație pe care oamenii o au deja | **[V]**[^npr][^gv][^fc-wiki] |
| **Bridgefy** | Spart de criptografi în 2020 (Royal Holloway) și din nou în 2022 (USENIX: MITM, impersonare) | **Fără chat public broadcast**. Doar presets și poziții criptate cu cheia grupului | **[V]**[^rhul][^usenix] |
| **bitchat** (Dorsey, 2025) | Mesh BLE pe iOS, cu un whitepaper public foarte bun (TTL, dedup, store-and-forward). A ieșit cu o vulnerabilitate de impersonare și fără audit. Presa a numit explicit festivalurile ca use case | Copiem parametrii de gossip. Spunem onest ce nu protejăm | **[V]**[^bitchat-wp][^tc-bitchat][^tt-bitchat] |
| **Apple Find My** | Relay store-and-forward criptat end-to-end, crowd-sourced. Apple nu poate citi locația, iar proprietarul nu află cine a transmis-o | **Modelul de urmat**: pozițiile sunt criptate pentru grup, iar releele nu află nimic | **[V]**[^findmy] |
| **Crowd Connected** (Colocator) | SDK de localizare crowd-sourced în aplicațiile de festival, opt-in, folosit la 50+ festivaluri încă din 2017 | Heatmap-ul din telefoane e o categorie validată. Diferența noastră: **merge fără conectivitate** și vine din același modul ca găsirea prietenilor | **[V]**[^cc] |
| Aplicații mici din App Store (FestivAir, Bass Compass cu UWB, BUDDY, Chat Local, RaveTogether) | Promit găsirea prietenilor offline, fără tracțiune dovedită. Descrierile lor nu sunt verificate | Ideea nu e unică. Câștigul e **distribuția prin aplicația NIBIRU** și dashboard-ul pentru organizator | **[V: existența]**[^bass-compass][^buddy] |
| iBeacon la festivaluri (Coachella 2014, Bonnaroo cu 100+ beacons, Live Nation, SXSW cu 1.000+ Gimbal) | Activarea sponsorilor prin proximitate a funcționat. Beacon-urile ascunse în tufișuri pierdeau semnalul | La noi **telefoanele sunt beacon-urile**: zero hardware. Doar opt-in și agregat | **[V]**[^ai-coachella][^bonnaroo][^adexchanger] |

**Fraza de poziționare:** *„FireChat și Bridgefy au arătat că cererea există, dar au pierdut la retenție și la securitate. Constellation e îngust (un resort, un sezon), vine în aplicația pe care o ai deja și transmite locații criptate ca Find My, nu chat deschis.”*

---

## 5. Specificația funcțiilor

### 5.1 Prioritizare
| # | Funcție | Prioritate | Notă |
|---|---|---|---|
| F1 | Intrare offline în grup prin QR | **MUST** | Fără cont |
| F2 | Harta constelației pe harta NIBIRU (imagine inclusă în app, proiecție lat/long → pixel, SwiftUI `Canvas`) | **MUST** | Inima demo-ului |
| F3 | Gossip BLE pentru poziții și cald/rece RSSI | **MUST** | Transportul de bază |
| F4 | Ecranul „Final approach” cu săgeată UWB | **MUST** | Momentul „wow” |
| F5 | Live Activity: countdown până la următorul set (`Text(timerInterval:)`) + cel mai apropiat prieten | **MUST** | Lock Screen + Dynamic Island |
| F6 | Mesaje rapide predefinite prin BLE (store-and-forward, TTL, dedup) | **MUST** | — |
| F7 | Pin pentru punctul de întâlnire | **MUST** | — |
| F8 | Dashboard web pentru organizator (un singur HTML + MapLibre heatmap, date simulate, flux SOS) | **MUST** | Pe laptop |
| F9 | Recap card de share (`ImageRenderer` PNG + `ShareLink`) | **MUST** | Final de demo |
| F10 | Mod demo (prieteni și poziții simulate) | **MUST (intern)** | Plasa de siguranță |
| S1 | SOS către staff (criptat cu cheia staff, relay plus upload prin gateway) | STRETCH | În dashboard apare deja simulat |
| S2 | Zone de proximitate sponsor / brand (puncte de întâlnire sponsorizate) | STRETCH | Doar opt-in |
| S3 | Video recap vertical (`AVAssetWriter`) | STRETCH | 2–3 h **[N]** |
| S4 | Ranging UWB în background prin Live Activity (iOS 18.4+) | STRETCH | **[V]**[^ni] |
| — | Plăți / Festipay, Android, push, conturi / login, Wi-Fi Aware, MultipeerConnectivity, widget pe Home Screen | **SKIP** | Motivele în §6.1 |

### 5.2 User stories și criterii de acceptare

**F1 — Intrare în grup prin QR**
- *Ca festivalier, vreau să-mi adaug prietenii scanând un QR, fără internet și fără cont.*
- Acceptare:
  - [ ] Primul ecran cere doar un nume afișat. Culoarea stelei se alege automat.
  - [ ] „Creează constelația” generează `groupId` (UUID), `groupKey` (32 de octeți aleatori) și un nume, apoi afișează un QR (`CIFilter.qrCodeGenerator()`, nivel de corecție M) **[V]**[^datascanner].
  - [ ] „Intră în constelație” scanează cu `DataScannerViewController` (`.barcode(symbologies: [.qr])`) și acceptă automat primul QR valid **[V]**[^datascanner].
  - [ ] Fallback: câmpul „Lipește codul” (pentru device-uri unde `isSupported`/`isAvailable` e fals, sau dacă camera dă greș pe scenă).
  - [ ] Totul merge în mod avion. Max. **8 stele** pe grup.
  - [ ] Payload QR: `constellation://join?g=<groupId>&k=<base64url key>&n=<groupName>`. Se scanează din aplicație. Nu ne bazăm pe faptul că URL scheme-ul deschide aplicația **[N]**.

**F2 — Harta constelației**
- *Ca festivalier, vreau să-mi văd prietenii ca stele pe harta NIBIRU, cu linii între ei, și să-mi dau seama când cineva s-a îndepărtat.*
- Acceptare:
  - [ ] Harta site-ului e o imagine inclusă în aplicație (fără rețea, fără MapKit). Are zoom (`MagnifyGesture`) și pan (`DragGesture`), plus buton de recentrare pe mine.
  - [ ] Fiecare membru e o stea colorată cu inițiala lui. Eu sunt o stea mai mare, cu halou pink.
  - [ ] Liniile unesc stelele (arbore de cost minim sau lanț de vecin cel mai apropiat; O(n²) e ok sub 10 noduri). **Linia se întinde vizual** odată cu distanța: subțire, gradient pink → alb, opacitate în scădere. Peste **150 m** devine punctată și „tensionată” (o pulsație lentă) **[N: pragul e un knob de calibrare]**.
  - [ ] O poziție mai veche de **10 min** e afișată ca stea estompată, cu linie punctată și eticheta „acum 12 min”. Sursa poziției se vede: directă / prin releu (N salturi) / doar BLE.
  - [ ] Tap pe o stea deschide un sheet cu nume, distanță, vechimea poziției, proximitatea BLE și butoanele „Găsește-l” (F4) și „Trimite mesaj” (F6).
  - [ ] Totul se desenează într-un singur `Canvas` în `TimelineView(.animation)` (cu twinkle), iar timeline-ul e pus pe pauză când ecranul nu e vizibil sau e activ Low Power Mode **[V: Canvas + ImageRenderer]**[^imagerenderer] **[N: detaliile de animație]**.

**F3 — Gossip de poziții prin BLE și cald/rece**
- *Ca festivalier fără semnal, vreau ca ultima poziție a prietenilor să ajungă la mine prin telefoanele din jur.*
- Acceptare:
  - [ ] Cu ambele telefoane în mod avion (Bluetooth pornit), poziția lui B apare pe harta lui A în **≤ 10 s** cu aplicațiile în foreground.
  - [ ] Fiecare poziție are timestamp, iar câștigă cea mai nouă (last-write-wins per membru).
  - [ ] Indicatorul cald/rece din RSSI are 4 trepte: **„Foarte aproape” / „Aproape” / „Departe” / „În afara razei”**. RSSI-ul e netezit cu medie mobilă, iar pragurile sunt knob-uri de calibrare **[N]**.
  - [ ] Background: best-effort, documentat onest (§6.3).

**F4 — Final approach (săgeata UWB)**
- *Ca festivalier aflat la câțiva metri de prieten, vreau o săgeată care să-mi arate exact încotro s-o iau.*
- Acceptare:
  - [ ] Din sheet-ul prietenului, „Găsește-l” deschide un ecran full-screen în foreground.
  - [ ] Token-urile `NIDiscoveryToken` se schimbă prin legătura BLE existentă. Fiecare telefon pornește `NISession` cu `NINearbyPeerConfiguration(peerToken:)` **[V]**[^ni-init].
  - [ ] Cu `direction` disponibil: săgeată mare plus distanța în metri. Cu `direction == nil`: doar distanță plus cald/rece și textul „Ține telefonul vertical și rotește-te încet” **[V: direction e nil în afara conului]**[^ni-init].
  - [ ] Prietenul primește o notificare locală „Ana te caută”. Dacă deschide aplicația, vede și el săgeata spre tine (ranging reciproc).
  - [ ] Ieșirea de pe ecran oprește sesiunea (`invalidate`). La `sessionWasSuspended` se afișează „Revino în aplicație ca să continui” **[V]**[^ni-susp].
  - [ ] Toggle opțional „Asistență cameră” (`isCameraAssistanceEnabled`, doar dacă `supportsCameraAssistance`) **[V]**[^ni-config].

**F5 — Live Activity**
- *Ca festivalier, vreau să văd pe Lock Screen cât mai e până la următorul set și cât de departe e cea mai apropiată stea, fără să deschid aplicația.*
- Acceptare:
  - [ ] „Pornește seara” (sau automat la intrarea în grup) pornește activitatea din foreground cu `Activity.request(..., pushType: nil)` **[V]**[^la-start].
  - [ ] Countdown-ul merge fără niciun update (`Text(timerInterval:)` cu `.contentTransition(.numericText(countsDown:))` și lățime fixată cu `frame`) **[V]**[^timer][^la].
  - [ ] Cel mai apropiat prieten se actualizează din foreground și best-effort din callback-urile de background (BLE / locație).
  - [ ] `staleDate` = ultimul fix + 10 min, iar `context.isStale` afișează „Semnal pierdut • ultima poziție acum X min” **[V]**[^la].
  - [ ] Payload sub 4 KB **[V]**[^la]. Fără imagini mari, doar SF Symbols.
  - [ ] Funcționează și pe telefonul 2, după re-semnare (extensia nu e eliminată).

**F6 — Mesaje rapide offline**
- *Ca festivalier, vreau să trimit un mesaj scurt grupului chiar dacă nu am semnal, iar el să ajungă când cineva trece pe lângă.*
- Acceptare:
  - [ ] Presets (cod de 1 octet): „Sunt la scenă”, „Ne vedem la punctul de întâlnire”, „Unde ești?”, „Sunt OK”, „Am nevoie de apă”, „Bateria pe ducă”, „Plec acasă”, „Vino încoace”.
  - [ ] Destinație: tot grupul sau un singur membru. Status: „În rețea” (trimis cel puțin unui vecin), iar opțional „Livrat” dacă vine un ack.
  - [ ] Dedup: același mesaj nu apare de două ori, chiar dacă vine pe mai multe drumuri.
  - [ ] Mesajul sosit offline produce o notificare locală (`UNUserNotificationCenter`, fără push).
  - [ ] Fără text liber în v1 (decizie de securitate și moderare). Text liber de ≤ 80 de caractere = stretch.

**F7 — Punct de întâlnire**
- *Ca organizator de grup, vreau să pun un pin „ne vedem aici” pe hartă.*
- Acceptare:
  - [ ] Long-press pe hartă pune un pin cu etichetă (din presets: „La intrare”, „La roata mare”, „La bar”, plus eticheta „Aici”).
  - [ ] Pinul circulă prin gossip ca pachet `meet`, cu last-write-wins pe grup. Toți îl văd în ≤ 10 s în foreground.
  - [ ] Distanța până la pin apare în Live Activity (expanded) și în bara de jos a hărții.

**F8 — Dashboard pentru organizator**
- *Ca dispecer NIBIRU, vreau să văd unde e aglomerat și unde cineva a cerut ajutor.*
- Acceptare:
  - [ ] Un singur `dashboard/index.html`, fără build step, deschis local în browser.
  - [ ] MapLibre GL JS (versiune fixată, inclusă local, nu din CDN) cu un heatmap layer pe GeoJSON **[V]**[^maplibre-heat]. Fundalul e aceeași hartă NIBIRU ca în aplicație, georeferențiată.
  - [ ] Datele simulate sunt animate în timp (valuri spre scena cu headliner-ul, cozi la baruri și toalete). **Eticheta „Date simulate” e vizibilă permanent.**
  - [ ] Celulele cu mai puțin de **k = 5** dispozitive sunt ascunse. Un slider k arată principiul de confidențialitate.
  - [ ] Panou lateral SOS: listă (ora, zona, tipul, câte salturi a făcut). Elementele simulate sunt marcate, iar un SOS real apare dacă e implementat S1.
  - [ ] Opțional: endpoint minimal pentru upload prin gateway (§6.8).

**F9 — Recap card**
- *Ca festivalier, vreau o imagine frumoasă cu constelația mea din seara asta, ca s-o postez.*
- Acceptare:
  - [ ] View-ul de card (Canvas cu constelația, statistici, gradient) se randează cu `ImageRenderer` la 1080×1920 px (adică 360×640 pt la scale 3) **[V: ImageRenderer]**[^imagerenderer] **[N: valoarea implicită a scale-ului]**.
  - [ ] Cardul **nu conține** `Map`/`MKMapView`: ar ieși placeholder **[V]**[^imagerenderer].
  - [ ] `ShareLink` cu `Image` + `SharePreview`, plus „Salvează în Poze” (`NSPhotoLibraryAddUsageDescription`). Merge offline.
  - [ ] Fără Instagram Stories SDK (cere Facebook App ID) și fără TikTok Share Kit (cere client key și universal link, care se strică la re-semnare) **[V]**[^ig-stories][^tiktok].

**F10 — Mod demo**
- Acceptare:
  - [ ] Se activează ascuns (triple-tap pe titlu) și apare cu badge discret „DEMO”.
  - [ ] Poziția proprie e fixă pe Promenadă sau se trage cu degetul pe hartă. Un prieten simulat urmează un traseu scriptat.
  - [ ] Programul e relativ: următorul set începe la +3 min de la activare, ca să se vadă countdown-ul în timpul pitch-ului.
  - [ ] Transportul rămâne **real** (BLE) când e disponibil: în modul demo sunt fictive doar coordonatele. Dacă BLE pică, `SimulatedTransport` le injectează local.

---

## 6. Arhitectura tehnică

### 6.1 Deciziile de transport și de ce
| Tehnologie | Decizie | Motiv |
|---|---|---|
| **CoreBluetooth (BLE), rol dual central + peripheral, schimb prin GATT** | **Transportul unic** pentru poziții, mesaje, pin, token-uri NI | Singurul transport cu background modes și singurul interoperabil cu Android **[V]**[^cb-bg] |
| **Core Location** (`CLLocationUpdate.liveUpdates`, `CLBackgroundActivitySession`) | Poziția proprie | GPS-ul merge fără date mobile **[V]**[^gps-offline]. Sesiunea de background permite update-uri cu autorizare when-in-use **[V]**[^cl-bas] |
| **Nearby Interaction** (UWB) | Doar pe ecranul F4, în foreground | Funcționează cel mai bine sub ~9 m, în linie de vedere. Sesiunea e suspendată în background **[V]**[^ni-init][^ni] |
| **ActivityKit** | Live Activity local, fără push | **[V]**[^la-start] |
| MultipeerConnectivity | **SKIP** | **Deprecated în Xcode 27**. Se oprește în background **[V]**[^tn3213][^forum836124][^mpc] |
| Network framework peer-to-peer (AWDL) | SKIP | Nu merge cât aplicația e suspendată. Apple avertizează că degradează rețeaua **[V]**[^tn3213][^forum836124] |
| Wi-Fi Aware (iOS 26) | **SKIP pentru v1, menționat ca viitor** | Cere pairing cu interacțiune pentru fiecare pereche și entitlement-ul `com.apple.developer.wifi-aware` (dacă e self-serve: **[N]**). Nu face mesh cu străini. Riscant la re-semnare **[V]**[^wifiaware][^wa-sample] |
| Push / APNs, App Groups, iCloud, Associated Domains | **SKIP** | Se strică la re-semnarea pe telefonul 2 (§6.10) |

### 6.2 Module și structura repo-ului
Fiecare folder are un singur owner (un agent). Proiectul Xcode folosește **foldere sincronizate cu sistemul de fișiere** (default în proiectele noi din Xcode 16+), ca agenții să poată adăuga fișiere fără conflicte în `project.pbxproj` **[N: confirmă la crearea proiectului]**.

```
/SPEC.md                      ← acest document
/AGENTS.md, /CLAUDE.md        ← 10 rânduri: „citește SPEC.md, lucrează doar în folderul tău”
/AI_USAGE.md                  ← obligatoriu la predare (Art. 5.2)
/Constellation.xcodeproj      ← owner: lead (singurul care atinge setări, Info.plist, capabilities)
/Constellation/
   App/            lead       — entry point, routing, tab-uri, onboarding shell
   Shared/         lead       — Models (Codable), ActivityAttributes; target membership: app + widget
   DesignSystem/   agent H    — tokens, fonturi, componente (pill, card, glass chips, starfield)
   Mesh/           agent A    — BLE transport, packet codec, crypto, gossip store, SimulatedTransport
   Location/       agent B    — CLLocationUpdate, proiecție, calibrare
   Map/            agent B    — ecran hartă, Canvas constelație, pin
   Finder/         agent C    — RSSI cald/rece, NISession, ecran final approach
   Group/          agent D    — creare/scanare QR, listă membri
   Messages/       agent D    — presets, inbox, notificări locale
   Schedule/       agent E    — schedule.json, „următorul set”
   LiveActivity/   agent E    — pornire/actualizare/încheiere activitate (partea din app)
   Recap/          agent F    — card, ImageRenderer, ShareLink
   Resources/      lead       — nibiru_map.png, map_calibration.json, schedule.json, fonturi
/ConstellationWidget/          agent E — widget extension (doar Live Activity, fără widget-uri Home)
/dashboard/                    agent G — index.html, vendor/maplibre-gl.{js,css}, sim-data, server minimal opțional
```

**Contractul de integrare (scris de lead în prima oră, înainte de orice agent):**
- `Shared/Models`: toate structurile din §6.3 (doar câmpuri și tipuri).
- O interfață `MeshTransport` cu două implementări, `BLETransport` și `SimulatedTransport`. Abstracția e justificată: sunt chiar două implementări, una dintre ele fiind plasa de siguranță pentru demo. Operații: start/stop, trimite pachet, flux de pachete primite, flux de vecini (id, RSSI), canal de token NI.
- Un singur store observabil (`@Observable`, de ex. `ConstellationStore`) din care citesc toate ecranele: membri, poziții, mesaje, pin, vecini, program.
- Persistența e un singur fișier JSON `Codable` în Documents. Fără SwiftData sau Core Data: datele sunt efemere și ținute pe durata unei seri.

### 6.3 Modelul de date (doar câmpuri)
| Tip | Câmpuri |
|---|---|
| `Me` | `memberId` (UUID local, random), `displayName`, `colorIndex` (0–7), `createdAt` |
| `Group` | `groupId` (UUID), `groupKey` (32 B, `SymmetricKey`), `name`, `createdAt`, `members: [Member]`, `meetingPoint: MeetingPoint?` |
| `Member` | `memberId`, `displayName`, `colorIndex`, `lastFix: Fix?`, `fixSource` (`direct` / `relayed` / `none`), `hopCount`, `lastBLESeenAt`, `rssiSmoothed`, `proximity` (`veryClose` / `near` / `far` / `outOfRange`), `peerIdentifier` (CBPeripheral id, doar runtime) |
| `Fix` | `lat`, `lon`, `horizontalAccuracy`, `timestamp`, `battery` (0–1, opțional) |
| `MeetingPoint` | `lat`, `lon`, `label`, `setBy` (memberId), `timestamp` |
| `Packet` (pe fir) | `version` (1 B), `type` (1 B: `loc`, `msg`, `meet`, `ack`, `niTok`, `sos`), `ttl` (1 B), `timestamp` (4 B, secunde), `packetId` (16 B), `groupTag` (8 B, se rotește orar), `senderEphemeralId` (8 B, se rotește orar), `payload` (nonce + ciphertext + tag) |
| `LocationPayload` | `memberId`, `displayName`, `colorIndex`, `fix` (deci membrii se „anunță” prin primul pachet de locație) |
| `MessagePayload` | `messageId`, `fromMemberId`, `toMemberId?` (nil = tot grupul), `presetCode` (1 B), `timestamp` |
| `AckPayload` | `messageId`, `byMemberId` |
| `MeetPayload` | `MeetingPoint` |
| `SOSPayload` (stretch) | `sosId`, `lat`, `lon`, `kind` (`medical` / `lost` / `danger`), `timestamp`. Criptat cu cheia publică a staff-ului, nu cu cheia grupului |
| `ScheduleItem` | `id`, `festival`, `artist` (fictiv), `stage`, `start`, `end`, `tintHex` |
| `HeatSample` (upload) | `cell` (geohash7 sau grilă de 25 m: `i`, `j`), `bucket` (epoch de 5 min), `eid` (random, rotit orar, nelegat de `memberId`) |
| `RecapStats` | `starsCount`, `reunions` (de câte ori s-a ajuns la „Foarte aproape” după „Departe”), `offlineMessages`, `longestLineMeters`, `setsAttended`, `nightDate` |
| `MapCalibration` | `imageWidth`, `imageHeight`, `controlPoints: [{lat, lon, x, y}]` (3–4), `rotationFudgeDeg`, `offsetX`, `offsetY` |

### 6.4 Designul serviciului BLE GATT
| Element | Specificație |
|---|---|
| Service UUID | Un UUID custom de 128 de biți, **generat la eveniment** |
| Advertising | Service UUID-ul în `CBAdvertisementDataServiceUUIDsKey`. Fără date în advertisement: în foreground încap ~28 de octeți utili **[N]**, iar în background UUID-urile ajung în zona „overflow” și local name e ignorat **[V]**[^cb-bg] |
| Scanare | Filtrată pe Service UUID (obligatoriu în background **[V]**[^cb-bg]). În foreground, în modul „Caut pe X”, `AllowDuplicates` pentru RSSI la ~1 Hz |
| Caracteristica `inbox` | Write / write-without-response: centralul scrie pachete către peripheral |
| Caracteristica `outbox` | Notify: peripheral-ul trimite pachete către central |
| Caracteristica `niToken` | Read + write: peripheral-ul își expune `NIDiscoveryToken` arhivat (`NSKeyedArchiver`), centralul îl citește și îl scrie pe al lui. **Mărimea token-ului e neverificată (probabil câteva sute de octeți)** **[N]**. Limita ATT e de 512 B per valoare, iar pentru mai mult e nevoie de fragmentare |
| MTU | Se citește `maximumWriteValueLength(for:)`. Pachetele `loc` / `msg` / `meet` țintesc **≤ 180 B**. Fără fragmentare în v1, cu excepția token-ului NI |
| Unitatea de schimb | **Conexiunea**: descoperi → conectezi (doar dacă RSSI > −90 dBm) → schimbi toate pachetele vii (max. 50, cele mai noi primele) → menții conexiunea cât timp vecinul e în rază, sau deconectezi după schimb dacă ai > 3 conexiuni. Nu te reconectezi la același vecin mai des de o dată la ~15 s |
| State restoration | `CBCentralManagerOptionRestoreIdentifierKey` + `willRestoreState`. La relansare ai ~10 s de lucru **[V]**[^cb-bg] |
| Pentru Android (viitor) | Advertising în foreground citibil de Android, protocol GATT identic. Overflow-ul din background **nu** e citibil de Android **[V]**[^bt-list] |

### 6.5 Parametrii protocolului de gossip (bitchat, tăiat la scara hackathonului)
| Parametru | Valoare la noi | Referință bitchat | Sursă |
|---|---|---|---|
| TTL `loc` | 4 salturi | 7 (5 dacă rețeaua e densă) | **[V]**[^bitchat-wp] |
| TTL `msg`, `meet`, `ack` | 7 (cap 5 dacă vecini ≥ 6) | 7 / 5 | **[V]**[^bitchat-wp] |
| Durata de viață | `loc` 30 min, `msg` 6 h, `meet` 6 h, `sos` 2 h | outbox 24 h, gossip sync 6 h | **[V: referință]** **[N: valorile noastre]** |
| Dedup | Set de `packetId`, max. 2.000 de intrări, evacuare la expirarea pachetului (nu la 5 min, pentru că store-and-forward ține ore întregi) | LRU 1.000 / 5 min | **[V]**[^bitchat-wp] |
| Jitter înainte de relay | Random 10–220 ms. Relay-ul se anulează dacă un vecin l-a trimis deja (cu ≥ 3 vecini) | identic | **[V]**[^bitchat-wp] |
| Fanout | Toți vecinii conectați (sunt puțini). Peste 4 vecini: ⌈log2(grad)⌉ | log2(grad) | **[V]**[^bitchat-wp] |
| Publicarea propriei poziții | La fiecare 30–60 s sau la o deplasare > 15 m. În modul „Caut pe X”: la fiecare 5 s | prezență 4 s → 15–30 s | **[V: referință]** **[N]** |
| Conflicte | `loc`: cel mai nou per `memberId`. `meet`: cel mai nou per grup | — | — |
| Store | Ultimul fix per membru, ultimele 100 de mesaje, pin-ul, pachetele străine (doar pentru relay) până la expirare | outbox 100/peer | **[V]**[^bitchat-wp] |

**Criptografia (CryptoKit, fără bibliotecă externă):**
- Payload-ul e criptat simetric cu `groupKey` (`ChaChaPoly` sau `AES.GCM`).
- `groupTag` = primii 8 B din `HMAC-SHA256(groupKey, oraCurentă)`. Membrii grupului își recunosc pachetele, iar străinii văd un tag care se schimbă la fiecare oră.
- Străinii fac relay **orb** la tot ce nu e expirat (exact ca Find My, unde releul nu află nimic) **[V: modelul]**[^findmy].
- **Limită asumată:** cheia de grup e comună, deci un membru poate impersona alt membru. Semnăturile per membru (`Curve25519.Signing`) sunt stretch. Lecția vine de la bitchat **[V]**[^tc-bitchat].

### 6.6 Stratul de localizare
| Strat | Rază | Precizie | API | Stare |
|---|---|---|---|---|
| 1. Ultima poziție GPS, prin gossip | Tot site-ul (prin salturi și curieri, adică oameni care umblă) | Câțiva metri sub cer liber **[N]** | `CLLocationUpdate.liveUpdates(.otherNavigation)`, `CLBackgroundActivitySession` | GPS-ul merge fără date **[V]**[^gps-offline]. Cold start fără A-GPS: până la ~12,5 min **[V: surse vechi]**[^natgeo] |
| 2. BLE RSSI cald/rece | ~10–30 m **[N]** | Trepte, nu metri | `CBCentralManager` scan RSSI / `readRSSI()` | Variază mult cu corpul și orientarea telefonului **[N]** |
| 3. UWB | Cel mai bine ≤ 9 m, în linie de vedere | Eroare de distanță sub 20 cm în studii, dar nu în toate scenariile **[V]**[^uwb-eval] | `NISession`, `NINearbyPeerConfiguration` | Doar în foreground. Corpurile blochează **[V]**[^ni-init] |

**Proiecția hartă ↔ GPS:**
- Transformare afină din 3–4 puncte de control (lat/lon ↔ pixel), plus knob-uri de calibrare (rotație, offset) în `map_calibration.json`.
- La scara unui site de ~1 km², eroarea unei proiecții liniare e neglijabilă **[N]**. Dacă imaginea oficială e distorsionată, se trece la omografie din 4 puncte.
- Validare pe teren: un punct cunoscut (ponytail: suficient pentru hackathon).

**Tierele de baterie (duty-cycling):**
- **Idle / background:** advertise + scan filtrat (throttled de OS), GPS la 1–2 min sau la schimbare semnificativă.
- **„Caut pe X”:** foreground, scan cu duplicate, RSSI la 1 Hz, GPS live.
- **Sub ~10 m:** `NISession` (opțional Camera Assistance), oprită la ieșirea de pe ecran.

Apple confirmă că radiourile consumă baterie și că throttling-ul din background există din acest motiv **[V]**[^cb-bg]. Nu există cifre mAh publicate **[V: absența]**. Se măsoară cu Xcode Energy Organizer.

**Indoor la hackathon:** în sala HALO, GPS-ul e slab sau lipsește, iar coordonatele reale din București n-ar cădea oricum pe harta din Costinești. **De aceea, în demo, poziția proprie e setată în modul demo pe harta NIBIRU.** Gossip-ul BLE care o transportă rămâne real. Spunem asta deschis juriului.

### 6.7 Fluxul UWB (pași)
1. Prietenul are treapta BLE „Aproape” sau „Foarte aproape”. Butonul „Găsește-l” devine proeminent.
2. Verifici `NISession.deviceCapabilities.supportsDirectionMeasurement`. Dacă lipsește, rămâi pe modul distanță + cald/rece **[V]**[^ni-init].
3. Creezi `NISession` și citești `discoveryToken`-ul propriu.
4. Schimbi token-urile prin caracteristica `niToken` pe conexiunea GATT existentă, sau ca pachet `niTok` adresat prietenului, dacă nu există conexiune directă.
5. Pe telefonul prietenului: notificare locală „Ana te caută → Deschide”. La deschidere, aplicația lui pornește sesiunea cu token-ul tău și ți-l trimite pe al lui.
6. Rulezi `NINearbyPeerConfiguration(peerToken:)`. Opțional: `isExtendedDistanceMeasurementEnabled`, dacă **ambele** telefoane îl suportă (iOS 17+) **[V]**[^ni-edm], și `isCameraAssistanceEnabled` prin toggle **[V]**[^ni-config].
7. Din `session(_:didUpdate:)` iei `distance` și `direction`, apoi convertești direcția în unghi pentru săgeată. Haptic la fiecare metru câștigat, haptic puternic sub 1 m.
8. `didRemove` sau timeout: textul „L-ai pierdut din rază — revino la cald/rece”. `sessionWasSuspended`: textul „Revino în aplicație”. O sesiune suspendată nu se reia singură **[V]**[^ni-susp].
9. Ieșire: `invalidate()`. Stretch: background ranging, care merge pe iOS 18.4+ dacă aplicația pornește un Live Activity când trece în background și are bifat background mode-ul „Uses Nearby Interaction” **[V]**[^ni].

### 6.8 Live Activity
| Element | Specificație |
|---|---|
| `ActivityAttributes` (static) | `groupName`, `festivalName`, `festivalTintHex` |
| `ContentState` (dinamic) | `nextSetArtist`, `nextSetStage`, `nextSetStart`, `nextSetEnd`, `nearestFriendName`, `nearestFriendColorIndex`, `nearestFriendDistanceMeters?`, `nearestFriendProximity`, `nearestFriendFixAge`, `meetingPointLabel?`, `meetingPointDistanceMeters?` |
| Pornire | Din foreground: `Activity.request(attributes:content:pushType: nil)` **[V]**[^la-start] |
| Update | `activity.update(_:)` din foreground. În background doar din callback-urile BLE / locație, **best-effort**: forumurile raportează că update-urile fără push ajung doar când aplicația revine în foreground **[V]**[^forum717544][^forum776031] |
| Countdown | `Text(timerInterval: nextSetStart...nextSetEnd)` sau countdown până la start. **Nu consumă update-uri** **[V]**[^timer] |
| Stale | `staleDate` = ultimul fix + 10 min, apoi `context.isStale` → UI „Semnal pierdut” **[V]**[^la] |
| Limite | 8 h activ + max. 4 h pe Lock Screen (12 h total), 4 KB, fără rețea sau locație în extensie, UI doar în widget extension **[V]**[^la] |
| Stretch | Scheduled Live Activity (iOS 26, `request(...start:)`) pentru „headliner-ul începe la 23:00”. În doc, eticheta parametrului diferă: `start:` vs `startDate:`, de verificat în Xcode **[V: inconsistența]**[^la-start] |
| Nu folosim | `NSSupportsLiveActivitiesFrequentUpdates` (e doar pentru push) **[V]**[^freq] |

### 6.9 Dashboard și formatul de upload
- **Frontend:** un singur `index.html` + MapLibre GL JS (versiune fixată și inclusă în `vendor/`), cu:
  - `image` source pentru harta NIBIRU (aceleași 4 colțuri georeferențiate ca în aplicație). Funcționează fără tile-uri de internet **[N: de testat la eveniment]**.
  - `heatmap` layer pe un GeoJSON de centroizi de celule, cu proprietatea `count` **[V]**[^maplibre-heat].
  - Poll la 5 s.
  - Rampa de culoare: transparent → #F8A7D3 → #F872B7 → #ED4B9B → #DB2475 → #BD145C (paleta de chart a NIBIRU) **[V]**[^nibiru-css].
- **Generator simulat:** inclus în pagină. Centre de densitate la scene, baruri, toalete și intrări, cu o „curbă de seară” (crește spre headliner, apoi exod). Fără backend pentru heatmap.
- **Backend minimal (opțional, pentru gateway și SOS real):** un server mic pe laptop, cu în-memory store:
  - `POST /v1/samples`, body `{schema, samples:[{cell, bucket, eid}]}`. Serverul păstrează doar numărători per (`cell`, `bucket`).
  - `GET /v1/heat`: GeoJSON doar cu celulele cu `count ≥ k`.
  - `POST /v1/sos`, body `{sosId, lat, lon, kind, timestamp, hops}`.
  - `GET /v1/sos`.
- **Gateway mode:** orice telefon din mesh care are conectivitate (`NWPathMonitor` = `.satisfied`) urcă heat samples și SOS-urile primite prin relay. În demo: la final, telefonul 1 iese din mod avion și SOS-ul apare pe dashboard.
  - Conexiunea către IP-ul local al laptopului cere `NSLocalNetworkUsageDescription` și excepția ATS `NSAllowsLocalNetworking` **[N]**.
  - Alternativ: un endpoint HTTPS găzduit. Fără chei de service incluse în `.ipa`.
- **Variantă de pilot cu Raspberry Pi:** un Pi cu BLE + Wi‑Fi/Ethernet poate sta într-un punct cu personal (de ex. punctul medical sau centrul de informare), poate primi/relay-a pachete BLE și le poate preda serverului local al organizatorului. Astfel, nu depindem de un telefon personal lăsat permanent ca gateway, iar mai multe noduri pot extinde acoperirea.
  - Îl tratăm ca opțiune cu cost redus și instalare simplă, dar **prețul, alimentarea, raza BLE și integrarea BlueZ cu serviciul GATT al aplicației trebuie validate pe hardware** înainte de estimarea bugetului sau a acoperirii.
  - Raspberry Pi-ul este pilot ulterior, nu dependență pentru demo-ul hackathonului: demo-ul rămâne telefon gateway → dashboard pe laptop.
  - Relay-ul trebuie să păstreze SOS-ul criptat până la componenta staff autorizată; gateway-ul nu trebuie să expună locația pe o interfață publică.

### 6.10 Confidențialitate (privacy by design)
| Principiu | Implementare |
|---|---|
| Fără cont, fără server pentru funcțiile de bază | Identitate locală, grup prin QR |
| Locația prietenilor e vizibilă doar grupului | Payload criptat cu `groupKey`. Releele străine nu pot citi (modelul Find My) **[V]**[^findmy] |
| ID-uri efemere | `groupTag` și `senderEphemeralId` se rotesc orar. Un pseudonim stabil poate permite linkage, de unde rotația **[V]**[^lnds] |
| Heatmap „anonim prin construcție” | Celule de 20–50 m, bucket-uri de 5 min, `eid` random rotit orar și nelegat de membru. Suprimare sub k = 5. **Fără trasee brute.** Ghidurile EDPB 02/2026 consideră trasele de locație foarte unice: datele de locație agregate insuficient nu sunt anonime **[V: ghidul există]**[^edpb][^hl-edpb] **[N: paragrafele exacte nu au fost citite]** |
| Opt-in separat | Toggle-uri distincte: „Contribui anonim la harta de aglomerație” și „SOS către staff” |
| SOS | Prin natura lui e identificabil (locație exactă). Consimțământ explicit, se șterge după rezolvare. Ca temei: interes vital, art. 6(1)(d) **[N: raționament juridic propriu]** |
| Retenție | Totul local, șters automat după 24 h. Pe server: numărători, șterse la finalul festivalului |
| Date de test | Doar fictive (regula HACKSTAGE) **[V]**[^rules] |

### 6.11 Info.plist, background modes, capabilities și siguranța la re-semnare
| Cheie / capability | Valoare / motiv | Sigur la re-semnare? |
|---|---|---|
| `NSBluetoothAlwaysUsageDescription` | „Constellation folosește Bluetooth ca să-ți găsească prietenii fără semnal.” **[N: numele cheii e standard din iOS 13, neverificat în note]** | Da (Info.plist) |
| `NSLocationWhenInUseUsageDescription` | „Ca să le arăți prietenilor unde ești pe harta NIBIRU, chiar și offline.” **[V]**[^cl-bas] | Da |
| `NSNearbyInteractionUsageDescription` | „Ca să-ți arate săgeata spre prietenul aflat la câțiva metri.” **[V]**[^ni-init] | Da |
| `NSCameraUsageDescription` | „Ca să scanezi codul QR al constelației.” **[V]**[^datascanner] | Da |
| `NSPhotoLibraryAddUsageDescription` | „Ca să salvezi recap-ul serii în Poze.” | Da |
| `NSSupportsLiveActivities` = YES | Live Activity **[V]**[^la] | Da |
| `UIBackgroundModes` | `bluetooth-central`, `bluetooth-peripheral` **[V]**[^cb-bg], `location` (necesitatea lui alături de `CLBackgroundActivitySession` e **[N]**) și „Uses Nearby Interaction” (bifat din Xcode, doar pentru stretch-ul S4) **[V]**[^ni] | Da (Info.plist, nu entitlement) |
| `UIAppFonts` | `SpaceGrotesk-*.ttf` (OFL) | Da |
| `NSLocalNetworkUsageDescription` + ATS `NSAllowsLocalNetworking` | Doar dacă gateway-ul urcă pe IP-ul local al laptopului **[N]** | Da |
| Widget extension (`ConstellationWidget.appex` în `PlugIns/`) | Obligatorie pentru Live Activity **[V]**[^la] | **Da, dacă NU e eliminată** și e re-semnată cu bundle ID `<nouID>.<sufix>` **[N]**[^altstore][^sideloadly] |
| Entitlements | **Niciunul special.** Fără `aps-environment`, App Groups, iCloud, Associated Domains, `com.apple.developer.wifi-aware` | — |
| Notificări locale | `UNUserNotificationCenter`, fără entitlement de push | Da **[N]** |

---

## 7. Limbajul de design

### 7.1 Realitatea brandului NIBIRU (important)
Brandul live NIBIRU **nu e neon-dark-space**. E **pink pastel (#FFA0D1 / #FF93D9) pe negru sau alb**, cu titluri grotesk bold, UPPERCASE, cu tracking strâns **[V]**[^nibiru-css][^nibiru-html]. Tema spațială stă în nume („universul NIBIRU”, Galaxia, Nebula X, Stardust, Astral Night, Retrograde, „Muzeul Planetelor”) și în randarea 3D a unei planete roz marmorate **[V]**[^nibiru-html].

**Constellation combină cele două:** bază dark-first (noaptea la festival, economie pe OLED), cer înstelat ca fundal, **pink NIBIRU ca singur accent**, iar culorile secundare ale brandului sunt folosite pentru stelele prietenilor. Aplicația are nevoie să arate ca o parte firească din aplicația oficială, care e dark-first cu accente pink **[V]**[^nibiru-appstore].

### 7.2 Tokens
| Token | Valoare | Sursă |
|---|---|---|
| `pink` (accent, fill, selecție) | **#FFA0D1** (`--primary`) | **[V]**[^nibiru-css] |
| `pinkBorder` (contururi, inele) | #FF93D9 | **[V]** |
| `pinkText` (text pink pe negru) | #FFA4D7 | **[V]** |
| `pinkPressed` | #E06AB8 | **[V]** |
| `hotPink` (pink pe alb, accent puternic) | #DB2475 | **[V]** |
| `onPink` | #000000 | **[V]** |
| `bg` / `surface` / `card` / `separator` | #000000 / #0A0A0A / #111111 / #242424 | **[V]** |
| `text` / `textMuted` | #FFFFFF / #FFFFFF la 60% | **[V]** |
| Culorile stelelor (în ordinea membrilor) | pink #FFA0D1, blue #BCE7FF, purple #C1A5FC, gold #DDBB63, yellow #FFD268, success #74CA3B, #6CCAFF, #F472B6 | **[V]**[^nibiru-css] |
| `danger` / `destructive` (SOS) | #FF6A6A / #E40014 | **[V]** |
| Tint-uri pe festival (aproximative, eșantionate din postere) | Galaxia #21D7F9, Nebula X #2268A1, Stardust #ED7F0F, Retrograde #630F90 | **[V: eșantionare aproximativă]**[^galaxia][^nebula][^stardust][^retrograde] |
| Glow de fundal | Gradient radial: sus purple #C1A5FC la 42%, jos pink #FFA0D1 la 46%, estompare la 55–60% (ca `color-mix` de pe site) | **[V]**[^nibiru-css] |
| Radius | bază **24 pt**, sm 20, lg 32, xl 36. Butoane și chips: `Capsule` | **[V]**[^nibiru-css] |
| Spacing | Scară de 4 pt: 4, 8, 12, 16, 24, 32, 48. Padding de ecran 16–24, gap între carduri 12–16 | **[N: din default-urile Tailwind]** |

**Tipografie:**
| Rol | Font | Stil |
|---|---|---|
| Display / titluri | **SF Pro** (sistem). Brandul folosește Helvetica Now Display, care e comercial (Monotype), deci **nu-l includem** **[V]**[^nibiru-css] | Bold, UPPERCASE, tracking −2%, line height 1,05–1,1, 34 pt (hero) / 28–30 pt (secțiune) |
| Body | SF Pro Text | 15–17 pt, sentence case |
| Butoane | SF Pro | 14–16 pt bold, sentence case („Găsește-l”, nu „GĂSEȘTE-L”) **[V: sentence case pe CTA]**[^nibiru-html] |
| Numere (countdown, metri, ore) | **Space Grotesk** 500–700 (OFL, Google Fonts, folosit și de nibiru.net) **[V]**[^nibiru-css], cu `monospacedDigit` | — |
| Nu se folosesc | Lobster, Comic Relief (accente decorative de nișă pe site) | — |

**Mișcare** (din keyframes nibiru.net **[V]**[^nibiru-css]):
- `twinkle`: opacitate 0,15 ↔ 1, scale 0,7 ↔ 1, folosit pentru stelele din fundal.
- `glow-breathe`: opacitate 0,35 ↔ 0,7, buclă lentă, folosit pentru haloul propriu.
- `foil-sweep`: o strălucire pe recap card.
- Linia care se întinde: `dashPhase` animat.
- **Respectăm Reduce Motion:** fără twinkle, glow static.

### 7.3 Cum aplicăm Liquid Glass
**[V: API-uri]**[^glass]. Variantele `.glassProminent` și `Glass.clear` sunt **[N]**, de verificat în Xcode 27.
1. **Glass doar pe stratul de control**, nu pe conținut:
   - Pe glass: tab bar-ul flotant, toolbar-ul hărții (recentrare, pin, filtre), chips-urile de presets, mini-player-ul „Următorul set”, butonul „Găsește-l”.
   - Opace: cardurile, harta, recap-ul (ca în aplicația oficială, unde posterele rămân opace **[V]**[^nibiru-design-notes]).
2. `glassEffect(.regular.tint(pink.opacity(0.35)).interactive(), in: .capsule)` doar pentru elementul selectat sau CTA-ul principal. În rest, `.regular` netintat. Un tint neon puternic transformă sticla în pete opace.
3. Controalele adiacente stau grupate în `GlassEffectContainer(spacing:)`, ca să se contopească și să facă morph (chips-urile de presets, butoanele hărții) **[V]**[^glass].
4. **Nu pune glass pe fiecare stea.** Apple: „Limit the use of Liquid Glass effects onscreen at the same time” **[V]**[^glass].
5. Sticla are nevoie de ceva în spate: starfield-ul în `Canvas` și glow-ul radial purple/pink. Panoul de dată „frosted” din posterul NEBULA X e precedentul on-brand **[V]**[^nebula].
6. SOS (stretch): un glass separat, cu tint roșu, în afara containerului, ca să nu facă morph cu altceva.
7. Text pe glass: alb sau negru, nu pink. Testează cu Reduce Transparency activ.
8. Live Activity: `.activityBackgroundTint(.black.opacity(0.8))` cu accente pink **[V]**[^glass-la].

### 7.4 Ecran cu ecran
**Onboarding / intrare în grup**
- Fundalul: cer înstelat animat plus o „planetă” pink din gradient. Nu copiem asset-ul NIBIRU.
- Titlu: „ADUNĂ-ȚI **CONSTELAȚIA**”, cu „CONSTELAȚIA” pe bloc highlighter pink (ca pe site: fundal `--primary`, radius 0,16 em) **[V]**[^nibiru-css].
- Pas 1: „Cum te strigă prietenii?” (câmp de nume). Pas 2: două pill-uri mari, „Creează constelația” (pink, plin) și „Intră cu QR” (glass).
- Permisiunile se cer **în context**, nu toate la început: Bluetooth la primul ecran de grup, locația la prima hartă, camera la scanare, NI la primul „Găsește-l”.
- Ecranul QR: un QR mare pe card alb cu radius 24, numele grupului deasupra, „Arată-le prietenilor codul ăsta. Merge și fără semnal.” dedesubt.

**Harta constelației (ecranul principal)**
- Full-bleed: harta NIBIRU estompată (opacitate ~0,55) pe negru, cu stelele și liniile în `Canvas` deasupra.
- Sus: pill glass cu numele grupului și indicatorul de rețea „Offline • 3 stele în rază”.
- Jos: mini-player glass „URMĂTORUL SET • ARTIST FICTIV • Arena • 00:12:34”, cu tap spre program.
- Toolbar flotant în dreapta: recentrare, pin de întâlnire, mesaje.
- Steaua proprie are halou cu `glow-breathe`. Prietenii au inițiala în stea și eticheta „Ana • 120 m • acum 2 min”.
- Punctul de întâlnire: un pin ca o mică planetă pink, cu eticheta lui.

**Final approach (săgeata)**
- Fundal negru, cu glow-ul în culoarea prietenului care pulsează pe măsură ce te apropii.
- Centru: săgeata mare (SF Symbol `location.north.fill` rotit, sau o formă custom), iar dedesubt distanța în Space Grotesk 72 pt: „4,2 m”.
- Sub ea: treapta cald/rece ca text („Foarte aproape”) și o bară de 4 segmente.
- Fără direcție: săgeata dispare și apar inele concentrice care se strâng, cu textul „Ține telefonul vertical și rotește-te încet”.
- Jos: pill glass „Asistență cameră” (toggle) și „Gata, l-am găsit” (pink).
- Sub 1 m: un burst de stele, haptic puternic și „V-ați regăsit!”.

**Mesaje**
- Listă tip chat, cu bule mici. Mesajele primite poartă culoarea stelei expeditorului.
- Meta-linie: „acum 3 min • prin 2 telefoane”.
- Jos: rând orizontal de chips glass cu presets, grupate în `GlassEffectContainer`. Tap trimite, long-press alege destinatarul.
- Status: „În rețea”, apoi „Livrat ✓” (dacă vine ack).

**Live Activity / Dynamic Island**
| Prezentare | Conținut |
|---|---|
| Lock Screen | Stânga: „URMĂTORUL SET” (caption, pink), artistul (bold), scena • festivalul. Dreapta: countdown în Space Grotesk mare. Rândul de jos: steaua colorată + „Ana • ~40 m • acum 1 min” și pin-ul „Întâlnire: La roata mare • 210 m”. Stale: „Semnal pierdut • ultima poziție acum 12 min” |
| Compact leading | Steaua în culoarea prietenului celui mai apropiat + treapta („40 m” / „aproape”) |
| Compact trailing | Countdown cu lățime fixată |
| Minimal | Steaua pink (sau countdown-ul, dacă setul începe în < 5 min) |
| Expanded | Leading: artist + scenă. Trailing: countdown. Bottom: rândul cu prietenul cel mai apropiat + punctul de întâlnire. Fără butoane în v1 |

**Recap card (1080×1920)**
- Fundalul: gradientul nopții în tint-ul festivalului, peste negru.
- Sus: „CONSTELAȚIA TA • NIBIRU” și data.
- Centru: constelația serii desenată în `Canvas`, cu toate stelele și traseele estompate.
- Grilă de statistici în Space Grotesk: „5 stele”, „3 regăsiri”, „12 mesaje offline”, „Cea mai lungă linie: 420 m”.
- Jos: „la NIBIRU nu-ți pierzi niciodată constelația”, plus un watermark discret „Constellation”.
- **Fără logo NIBIRU** fără permisiune (marcă înregistrată) **[V: regula]**[^rules].

**Dashboard organizator (web)**
- Dark (#000), header „NIBIRU • DISPECERAT” cu badge pink „DATE SIMULATE”.
- Stânga, 70% din lățime: harta site-ului cu heatmap-ul pe rampa pink, plus controale pentru ora (slider) și k.
- Dreapta: „SOS” ca listă de carduri #111 cu radius 24, ora, zona și o pastilă de tip (medical / pierdut / pericol), plus „Top 3 zone aglomerate” cu numărători relative.
- Font: SF / system-ui. Pentru numere, Space Grotesk (inclus local).

### 7.5 Ton și copy
- Româna e limba principală. Ne adresăm cu **„tu”**. **NIBIRU e scris mereu cu majuscule.** Titlurile de secțiune sunt UPPERCASE, restul sentence case. Linkurile au „→”, iar meta-liniile folosesc separatorul „•” **[V]**[^nibiru-html].
- Tonul e cald și jucăuș, cu vocabular cosmic, dar instrucțiunile rămân clare. Fără superlative despre noi.

| Context | Text |
|---|---|
| Tagline | la NIBIRU nu-ți pierzi niciodată constelația |
| Onboarding | ADUNĂ-ȚI CONSTELAȚIA · Cum te strigă prietenii? |
| CTA | Creează constelația · Intră cu QR · Găsește-l · Trimite · Pune punct de întâlnire · Distribuie recap-ul → |
| Stare rețea | Offline • 3 stele în rază · Nicio stea în rază — poziția lor e de acum 8 min |
| Cald/rece | Foarte aproape · Aproape · Departe · În afara razei |
| Final approach | Ține telefonul vertical și rotește-te încet · V-ați regăsit! |
| Notificări locale | Ana te caută — deschide ca să vă găsiți · Mihai: „Sunt la scenă” |
| Live Activity | URMĂTORUL SET · Semnal pierdut • ultima poziție acum 12 min |
| Permisiuni | vezi §6.11 |
| Confidențialitate | Locația ta o văd doar stelele tale. Telefoanele străine o duc mai departe, dar n-o pot citi. |

---

## 8. Planul de build la hackathon

### 8.1 Ore de lucru
Ora de start din 12 dec **nu e publicată**. Planul presupune **T0 = 12 dec, 10:00**, deci ajustează după agendă **[N]**. Ce e sigur: locația se închide la **22:00**, se redeschide pe **13 dec la 09:00**, predarea e între **10:00 și 11:00**, iar demo-urile între **11:00 și 13:00** **[V]**[^rules]. Dacă e voie să lucrați offsite peste noapte nu e specificat. Întrebați organizatorii la start **[N]**.

| Interval | Lead (dev iOS) | Agenți paraleli | Coechipier |
|---|---|---|---|
| **T0–T0+1h** (10–11) | Creează proiectul (iOS 26, SwiftUI), target-ul widget extension, Info.plist, background modes, signing. Scrie `Shared/Models`, `MeshTransport`, store-ul și stub-urile de ecrane. Git init + push | Agentul H: DesignSystem (tokens, fonturi, starfield) | Fișierul de calibrare a hărții, `schedule.json` (fictiv), dashboard-ul împreună cu agentul G |
| **T+1–T+4** (11–14) | Review și merge continuu, rulează pe device | **A:** BLE transport + codec + crypto + gossip. **B:** locație + proiecție + Canvas. **D:** QR + presets. **E:** schedule + Live Activity. **G:** dashboard | Testează pe telefoane, scrie `AI_USAGE.md` |
| **Checkpoint 1** (~14:00) | **Două telefoane, în mod avion, își văd poziția pe hartă prin BLE** | — | — |
| **T+4–T+7** (14–17) | Integrarea Finder (NI) cu A | **C:** RSSI + NI + ecranul de approach. **D:** mesaje + pin. **E:** update nearest friend. **F:** recap card | Primul draft de slide-uri |
| **Checkpoint 2** (~17:00–18:00) | **Demo walkthrough-ready:** hartă + cald/rece + săgeată UWB + Live Activity + mod demo | — | Pitch scurt de 60 s pentru juriul care trece pe la echipe |
| **T+8–T+11** (18–21) | Polish, bug-uri, testare cu aplicațiile în background | **F:** share și salvare. **G:** SOS feed. Stretch: S1 / S2 | Repetiție de pitch |
| **21:00–21:45** | **Primul `.ipa`, instalat pe telefonul 2 ÎNAINTE de 22:00** (§8.6). Snapshot `git tag v0-night` | — | Video de backup (doar cu echipa) |
| **Noaptea** (dacă e voie offsite) | Fix-uri, stretch-uri mici, **somn ≥ 4 h** | Agenți pe sarcini izolate | Slide-uri finale |
| **13 dec 07:00–08:30** | **Feature freeze la 08:00.** Build final, `.ipa` final | — | — |
| **09:00–10:00** | Reinstalare pe telefonul 2, 2 repetiții complete, telefoane la 100% | — | Verifică linkurile de predare |
| **10:00–10:15** | **PREDARE**: link repo (cu acces de citire pentru juriu), slide-uri, video | — | — |
| **11:00–13:00** | Demo (4 + 3 min) | — | — |

### 8.2 Workstream-uri (fără fișiere suprapuse)
| Agent | Folder(e) | Livrabil | Depinde de |
|---|---|---|---|
| Lead | `App/`, `Shared/`, `Resources/`, proiectul | Contractele, routing-ul, integrarea | — |
| A | `Mesh/` | `BLETransport`, `SimulatedTransport`, codec, crypto, gossip store, caracteristica `niToken` | `Shared/Models` |
| B | `Location/`, `Map/` | Proiecție + calibrare, ecranul hartă, Canvas-ul constelației, pin | Store, DesignSystem |
| C | `Finder/` | Cald/rece, `NISession`, ecranul final approach | API-ul A pentru token |
| D | `Group/`, `Messages/` | QR, scanner, presets, inbox, notificări locale | A, Store |
| E | `Schedule/`, `LiveActivity/`, `ConstellationWidget/` | Program, `ActivityAttributes` (în `Shared/`, cerut lead-ului), UI pentru Lock Screen / Dynamic Island | Shared |
| F | `Recap/` | Card + `ImageRenderer` + `ShareLink` | Canvas-ul de la B (reutilizat, nu duplicat) |
| G | `dashboard/` | HTML + generator simulat + server opțional | Calibrarea hărții |
| H | `DesignSystem/` | Tokens, componente, fonturi | — |

**Reguli pentru agenți** (de pus în `AGENTS.md` / `CLAUDE.md`, scrise la eveniment):
- Lucrezi doar în folderul tău. Ai nevoie de un model nou? Ceri lead-ului să-l pună în `Shared/`.
- Nu modifici `project.pbxproj`, Info.plist sau entitlements.
- Fără dependențe externe în iOS. Ai CoreBluetooth, NearbyInteraction, CoreLocation, ActivityKit, CryptoKit, VisionKit, CoreImage și SwiftUI.
- Fiecare logică netrivială (codec, dedup, proiecție) are un singur test rulabil (Swift Testing).
- Commit-uri mici, pe branch-ul agentului. Integrează lead-ul.

### 8.3 Puncte de integrare
1. `MeshTransport` → store-ul: pachetele decodate actualizează `Member.lastFix`, mesajele și pin-ul.
2. Store-ul → harta, mesajele, Live Activity și recap-ul. Toate citesc, niciunul nu scrie direct în transport. Scrierile trec prin store.
3. Finder ↔ Mesh: un canal dedicat de schimb de token-uri.
4. `ActivityAttributes` în `Shared/`, cu target membership în ambele target-uri.
5. Același `map_calibration.json` + aceeași imagine pentru aplicație și dashboard.

### 8.4 Testare pe două device-uri
- [ ] Ambele în mod avion, cu Bluetooth pornit (în mod avion, Bluetooth-ul poate fi repornit manual) **[N: comportament iOS cunoscut]**.
- [ ] Foreground ↔ foreground: poziția în ≤ 10 s, mesajul în ≤ 5 s.
- [ ] Foreground ↔ background (B are ecranul blocat): se notează timpii reali. **Nu se promite nimic pe scenă**, background-ul e best-effort **[V]**[^cb-bg][^berkanan].
- [ ] UWB la 1, 3, 6 și 9 m, cu un om între telefoane și fără. Se notează când `direction` devine nil.
- [ ] Live Activity pe telefonul 2 după re-semnare.
- [ ] Recap-ul salvat în Poze și share în Mesaje.
- [ ] Mod demo complet, cu Bluetooth oprit.
- [ ] Dashboard-ul pe laptop fără internet (MapLibre inclus local).

### 8.5 Fallback „mod demo”
- **Nivelul 1:** BLE real + coordonate fictive (modul standard de demo).
- **Nivelul 2:** BLE pică pe scenă → triple-tap → `SimulatedTransport`. Prietenul simulat se mișcă pe traseu, iar săgeata e simulată din busolă + bearing-ul scriptat.
- **Nivelul 3:** video de backup de 60–90 s, înregistrat în seara de 12 dec (doar membrii echipei, cu acord).
- Spunem onest dacă trecem pe nivelul 2: „aici rulează simularea; ce ați văzut acum un minut era radio real”.

### 8.6 Export `.ipa` și re-semnare
1. Telefonul 1: Run din Xcode, cu contul plătit al dev-ului.
2. **Alternativa cea mai simplă:** dacă prietenul acceptă, înregistrezi UDID-ul telefonului 2 în contul tău plătit și exporți Development / Ad Hoc. **Nu mai e nevoie de re-semnare** **[N]**.
3. Altfel: build Release pentru device → iei `Constellation.app` → creezi `Payload/Constellation.app` → zip → redenumești în `Constellation.ipa`.
4. **Verifici că există `Payload/Constellation.app/PlugIns/ConstellationWidget.appex`.**
5. Prietenul re-semnează cu certificatul lui:
   - **NU bifează „remove app extensions”** **[V: opțiunea există]**[^sideloadly].
   - Bundle ID-ul extensiei trebuie să rămână prefixat de cel al aplicației (`<nouID>.ConstellationWidget`) **[N]**.
   - Cu cont Apple gratuit: aplicația + extensia consumă **2 App ID-uri** din ~10 pe săptămână, max. ~3 aplicații sideload active, expirare la 7 zile **[V: surse comunitare]**[^altstore][^sideloadly].
6. Pe telefonul 2:
   - Activezi Developer Mode dacă se cere **[N]**.
   - Deschizi aplicația și accepți permisiunile.
   - **Testezi imediat că Live Activity apare pe Lock Screen.**
7. Cerințe: ambele telefoane cu **iOS 26+**, **iPhone 11 sau mai nou, non-SE** (UWB). iPhone 16e probabil nu are UWB **[N]**. Verificarea se face la runtime cu `deviceCapabilities`.

### 8.7 `AI_USAGE.md` (obligatoriu la predare)
- **Instrumente AI:** Claude Code, Codex (modele și versiuni), plus ce module au fost generate sau asistate.
- **Biblioteci:** MapLibre GL JS (licență BSD), Space Grotesk (OFL).
- **Date:** fictive (program, artiști, poziții, heatmap). Imaginea hărții are sursă și permisiune notate.
- **Conținut generat de AI:** etichetat, inclusiv eventualele imagini.

---

## 9. Pregătire permisă ÎNAINTE de eveniment (fără cod)
- [ ] **Înscrierea până pe 7 dec, 23:59.** Team name Constellation, provocarea Live & Festivals, textul din §1. Portofoliul e aplicația din App Store **[V]**[^rules]
- [ ] Echipa: minim 2 persoane, toate prezente la București în ambele zile. Dacă e nevoie, căutați un coechipier pe Discord-ul hackathonului (un designer sau un web dev pentru dashboard și pitch). Roluri: **lead iOS / orchestrator agenți**, **pitch + dashboard + design**, ideal și **QA pe device + video**
- [ ] Declarați hardware-ul la confirmare: 2 iPhone-uri + laptop **[V]**[^rules]
- [ ] **Rulați sample-ul Apple de Nearby Interaction** (NIPeekaboo, „Implementing interactions between users in close proximity”) pe **ambele** telefoane **[V]**[^ni-mpc]. Notați dacă `direction` vine fără Camera Assistance (pe iPhone 14 se raportează că ar fi necesară **[N]**). E cod Apple, nu al vostru, și nu se refolosește
- [ ] **Testați pipeline-ul de re-semnare** cu un sample Apple care are widget extension și Live Activity: Xcode → `.ipa` → re-semnat de prieten → Live Activity apare pe telefonul 2. Notați tool-ul și pașii
- [ ] Ambele telefoane pe iOS 26+. Xcode 27 instalat. Contul plătit valid. Cablu pentru telefonul 2
- [ ] Instalați **aplicația oficială NIBIRU** și notați ce face: hartă, notificări, ce stack pare să fie (§12)
- [ ] **Harta site-ului NIBIRU:** descărcați imaginea de la `/harta` ca material de cercetare și **cereți permisiunea** (de ex. lui Mihai Ionică la eveniment) sau desenați o schemă proprie simplificată. Alegeți 3–4 puncte de control (colțuri de clădiri sau scene) cu lat/lon din imaginea satelit și notați pixelii
- [ ] **Planul de conținut pentru `schedule.json`:** 3 festivaluri (tint-urile din §7.2), 4 scene cu denumiri generice („Arena”, „Promenada”, „Berăria”, „Scena Plajă”), 12–15 seturi cu **artiști fictivi** (ex. „NOVA RIVA”, „ORBITAL 7”, „LUNA SUD”), orele seara–noaptea, plus varianta relativă pentru demo (+3 min). Doar planul, nu fișierul în formă de cod
- [ ] Locațiile pentru simularea heatmap-ului (centre de densitate): intrări, scene, baruri, toalete, roata mare
- [ ] Asset-uri: fișierele Space Grotesk (OFL) descărcate de pe Google Fonts. Lista de SF Symbols (`sparkles`, `star.fill`, `location.north.fill`, `mappin.and.ellipse`, `message`, `person.2`). MapLibre GL JS (versiune fixată) descărcat local
- [ ] Wireframe-uri pe hârtie sau în Figma pentru cele 6 ecrane + Live Activity (permis: schițe)
- [ ] Schița slide-urilor (§10) și 3 fraze de deschidere repetate cu voce tare
- [ ] Hotărâți poziția față de **opțiunea IP de €1.000** **[V]**[^rules]
- [ ] Abonamente Claude Code / Codex verificate. `AGENTS.md` scris ca document (instrucțiuni, nu cod)

---

## 10. Scriptul de demo și pitch (4 min) + Q&A

### 10.1 Setup înainte de a urca
- Telefonul 1 pe Mirroring sau cameră de documente spre proiector **[N: depinde de setup-ul sălii]**. Telefonul 2 la prieten. Laptopul cu dashboard-ul deschis.
- Ambele aplicații în modul demo (coordonate fictive), Live Activity pornit, setul fictiv începe în +3 min.

### 10.2 Script
| Timp | Ce se întâmplă | Ce se spune |
|---|---|---|
| 0:00–0:25 | Slide: o fotografie cu mulțimea (fără persoane identificabile) + „2,6M vizite • ~42.000/zi” | „Primul sezon NIBIRU: 2,6 milioane de vizite, aproape 42.000 de oameni pe zi pe aceeași plajă. Organizatorii au triplat antenele. Și tot îți pierzi prietenii.” |
| 0:25–0:45 | Slide-ul cu logo-ul Constellation | „Constellation e stratul offline care lipsește din aplicația NIBIRU. Prietenii tăi sunt stele, grupul tău e o constelație.” |
| 0:45–1:00 | **Ambele telefoane trec în mod avion**, ostentativ | „Așa arată semnalul când sunt zeci de mii de oameni în jurul tău.” |
| 1:00–1:40 | Harta: steaua prietenului se mută, linia se întinde. Prietenul trimite „Sunt la scenă” și mesajul apare | „Poziția GPS merge fără date. Sare din telefon în telefon prin Bluetooth, criptată, ca Find My.” |
| 1:40–2:30 | Prietenul se plimbă prin sală. Cald/rece → „Găsește-l” → **săgeata UWB** îl urmărește | „Ultimii metri sunt cei mai grei într-o mulțime. Ultra Wideband: săgeată și distanță la centimetru.” |
| 2:30–2:50 | Telefonul blocat: **Live Activity** cu countdown-ul și prietenul cel mai apropiat | „Fără să deschizi aplicația: cât mai e până la set și unde e cea mai apropiată stea.” |
| 2:50–3:25 | Laptopul: **heatmap-ul** + un SOS în feed | „Pentru organizatori, fiecare telefon devine un senzor anonim de densitate. Celule agregate, minim 5 oameni, fără trasee. Plus SOS care ajunge și fără rețea.” |
| 3:25–3:45 | Recap card → share | „Și la final, constelația serii, gata de postat.” |
| 3:45–4:00 | Slide: „Modul în aplicația NIBIRU” | „Fără descărcare în plus, cu zeci de mii de instalări din prima zi. La NIBIRU nu-ți pierzi niciodată constelația.” |

### 10.3 Q&A cheat sheet
| Întrebare | Răspuns scurt |
|---|---|
| **Android?** | BLE merge cross-platform: același protocol GATT, iar Android citește advertising-ul iOS din foreground **[V]**[^bt-list]. UWB e doar iOS (Apple expune UWB non-Apple doar ca accesorii) **[V]**[^uwb-spec]. Pe Android rămân straturile GPS + cald/rece. |
| **GDPR?** | ID-uri efemere rotite orar, locațiile criptate pentru grup (releele nu pot citi), heatmap din celule agregate cu prag minim de 5, opt-in separat, nimic stocat ca traseu. Aliniat cu ghidurile EDPB 02/2026 privind anonimizarea **[V]**[^edpb]. Pentru producție: DPIA. |
| **Baterie?** | Radiouri pe niveluri după proximitate: în idle, BLE throttled de iOS + GPS la 1–2 min. UWB doar pe ecranul de căutare, oprit la ieșire. Duty-cycling după bitchat **[V]**[^bitchat-wp]. Am măsura cu Energy Organizer. |
| **Densitatea mesh-ului?** | De asta e modul în aplicația NIBIRU: ~9.000 de descărcări din prima zi **[V]**[^zsn-app]. Și cine se plimbă duce mesajele mai departe (store-and-forward), nu doar releele fixe. |
| **Securitate? (Bridgefy, bitchat)** | Fără chat public, doar presets și poziții criptate cu cheia grupului. Știm limita: cheia e comună, deci semnăturile per membru sunt următorul pas **[V]**[^usenix][^tc-bitchat]. |
| **De ce n-a mers FireChat?** | Vârfuri de cerere, fără uz zilnic **[V]**[^gv]. Noi suntem legați de un loc și un sezon, în aplicația pe care oamenii o deschid oricum. |
| **Merge în background?** | Parțial. Background-ul BLE pe iOS e best-effort: UUID-urile ajung în overflow, iar descoperirea e lentă **[V]**[^cb-bg]. Ultima poziție cunoscută acoperă golurile. UWB e foreground, cu excepția Live Activity pe iOS 18.4+ **[V]**[^ni]. |
| **Precizia heatmap-ului?** | E un eșantion (doar utilizatorii aplicației), deci densitate relativă. Pentru precizie reală: senzori ficși la toalete și baruri, calibrați cu scanările de bilete sau cu CCTV. |
| **Model de business?** | Licență de modul pentru NIBIRU și alte festivaluri. Puncte de întâlnire sponsorizate („ne vedem la standul X”), footfall agregat la activări (doar opt-in). Rame sponsorizate pe recap. Beacon-urile clasice cereau hardware, noi nu **[V]**[^bonnaroo][^adexchanger]. |
| **Ce e real și ce e simulat în demo?** | BLE, UWB, Live Activity și recap-ul sunt reale. Coordonatele de pe harta din Costinești sunt fictive (suntem în București, indoor), iar heatmap-ul e simulat și etichetat ca atare. |
| **Integrarea cu aplicația lor?** | Modul nativ iOS cu API mic (start, grup, hartă). Aplicația lor cere iOS 15.1+ **[V]**[^itunes], deci funcțiile noi sunt condiționate de versiune (NI de pe iOS 14+, Live Activity de pe 16.1+ **[N]**). Stack-ul lor e necunoscut. |
| **Avem nevoie de backend?** | Nu pentru funcțiile de bază: constelația, pozițiile și mesajele merg offline, telefon-la-telefon. Dashboard-ul de demo poate folosi date simulate; pentru un pilot cu NIBIRU, backend-ul devine stratul de integrare pentru SOS către dispecerat și agregarea datelor, definit împreună cu echipa lor și API-urile existente. |

### 10.4 Limitări pe care le spunem singuri
- Background-ul BLE pe iOS e best-effort **[V]**[^cb-bg].
- Direcția UWB e bună sub ~9 m, în linie de vedere, iar corpurile o blochează **[V]**[^ni-init].
- Update-urile Live Activity din background fără push sunt nesigure. Countdown-ul merge oricum **[V]**[^forum717544][^timer].
- Heatmap-ul numără doar utilizatorii aplicației.
- Nu avem dovezi de căderi de rețea la NIBIRU. Argumentul nostru e scara.

---

## 11. Riscuri și mitigări
| Risc | Probabilitate / impact | Mitigare |
|---|---|---|
| Descoperirea BLE în background e lentă sau nu merge | Mare / mediu | Demo în foreground, conexiunea ca unitate de schimb, ultima poziție + timestamp, onestitate în Q&A |
| `direction` UWB e nil (corpuri, sala, modelul de iPhone) | Mediu / mare | Fallback pe distanță + cald/rece, toggle Camera Assistance, test cu sample-ul Apple înainte, prietenul în linie de vedere la demo |
| GPS-ul indoor e inutilizabil și coordonatele nu sunt în Costinești | Sigur / mare | Mod demo cu coordonate fictive pe harta NIBIRU, cu BLE real |
| Extensia eliminată la re-semnare, deci fără Live Activity pe telefonul 2 | Mediu / mediu | Test de pipeline înainte, checklist §8.6, alternativa Ad Hoc cu UDID |
| Limitele contului gratuit al prietenului (App ID-uri, 3 aplicații) | Mic / mare | Un singur appex. Instalare în 12 dec seara, apoi reinstalare doar la nevoie |
| Telefonul 2 nu are UWB sau iOS 26 | Mic / mare | Verificat în pregătire (§9) |
| Token-ul NI depășește MTU-ul sau 512 B | Mediu / mediu | Măsurat în prima oră. Fragmentare simplă (index/total) sau read long |
| Update-urile Live Activity nu vin în background | Mare / mic | Countdown cu `Text(timerInterval:)`, stare stale, update la foreground |
| Conflicte între agenți (pbxproj, modele) | Mediu / mare | Foldere sincronizate, owner pe folder, `Shared/` doar la lead |
| Locația se închide la 22:00, timp pierdut | Sigur / mediu | `.ipa` instalat înainte de 22:00, freeze la 08:00 |
| Juriul trece pe la noi înainte să avem ceva de arătat și nu suntem selectați | Mediu / foarte mare | Mod demo funcțional din ~T+3h, demo walkthrough-ready la 17–18 |
| Scor < 2,5, deci fără premiu chiar dacă intrăm în finală | Mic / foarte mare | Funcționalitate reală peste spectacol |
| Wi-Fi-ul sălii izolează clienții, deci gateway-ul sau dashboard-ul nu prind telefonul | Mediu / mic | Dashboard simulat local. Gateway-ul e bonus. Hotspot de pe laptop |
| Raspberry Pi-ul pare simplu/ieftin, dar BLE/GATT, alimentarea și montarea pot cere integrare suplimentară | Mediu / mediu | Pilot cu un singur nod la un punct cu personal; măsurăm raza, livrarea SOS și uptime înainte să propunem mai multe noduri |
| Interferențe BLE / 2,4 GHz în sala plină | Mediu / mediu | RSSI netezit, retry, demo la distanță mică, mod demo nivelul 2 |
| Drepturi pe harta NIBIRU sau pe logo | Mediu / mediu | Cere permisiunea. Fallback: schemă proprie. Fără logo |
| Predare întârziată | Mic / fatal | Predare la 10:00–10:15, linkurile pregătite din noapte |

---

## 12. Întrebări deschise / puncte neverificate
| # | Întrebare | Cum se închide |
|---|---|---|
| 1 | Ora de start din 12 dec și dacă se poate lucra offsite peste noapte | Agenda HACKSTAGE / organizatorii |
| 2 | Conflictul de date: homepage-ul spune că locurile se confirmă pe 8 dec, regulamentul spune 9 dec, 12:00 (prevalează regulamentul) **[V: conflictul]**[^hs][^rules] | E-mail de la organizatori |
| 3 | Poate un video să înlocuiască demo-ul live? (Regulamentul sugerează că nu) | Organizatorii |
| 4 | Permisiunea pentru harta site-ului și numele locațiilor NIBIRU | Mihai Ionică / organizatorii |
| 5 | Modelul și versiunea de iOS a telefonului 2. Tipul certificatului prietenului (gratuit sau plătit) | Prietenul |
| 6 | Mărimea `NIDiscoveryToken` arhivat și MTU-ul BLE efectiv | Măsurat în prima oră |
| 7 | Descoperirea BLE background ↔ background pe iOS 26 (docul Apple și practicienii se contrazic) **[V: conflictul]**[^cb-bg][^berkanan] | Test pe device |
| 8 | E nevoie de `UIBackgroundModes` `location` alături de `CLBackgroundActivitySession`? Live Activity + locație în background (rapoarte contradictorii) **[V: conflictul]**[^forum788647][^classmethod] | Test |
| 9 | Eticheta `start:` vs `startDate:` la scheduled Live Activity **[V: conflictul]**[^la-start] | Xcode 27 |
| 10 | Numele `.glassProminent` / `Glass.clear` | Xcode 27 |
| 11 | Direcția pe iPhone 14 cere Camera Assistance? iPhone 16e are UWB? | Sample-ul Apple pe device |
| 12 | Funcțiile reale și stack-ul aplicației oficiale NIBIRU (hartă interactivă? notificări? nativ sau cross-platform?) — sursele se contrazic **[V: conflictul]**[^zsn-app][^nibiru-appstore] | Instalare + întrebare la eveniment |
| 13 | E nevoie de Developer Mode pe telefonul 2? Re-semnarea păstrează automat bundle ID-ul prefixat al extensiei? | Testul de pipeline |
| 14 | Datele Beach, Please! 2026 și „~90k/zi” (2025 implică ~100k/zi) | Neesențial. Folosiți cifrele NIBIRU |
| 15 | Paragrafele exacte din EDPB 02/2026 despre locație și praguri k | Citit din PDF dacă juriul insistă |
| 16 | Dacă `com.apple.developer.wifi-aware` e self-serve (relevant doar pentru „viitor”) | — |
| 17 | Ce model Raspberry Pi și ce adaptor/alimentare oferă cel mai bun cost pentru un gateway BLE permanent; poate implementa stabil serviciul GATT folosit de iOS? | Probe pe un singur Pi la un punct de personal; verificăm acoperirea BLE, relay-ul SOS, trimiterea locală către dashboard și recuperarea după restart |

---

## 13. Surse

**HACKSTAGE**
[^hs]: [hackstage.ai](https://hackstage.ai) — eveniment, provocări, juriu, parteneri
[^rules]: [HACKSTAGE — Regulament](https://hackstage.ai/rules) — art. 2–11

**NIBIRU și piață**
[^zsn-season]: [zilesinopti.ro — primul sezon NIBIRU, 1 sep 2026](https://zilesinopti.ro/2026/09/01/primul-sezon-nibiru-vizitatori/)
[^zsn-282k]: [zilesinopti.ro — 282.000 în primele zile](https://zilesinopti.ro/2026/07/20/nibiru-vizitatori-primele-zile-deschide/)
[^zsn-1m]: [zilesinopti.ro — pragul de 1.000.000](https://zilesinopti.ro/2026/08/10/nibiru-depaseste-pragul-1000000-vizite/)
[^zsn-foreign]: [zilesinopti.ro — turiști străini](https://zilesinopti.ro/2026/06/12/nibiru-costinesti-turisti-straini-2026/)
[^zsn-growth]: [zilesinopti.ro — creșterea turistică din Costinești](https://zilesinopti.ro/2026/11/27/costinesti-crestere-turistica-nibiru/); [revistabiz](https://www.revistabiz.ro/tusimul-din-costinesti-a-crescut-cu-45-in-2026-datorita-nibiru/)
[^zsn-app]: [zilesinopti.ro — aplicația NIBIRU](https://zilesinopti.ro/?p=868563)
[^agerpres]: [Agerpres — comunicat Beach, Please! 2025](https://agerpres.ro/comunicate/2025/06/03/comunicat-de-presa---festivalul-beach-please--1456027)
[^vodafone26]: [Vodafone UK — Group chat goes to the festival, 4 aug 2026](https://www.vodafone.co.uk/newscentre/press-release/group-chat-goes-to-the-festival/) (sondaj comandat de vendor)
[^guardian]: [Guardian via inkl — Lost in a crowd](https://www.inkl.com/news/lost-in-a-crowd-why-phone-signal-is-still-so-scarce-at-uk-music-festivals)
[^itunes]: [iTunes Lookup — Nibiru](https://itunes.apple.com/lookup?id=6787697821&country=ro)
[^nibiru-appstore]: [App Store — Nibiru](https://apps.apple.com/us/app/nibiru/id6787697821)
[^nibiru-design-notes]: Screenshot-urile din App Store, analizate în notele de design — [App Store — Nibiru](https://apps.apple.com/us/app/nibiru/id6787697821)

**Prior art**
[^npr]: [NPR — Hong Kong protesters & FireChat](https://www.npr.org/sections/alltechconsidered/2014/09/29/352476454/how-hong-kong-protesters-are-connecting-without-cell-or-wi-fi-networks)
[^gv]: [Global Voices — fact-check FireChat](https://globalvoices.org/2015/01/13/fact-checking-firechat-mesh-networks-coverage-hong-kong-protests/)
[^fc-wiki]: [Wikipedia — FireChat](https://en.wikipedia.org/wiki/FireChat)
[^rhul]: [Royal Holloway — Bridgefy](https://royalholloway.ac.uk/about-us/news/using-messaging-service-bridgefy-could-have-dire-consequences-for-users-if-privacy-protection-issues-aren-t-fixed)
[^usenix]: [USENIX Security 2022 — Breaking Bridgefy, again](https://www.usenix.org/conference/usenixsecurity22/presentation/albrecht)
[^tc-bitchat]: [TechCrunch — bitchat on App Store](https://techcrunch.com/2025/07/29/jack-dorseys-bluetooth-messaging-app-bitchat-now-on-app-store)
[^tt-bitchat]: [TechTarget — What is Bitchat](https://www.techtarget.com/whatis/feature/What-is-Bitchat)
[^bitchat-wp]: [bitchat WHITEPAPER.md](https://github.com/permissionlesstech/bitchat/blob/main/WHITEPAPER.md)
[^findmy]: [Apple Platform Security — Find My](https://support.apple.com/guide/security/sece994d0126/web)
[^cc]: [Crowd Connected — About](https://www.crowdconnected.com/about/); [Festival Insights 2017 (PDF)](https://www.crowdconnected.com/downloads/CC-FESTIVAL-INSIGHTS-2017.pdf)
[^bass-compass]: [App Store — Bass Compass](https://apps.apple.com/us/app/id6772378963)
[^buddy]: [App Store — BUDDY](https://apps.apple.com/us/app/-/id6446956574)
[^ai-coachella]: [AppleInsider — iBeacon at Coachella](https://appleinsider.com/articles/14/04/09/apples-ibeacon-tech-to-be-featured-at-coachella-music-and-arts-festival)
[^bonnaroo]: [Harvard D3 — Bonnaroo beacons](https://d3.harvard.edu/platform-digit/?p=2605)
[^adexchanger]: [AdExchanger — Live Nation location platform](https://adexchanger.com/data-exchanges/live-nation-will-offer-location-based-marketing-platform)

**Siguranță și GDPR**
[^houston-landing]: [Houston Landing — Astroworld planners](https://www.houstonlanding.org/astroworld-planners-foresaw-crowding-before-deadly-festival-no-way-we-are-going-to-fit-50k/)
[^texas]: [Texas Standard — Astroworld task force](https://texasstandard.org/stories/a-state-task-force-releases-findings-on-astroworld-concert-incident-along-with-ways-to-improve-safety-in-the-future/)
[^edpb]: [EDPB Guidelines 02/2026 on Anonymisation (PDF)](https://www.edpb.europa.eu/system/files/2026-07/edpb_guidelines_202602_anonymisation_v1_en_0.pdf)
[^hl-edpb]: [Hogan Lovells — rezumat EDPB 02/2026](https://hlc.com/en/publications/edpb-publishes-new-guidelines-on-anonymization-under-the-gdpr)
[^lnds]: [LNDS — răspuns la consultarea EDPB](https://www.edpb.europa.eu/system/files/consultation_feedback/1847/feedback_1847_lnds_edpb_anonymisation_response_final.pdf)

**Apple / iOS**
[^ni]: [Apple — Nearby Interaction](https://developer.apple.com/documentation/nearbyinteraction)
[^ni-init]: [Apple — Initiating and maintaining a session](https://developer.apple.com/documentation/nearbyinteraction/initiating-and-maintaining-a-session)
[^ni-config]: [Apple — NINearbyPeerConfiguration](https://developer.apple.com/documentation/nearbyinteraction/ninearbypeerconfiguration)
[^ni-edm]: [Apple — isExtendedDistanceMeasurementEnabled](https://developer.apple.com/documentation/nearbyinteraction/ninearbypeerconfiguration/isextendeddistancemeasurementenabled)
[^ni-susp]: [Apple — sessionWasSuspended](https://developer.apple.com/documentation/nearbyinteraction/nisessiondelegate/sessionwassuspended(_:))
[^ni-mpc]: [Apple — Discovering peers with Multipeer Connectivity (sample NI)](https://developer.apple.com/documentation/nearbyinteraction/discovering-peers-with-multipeer-connectivity)
[^uwb-eval]: [Flueratoru et al. — evaluare UWB pe smartphone-uri (arXiv)](https://arxiv.org/abs/2303.11220)
[^uwb-spec]: [Apple — NI UWB Interoperability Spec R3 (PDF)](https://developer.apple.com/download/files/Nearby-Interaction-with-UWB-Interoperability-Specification-R3.pdf)
[^tn3213]: [Apple TN3213 — Moving from Multipeer Connectivity to Network framework](https://developer.apple.com/documentation/technotes/tn3213-moving-from-multipeer-connectivity-to-network-framework)
[^forum836124]: [Apple Developer Forums 836124](https://developer.apple.com/forums/thread/836124)
[^mpc]: [Apple — Multipeer Connectivity](https://developer.apple.com/documentation/multipeerconnectivity)
[^wifiaware]: [Apple — Wi-Fi Aware](https://developer.apple.com/documentation/wifiaware)
[^wa-sample]: [Apple — Building peer-to-peer apps](https://developer.apple.com/documentation/wifiaware/building-peer-to-peer-apps)
[^cb-bg]: [Apple — Core Bluetooth: Background Processing](https://developer.apple.com/library/archive/documentation/NetworkingInternetWeb/Conceptual/CoreBluetooth_concepts/CoreBluetoothBackgroundProcessingForIOSApps/PerformingTasksWhileYourAppIsInTheBackground.html)
[^bt-list]: [Apple bluetooth-dev mailing list, 2020](https://lists.apple.com/archives/bluetooth-dev/2020/May/msg00006.html)
[^berkanan]: [BerkananSDK (GitHub)](https://github.com/steventroughtonsmith/BerkananSDK)
[^gps-offline]: [Apple Community 254808518](https://discussions.apple.com/thread/254808518)
[^natgeo]: [National Geographic — iPhone A-GPS](https://www.nationalgeographic.com/adventure/article/travel-tech-how-your-iphones-agps-works-in-the-wilderness)
[^cl-bas]: [Apple — CLBackgroundActivitySession](https://developer.apple.com/documentation/corelocation/clbackgroundactivitysession-3mzv3)
[^la]: [Apple — Displaying live data with Live Activities](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities)
[^la-start]: [Apple — Activity.request(...start:)](https://developer.apple.com/documentation/activitykit/activity/request(attributes:content:pushtype:style:alertconfiguration:start:))
[^timer]: [Apple — Text(timerInterval:)](https://developer.apple.com/documentation/swiftui/text/init(timerinterval:pausetime:countsdown:showshours:))
[^freq]: [Apple — NSSupportsLiveActivitiesFrequentUpdates](https://developer.apple.com/documentation/bundleresources/information-property-list/nssupportsliveactivitiesfrequentupdates)
[^forum717544]: [Apple Developer Forums 717544](https://developer.apple.com/forums/thread/717544)
[^forum776031]: [Apple Developer Forums 776031](https://developer.apple.com/forums/thread/776031)
[^forum788647]: [Apple Developer Forums 788647](https://developer.apple.com/forums/thread/788647)
[^classmethod]: [Classmethod — Live Activity cu locație](https://dev.classmethod.jp/en/articles/ios-live-activity-with-location)
[^imagerenderer]: [Apple — ImageRenderer](https://developer.apple.com/documentation/swiftui/imagerenderer)
[^datascanner]: [Apple — DataScannerViewController](https://developer.apple.com/documentation/visionkit/datascannerviewcontroller)
[^glass]: [Apple — Applying Liquid Glass to custom views](https://developer.apple.com/documentation/swiftui/applying-liquid-glass-to-custom-views)
[^glass-la]: [Apple — Displaying live data (activityBackgroundTint)](https://developer.apple.com/documentation/activitykit/displaying-live-data-with-live-activities)

**Distribuție și share**
[^altstore]: [AltStore FAQ — App IDs](https://faq.altstore.io/altstore-world/app-ids)
[^sideloadly]: [Sideloadly FAQ](https://sideloadly.io/faq); [uYouPlus #360](https://github.com/qnblackcat/uYouPlus/issues/360)
[^ig-stories]: [Meta — Sharing to Stories](https://developers.facebook.com/docs/instagram-platform/sharing-to-stories/)
[^tiktok]: [TikTok Share Kit iOS quickstart](https://developers.tiktok.com/doc/share-kit-ios-quickstart-v2)
[^maplibre-heat]: [MapLibre — Create a heatmap layer](https://maplibre.org/maplibre-gl-js/docs/examples/heatmap-layer/)

**Design NIBIRU**
[^nibiru-css]: [nibiru.net — bundle CSS de producție](https://nibiru.net/_next/static/chunks/2nouxgqzfgiaj.css)
[^nibiru-html]: [nibiru.net — homepage](https://nibiru.net)
[^galaxia]: [Poster GALAXIA](https://cdn.nibiru.net/media/nibiru/events/galaxia_web_24nov.jpg)
[^nebula]: [Poster NEBULA X](https://cdn.nibiru.net/media/nibiru/events/Nebula_2027.png)
[^stardust]: [Poster STARDUST](https://cdn.nibiru.net/media/nibiru/events/stardust_web_2nov.webp)
[^retrograde]: [Poster RETROGRADE](https://cdn.nibiru.net/media/nibiru/events/retrograde_web_2nov.webp)
