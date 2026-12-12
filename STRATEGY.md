# Constellation: strategie și aliniere business ↔ tehnic

> Documentul de business al echipei. Se citește împreună cu `SPEC.md`, care e sursa pentru tot ce ține de tehnic.
> Owner: Robert (business). Tehnic: Cristi. Ultima actualizare: 12 dec 2026, 11:20.
> Regulă: dacă ceva de aici contrazice `SPEC.md`, ne oprim și decidem împreună. Pe scenă există o singură versiune.

---

## 0. TL;DR pentru Cristi

1. **Totul merge offline**, fără semnal și fără internet, pe toată aria festivalului (mesh BLE + Stele fixe).
2. Funcțiile noi alese, în ordinea priorității: **§3**.
3. Harta oficială NIBIRU **nu intră** în app fără permisiune scrisă. Implicit folosim o hartă proprie, desenată peste OSM: **§7**.
4. În demo, sponsorii sunt **fictivi** (Art. 9.1): **§5.3**.

---

## 1. Poziționarea (o singură frază, folosită peste tot)

**Constellation e stratul offline care lipsește din aplicația NIBIRU.** Prietenii tăi rămân pe hartă și pot face planuri împreună chiar și fără semnal. NIBIRU primește un canal oficial care ajunge la toată lumea și fără rețea, plus un nou spațiu publicitar pentru sponsori.

- Nu suntem o aplicație separată și nu concurăm aplicația oficială NIBIRU. Suntem un **modul** care intră în ea.
- Linia de pitch: *„La NIBIRU nu-ți pierzi niciodată constelația.”*
- Fraza de impact: *„Funcțiile astea le folosesc deja sute de milioane de oameni în Bump, Snapchat și Locket. Noi le facem să meargă exact acolo unde internetul cade: la festival.”*

## 2. Același limbaj pe scenă și în aplicație

| Concept | Nume | Inspirat din |
|---|---|---|
| Harta cu prietenii | **Constelația** | Zenly / Bump |
| Intrare în grup prin apropierea telefoanelor | **Scânteia** | Bump |
| Pop-up cu Vin / Nu vin + meet point | **Propunerea** | Partiful / sondajele din chat |
| Propunere plătită de un brand | **Adunarea** | — |
| Notificare automată la sosire / plecare | **Am ajuns** | Snap Map (Arrival Notifications, Home Safe) |
| Avertizări pentru prieteni | **Alerte de grijă** | Life360 / Zenly |
| Cerere de ajutor către staff | **SOS** | Life360 (SOS) / Find My |
| Anunț oficial semnat de NIBIRU | **Vocea NIBIRU** | — |
| Relee fixe pe teren | **Stele fixe** | — |
| Poză sincron în grup la drop | **Momentul** | BeReal |
| Imaginea de final, cu sponsor | **Recap powered by [brand]** | Spotify Wrapped |
| Săgeata UWB pentru ultimii metri | **Găsește-l** | Find My |
| Panoul pentru organizator | **Dashboard-ul NIBIRU** | — |

Nu promitem pe slide funcții care nu apar în demo. AI-ul l-am folosit la construcție (`AI_USAGE.md`), cum cere regulamentul.

## 3. Funcțiile alese, în ordinea priorității

Toate funcționează **offline**: GPS local + mesh BLE criptat cu cheia grupului, store-and-forward. Construiesc peste ce există deja în repo (F1–F10 din SPEC).

| # | Funcție | Ce face | Criterii atinse | Construiește peste |
|---|---|---|---|---|
| **P1** | **Vocea NIBIRU** | Dispeceratul trimite din dashboard un anunț **semnat digital de NIBIRU** („Plaja se închide, mergeți spre ieșirea Nord”). Ajunge la toată lumea prin mesh, cu prioritate maximă, și nu poate fi falsificat (doar cheia NIBIRU semnează). La evacuare, ecranul arată săgeata și culoarea spre ieșirea cea mai apropiată. | Impact, Aplicabilitate, Originalitate | dashboard F8 + gossip F3 (pachet nou `announce`, semnătură Ed25519, TTL mare) |
| **P2** | **SOS către staff** | Buton SOS (ținut apăsat 3 s, ca să nu fie apăsat din greșeală) cu tipul: **medical / m-am pierdut / siguranță**. Cererea pleacă **criptată cu cheia staff-ului NIBIRU** (doar staff-ul o poate citi) și sare prin mesh și prin Stelele fixe până la cel mai apropiat telefon de staff și la dashboard, cu poziția și ora. Staff-ul apasă **„Preiau”**, iar omul primește înapoi **„Ajutorul vine · Echipa medicală 2 · ~3 min”**, tot offline. Prietenii din constelație primesc și ei alerta. În dashboard: feed SOS live pe hartă, cu stare *nou / preluat / rezolvat*. | Impact (cel mai mare), Aplicabilitate, Funcționalitate | feed-ul SOS simulat din dashboard F8 există deja + S1 din SPEC (pachet `sos` + `sosAck`, cheie publică staff) |
| **P3** | **Propunerea** | Pop-up la tot grupul: *„Robert propune: un shot de tequila 🍋 · 📍 Barul de lângă Arena · în 10 min”* + **[Vin] [Nu vin] [Mai târziu]**. Cel care propune alege textul (sugestii sau scris), **meet point-ul pe hartă** și ora. Răspunsurile se numără live („3 vin · 1 nu”). Cine a zis „Vin” vede distanța și butonul „Găsește-l”. | Funcționalitate, Prezentare, Aplicabilitate | presets F6 + meet pin F7 (pachete noi `invite` + `rsvp`) |
| **P4** | **Stele fixe** | Noduri BLE fixe la scene, baruri, intrări și puncte medicale (telefoane vechi pe priză sau module BLE). Leagă mesh-ul și unde sunt puțini oameni, ca să fie acoperită toată aria. Fiecare poate purta brand. **În demo:** apar pe harta din dashboard cu eticheta „plan pentru pilot”. Opțional: un laptop sau un al treilea telefon în rol de releu. | Impact, Aplicabilitate, venit | gossip F3 (rol „relay-only”, fără UI) |
| **P5** | **Am ajuns** | Notificare automată la grup când intri sau ieși dintr-o zonă: „Ioana a ajuns la Arena”, „Mihai a ajuns la meet point”, „Ana a ieșit pe poarta Nord”. Geofence local pe harta NIBIRU. Fără să scrie nimeni nimic. | Impact, Funcționalitate | Location + harta + gossip (pachet `arrive`) |
| **P6** | **Alerte de grijă** | „Bateria lui Mihai: 5%, ultima poziție aici”. „Ioana nu mai e în rază de 30 min (03:00)”. „Andrei a ieșit din festival singur”. Praguri configurabile. | Impact | `Fix.battery` deja există + timestamp-uri |
| **P7** | **Scânteia** | Apropiați telefoanele (UWB < ~0,3 m sau RSSI foarte puternic, plus scuturare) și ați intrat în aceeași constelație, cu animația „două stele se ating”. Când doi prieteni se întâlnesc fizic, restul grupului primește „Ana și Mihai sunt împreună”. QR-ul (F1) rămâne ca alternativă. | Originalitate, Prezentare | F1 + Finder/NI F4 |
| **P8** | **Adunarea** | Aceeași componentă ca Propunerea, cu eticheta **„Sponsorizat”**: *„Constelația se strânge la petrecerea [brand] la 23:00, Scena Plajă.”* Trimisă din dashboard. Sponsorul primește numărul agregat de „Vin”. | Aplicabilitate, venit | P3 + dashboard |
| **P9** | **Recap powered by** | Rama sponsorului pe recap-ul pe care fanii îl postează a doua zi. | Aplicabilitate, Prezentare, venit | Recap F9 |
| **P10** | **Momentul** | La drop-ul headliner-ului (ora din program), toți din grup primesc „fă o poză acum”. Pozele rămân pe telefon și intră în recap. Poate fi și „Momentul powered by [brand]”. | Originalitate, Prezentare | Schedule + Recap F9 (trigger local, fără transfer de poze prin mesh) |

**Dacă nu e timp de tot:** P3 → P5 → P2 → P1 → P6 → P7 → P8 → P9 → P10. P4 se arată doar în dashboard.

**Nu intră acum** (rămân pentru roadmap): chat text, Lanterna, Zone bonus, Unda, Polaroid pe Lock Screen, Mod fantomă, Star Points, Explorează NIBIRU.

### Ce spunem onest dacă suntem întrebați
- Ecranele se aprind doar cu aplicația deschisă. În fundal, iOS permite doar notificare și vibrație.
- Stelele fixe nu există în sala din București. Le arătăm ca plan pentru pilot.
- Bluetooth-ul în fundal pe iOS e best-effort (SPEC §10.4).

## 4. Cifrele permise (o singură sursă, din SPEC §3.1)

| Cifră | Folosim așa |
|---|---|
| 2,6M+ vizite în primul sezon | „2,6 milioane de vizite” |
| ~42.000 de vizitatori pe zi | „aproape 42.000 de oameni pe zi pe aceeași plajă” |
| Sezonul 2027: 74 de zile | „74 de zile de festival” |
| Beach, Please! 2025: de 3 ori mai multe antene | „organizatorii au triplat antenele” |
| BP 2025: 100 de camere CCTV legate de dispecerat | „completăm dispeceratul vostru” |
| Aplicația NIBIRU: ~9.000 de descărcări în prima zi | „distribuție din ziua 1” |
| Snapchat: >1,5M notificări de sosire pe zi; Home Safe folosit de >1M oameni în 8 luni | dovadă pentru „Am ajuns” |
| Locket: >80M descărcări, >9M utilizatori activi zilnic | dovadă că funcțiile sociale pe Lock Screen prind |
| Snap Map: 65% din vizitele în locuri noi sunt unde au fost prietenii | dovadă că oamenii merg unde sunt prietenii |

**Interzis pe scenă:**
- „rețeaua a căzut la NIBIRU” (nu avem nicio sursă)
- „NIBIRU nu vede mulțimea” (au dispecerat și CCTV)
- cifre de venit prezentate ca sigure

## 5. Modelul de business: vânzare directă a modulului

### 5.1 Atenție la regulament
Art. 8.4 îi dă organizatorului (Global Records Group și afiliații) o opțiune de 12 luni să ia o **licență neexclusivă, doar pentru uz intern**, pe cod, cu **€1.000 brut**. Beneficiarii nu au voie să vândă, să distribuie sau să sublicențieze proiectul.

**Consecința strategică:** codul în sine îl pot obține ieftin. Vindem ce nu e inclus în licență: **integrarea, mentenanța, actualizările iOS, dashboard-ul operat de noi, rețeaua de Stele fixe, vânzarea sponsorilor și dreptul de a-l folosi la alte festivaluri**.

### 5.2 Oferta către NIBIRU

| Componentă | Ce primesc | Cum se plătește |
|---|---|---|
| **Integrare** (o singură dată) | Modulul integrat în aplicația NIBIRU, harta lor, brandul lor, testare pe teren | taxă de setup |
| **Licență de sezon** | Modulul activ în cele 74 de zile + actualizări + suport în timpul festivalurilor | sumă fixă / sezon |
| **Siguranță** (add-on) | Vocea NIBIRU + SOS către staff + dashboard + Stele fixe instalate și operate de noi | sumă fixă / sezon |
| **Stratul de sponsori** | Adunări, Recap powered by, Momentul powered by, Stele fixe cu brand | revenue share pe activare |
| **Exclusivitate** (opțional) | Niciun alt festival de pe litoral nu primește modulul în 2027 | primă de exclusivitate |

**Formula de prezentat (fără sume fixe pe scenă):**
`Venit = setup + licență sezon + siguranță + (activări sponsori × preț × cota noastră)`

**Ipoteze de lucru** (de validat, nu pentru slide): la 2,6M vizite, chiar și 1 cent pe vizită înseamnă ~€26.000 pe sezon doar din licență.

### 5.3 Formatele de sponsorizare
1. **Adunarea:** Propunere sponsorizată cu Vin / Nu vin. Sponsorul primește numărul de „Vin”, o metrică pe care niciun banner nu o poate da.
2. **Recap powered by [brand]:** pe imaginea pe care fanii o postează.
3. **Momentul powered by [brand]:** la drop-ul headliner-ului.
4. **Stea fixă powered by [brand]:** acoperirea rețelei, plătită de sponsor.

> În demo folosim un brand **fictiv** (de ex. „ORBIT Energy”). Kiss FM sau Ursus nu: Art. 9.1 interzice mărcile terților fără permisiune. În pitch spunem: „orice brand: un radio, o bere, un operator telecom”.
> Adunările sponsorizate pentru alcool se arată doar utilizatorilor 18+.

### 5.4 Extinderea
Pilot NIBIRU → sezonul complet → Beach, Please! și evenimentele Global Records → licență către alte festivaluri din Europa de Est (posibil tocmai pentru că licența lor nu le permite revânzarea).

## 6. Cererea (ultima frază din pitch)

„Cererea” înseamnă ce vrem concret de la juriu și de la NIBIRU când coborâm de pe scenă.

**Cererea noastră:** *„Vrem un pilot la un festival NIBIRU în vara lui 2027, integrat în aplicația voastră. Dacă atinge KPI-urile, îl extindem pe tot sezonul.”*

KPI-urile pilotului (slide de rezervă):
- **Principal:** ≥ 15% dintre deținătorii de bilete activează modulul
- **Secundare:**
  - ≥ 60% intră într-un grup
  - ≥ 25% distribuie recap-ul
  - ≥ 1 sponsor plătește o Adunare
  - Vocea NIBIRU și SOS testate cu dispeceratul (timp de preluare SOS < 2 min)

**Decizia:** GO dacă se atinge KPI-ul principal și minimum 2 din 4 secundare.

## 7. Harta (decizie)

Harta oficială (`nibiru.net/harta`) e „© 2026 Nibiru. Toate drepturile rezervate.”, fără licență de folosire. Art. 9.1 și 8.2 ne fac răspunzători, iar organizatorul poate descalifica.

1. **Implicit:** hartă proprie, schematizată în stilul constelației, peste conturul NIBIRU din **OpenStreetMap** (ODbL, cu atribuirea „© contribuitorii OpenStreetMap”). Georeferențierea din OSM există deja.
2. **Azi:** Robert cere permisiunea la `hello@hackstage.ai` și la staff-ul de la eveniment.
3. **Doar cu permisiune scrisă:** comutăm pe harta oficială.

Replica de pitch: *„În producție folosim harta voastră. În demo am desenat-o noi, ca să vă respectăm drepturile.”*

## 8. Pitch: cine ce spune (4 minute)

| Timp | Cine | Ce |
|---|---|---|
| 0:00–0:25 | Robert | Hook: 2,6M vizite, 42.000/zi, antene triplate, „și tot îți pierzi prietenii” |
| 0:25–0:40 | Robert | Ambele telefoane în **mod avion**. „Tot ce urmează merge fără semnal.” |
| 0:40–2:40 | Cristi (demo), Robert (narează) | **Scânteia** → constelația → **Propunerea „shot de tequila”** cu Vin / Nu vin + meet point → **Am ajuns** la meet point → Găsește-l → **Alertă de grijă** (baterie) |
| 2:40–3:10 | Cristi + Robert | Telefonul 2 apasă **SOS** → apare în dashboard → staff-ul apasă „Preiau” → pe telefon apare „Ajutorul vine”. Apoi **Vocea NIBIRU** trimite un anunț către toți. Stelele fixe pe hartă: „așa acoperim tot festivalul” |
| 3:10–3:30 | Robert | Aceeași Propunere, acum **Adunare sponsorizată**, + **Recap / Momentul powered by**: „același gest, plătit de un brand” |
| 3:30–4:00 | Robert | Modelul de business într-o frază + **cererea** + linia de final |

Robert răspunde la întrebările de business, GDPR și piață. Cristi răspunde la cele tehnice (SPEC §10.3).

## 9. Planul pe ore

| Ora | Robert | Cristi |
|---|---|---|
| până la 12:00 | e-mailul pentru hartă, pitch-ul de 60 s pentru evaluatori | P3 |
| 12:00–15:00 | README, slide-uri (hook, business, cerere, rezerve) | P5, P2, P1, harta OSM |
| 15:00–18:00 | repetiții cu demo-ul real | P6, P7; demo „walkthrough-ready” pentru evaluatori |
| 18:00–22:00 | video de rezervă, Q&A | P8–P10, stabilizare, `.ipa` pe telefonul 2 înainte de 22:00 |
| 13 dec 09:00–10:00 | ultima repetiție | freeze |
| **13 dec 10:00–10:15** | **predare: repo + prezentare + video** | acces de citire pentru juriu |

## 10. Decizii deschise

- [ ] Opțiunea de €1.000 (Art. 8.4) e condiție de participare. Oferta noastră e construită ca să nu conteze (§5.1).
- [ ] Limba pitch-ului: română, cu slide-uri în engleză? De confirmat la kickoff.
- [ ] Prețurile din §5.2 rămân ipoteze până la discuția cu NIBIRU.
- [ ] Cristi confirmă efortul pentru P1 (semnătură), P2 (SOS cu răspuns) și P7 (Scânteia).
