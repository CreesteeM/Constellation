<div align="center">

<img src="Constellation-Logo.svg" alt="Constellation" width="540">

### La NIBIRU, nu-ți pierzi niciodată constelația.

**Constellation** te ajută să-ți regăsești prietenii la festival când nu ai internet. Fiecare prieten e o stea pe hartă. Alege o stea ca să vezi cât de aproape sunteți.

**[Vezi demonstrația pe simulator · MP4 · 1 min 17 s](docs/demo-constellation.mp4)**

[Demo](#demo) · [Galerie](#galerie) · [Cum funcționează](#cum-funcționează) · [Pornire](#pornire) · [Teste](#teste)

</div>

---

## Despre proiect

Prototipul iOS a fost realizat pentru provocarea **Live & Festivals** din HACKSTAGE. Telefoanele din apropiere transmit poziții, mesaje și propuneri de întâlnire prin Bluetooth Low Energy (BLE). Pentru ultimii metri, Nearby Interaction poate indica direcția și distanța pe iPhone-uri compatibile.

## Demo

| Ce vrei să încerci | De ce ai nevoie | Ce se simulează |
| --- | --- | --- |
| **Prieteni simulați** | Un iPhone sau simulatorul iOS | Prietenii, pozițiile, răspunsurile și ghidarea |
| **Mod demo** | Două iPhone-uri în aceeași constelație | Pozițiile pe hartă și programul festivalului. Mesajele circulă prin Bluetooth. |
| **Dispecerat offline** | Un browser și fișierele proiectului | Aglomerația și cererile de ajutor |

### Pe un singur telefon

1. Scrie un nume, apasă **Creează constelația** și parcurge ghidul de permisiuni. Pe hartă, deschide **… → Prieteni simulați**. Apar patru prieteni, iar primul set începe peste trei minute.
2. După aproximativ 10 secunde, Mihai propune o întâlnire **La roata mare**. Apasă **Vin**. Dacă grupul are deja un punct de întâlnire, acesta rămâne pe hartă și poți continua direct.
3. În **Mesaje**, trimite **Unde ești?** către toți. În aproximativ trei secunde, Mihai răspunde „Sunt la scenă”.
4. Deschide **Prieteni și locații → Mihai**. Urmărește săgeata și distanța timp de aproximativ 20 de secunde. Când apare „V-ați regăsit!”, apasă **Gata, ne-am găsit**.
5. Blochează telefonul ca să vezi numărătoarea inversă, prietenul cel mai apropiat și întâlnirea în Live Activity. Apoi deschide **… → Recap-ul serii**. Constelația se desenează pe ecran, iar **Distribuie recap-ul** deschide meniul iOS cu imaginea finală de 1080 × 1920 px.

**Pentru o nouă rundă**, alege **… → Oprește modul demo**, apoi **Prieteni simulați**. Aplicația elimină prietenii și conversațiile simulate, revine la poziția GPS disponibilă și pornește o nouă numărătoare inversă la reluare.

### Pe două iPhone-uri

1. Creează o constelație pe primul telefon. Deschide **Invită prieteni**. Pe al doilea telefon, scrie un nume și alege **Intră cu QR**. Scanează codul și păstrează-l privat, fiindcă oferă acces la grup.
2. Ține ambele aplicații deschise și Bluetooth activ. Pentru o probă fără internet, activează modul avion și verifică din nou Bluetooth pe ambele telefoane.
3. Pe primul telefon alege **… → Mod demo**. Când pe ambele apare **DEMO**, verifică dacă primul set începe la aceeași oră. Cele două stele pornesc din poziții diferite pe harta NIBIRU.
4. Trage propria stea pe hartă și verifică deplasarea pe celălalt telefon. Trimite **Sunt la scenă** și urmărește confirmarea de livrare. Alege apoi colegul din **Prieteni și locații** pentru ghidare.

Simularea pe un singur telefon acoperă traseul din filmare. Pentru a verifica schimbul BLE și direcția UWB ai nevoie de două dispozitive fizice compatibile.

## Galerie

Capturile și filmarea folosesc date fictive. Pe hartă, stelele și liniile se mișcă împreună. Etichetele arată distanța și semnalează pozițiile vechi.

### Aplicația iOS

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/map-demo.png" alt="Hartă NIBIRU cu patru prieteni și ora următorului set" width="210"><br><b>Harta grupului</b></td>
    <td align="center"><img src="docs/screenshots/proposal.png" alt="Mihai propune o întâlnire la roata mare" width="210"><br><b>Propunere de întâlnire</b></td>
    <td align="center"><img src="docs/screenshots/friends.png" alt="Lista prietenilor, cu distanțe și ultima actualizare" width="210"><br><b>Prieteni și locații</b></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/messages.png" alt="Mesaj livrat și răspunsul simulat al lui Mihai" width="210"><br><b>Mesaje offline</b></td>
    <td align="center"><img src="docs/screenshots/finder-demo.png" alt="Săgeata și cadranul la apropierea de Mihai" width="210"><br><b>Ultimii metri</b></td>
    <td align="center"><img src="docs/screenshots/reunion.png" alt="Animația de confirmare a regăsirii" width="210"><br><b>Regăsirea</b></td>
  </tr>
  <tr>
    <td align="center"><img src="docs/screenshots/live-activity.png" alt="Ecranul blocat cu următorul set, distanța până la Bianca și punctul de întâlnire" width="210"><br><b>Live Activity</b></td>
    <td align="center"><img src="docs/screenshots/sos-request.png" alt="Formularul de ajutor cu opțiunea de a atașa poziția" width="210"><br><b>Cerere de ajutor</b></td>
    <td align="center"><img src="docs/screenshots/recap.png" alt="Constelația finală cu cinci stele, o regăsire și un mesaj offline" width="210"><br><b>Recap-ul serii</b></td>
  </tr>
</table>

### Dashboard pentru organizatori

Dispeceratul pornește în **Mod offline**, cu simularea pe pauză la 23:35. Selectează **Pierdut** ca să vezi zona incidentului de lângă NIBIRU Arena. Apasă **Toată harta**, apoi **Pornește** pentru a urmări cum se schimbă densitatea. Pragul `k` ascunde celulele cu mai puține dispozitive decât limita aleasă.

<p align="center"><img src="docs/screenshots/dashboard.png" alt="Dashboard NIBIRU cu heatmap, SOS simulat, zone aglomerate și controale" width="900"></p>

**Prezentarea Constellation la Kiss FM — Sub25m**

https://github.com/user-attachments/assets/161b92b7-b691-4c62-84f9-b962cc19b875

[Descarcă prezentarea în format MP4](docs/screenshots/constellation_v9_kissfm_sub25MB.mp4).

## Cum funcționează

- **Harta grupului.** GPS-ul furnizează ultima poziție cunoscută. Aplicația afișează vechimea informației, fiindcă un prieten se poate deplasa între două actualizări. În demo poți muta propria stea prin tragere.
- **Mesajele.** Poți alege o replică rapidă sau scrie un mesaj de până la 80 de caractere. Confirmarea indică livrarea, iar la primire vezi prin câte telefoane a trecut mesajul.
- **Ghidarea.** Intensitatea semnalului Bluetooth oferă un indiciu de proximitate. Pe dispozitivele compatibile, Nearby Interaction folosește Ultra Wideband (UWB) pentru distanță și direcție.
- **Live Activity și recapitularea.** Informațiile despre set și grup apar pe ecranul blocat și în Dynamic Island. Cardul final păstrează pozițiile din momentul deschiderii, inclusiv în imaginea distribuită.

### Rețeaua mesh

Fiecare telefon transmite și primește pachete prin BLE. Schimbul dintre prieteni funcționează fără un server central.

- **Retransmitere.** Telefonul reține pachetele și le transmite când întâlnește un vecin. Coada se salvează local și se reîncarcă la repornire. Mesajele pot parcurge până la 7 salturi, iar pozițiile până la 4.
- **Confidențialitate.** Conținutul pachetelor este criptat cu ChaChaPoly folosind cheia grupului primită prin QR. Telefoanele din alte grupuri pot retransmite pachetele fără a le citi conținutul. Identificatorul emis se schimbă în fiecare oră.
- **Prioritate și deduplicare.** Mesajele grupului și cererile SOS au prioritate. Aplicația elimină duplicatele și păstrează cea mai recentă poziție pentru fiecare prieten.
- **Expirare.** O poziție poate fi retransmisă timp de 30 de minute, un mesaj timp de 6 ore și o cerere SOS timp de 2 ore.

## Pornire

### Aplicația iOS

Ai nevoie de macOS și Xcode cu suport pentru iOS 26 sau mai nou. Deschide proiectul în Xcode din directorul în care ai clonat codul.

```sh
open Constellation.xcodeproj
```

Alege schema **Constellation**, selectează simulatorul iPhone 17 sau un iPhone fizic și pornește aplicația. Pentru instalarea pe telefon, configurează aceeași echipă de semnare în Xcode pentru **Constellation** și **ConstellationWidget**. Extensia asigură afișarea Live Activity. Dacă modifici `project.yml`, regenerează proiectul cu `xcodegen generate`.

La prima configurare, ghidul cere pe rând acces la Bluetooth, locație și notificări. Apasă **Gata** după ultima solicitare. Pentru scanarea QR, permite accesul la cameră. În simulator poți lipi codul manual.

### Dashboard offline

```sh
open dashboard/index.html
```

Păstrează structura proiectului, fiindcă pagina folosește harta din `Constellation/Resources/` și fontul din `Shared/Fonts/`. Când deschizi fișierul local, dashboard-ul folosește exclusiv date simulate.

### Gateway local pentru SOS

Pentru a testa primirea unei cereri de pe iPhone, conectează Mac-ul și telefonul la aceeași rețea locală de încredere. Rulează gateway-ul cu Python 3 din rădăcina proiectului.

```sh
python3 dashboard/gateway.py
```

1. Deschide pe Mac adresa dashboard-ului afișată în terminal. Parametrul `token` activează conexiunea pentru sesiunea curentă.
2. Pe telefon, deschide **Mesaje → Cere ajutorul personalului → Setări pentru demo**. În adresa pentru telefon afișată în terminal, înlocuiește `IP-UL-MAC-UL` cu IP-ul local al Mac-ului și păstrează tokenul. Introdu adresa completă în câmpul pentru gateway.
3. Alege dacă atașezi poziția, apoi ține apăsat trei secunde butonul categoriei de test. Dacă atașezi poziția, operatorul gateway-ului poate vedea coordonatele. În dashboard poți marca cererea drept preluată.

Gateway-ul servește fișiere din directorul proiectului și păstrează cererile în memorie cel mult 24 de ore. Oprește-l după probă cu `Ctrl+C`. Harta densității rămâne simulată și când gateway-ul este conectat.

## Teste

Rulează suita Swift Testing pe simulatorul iPhone 17.

```sh
xcodebuild -scheme Constellation -destination 'platform=iOS Simulator,name=iPhone 17' test
```

Testele acoperă inclusiv sincronizarea dintre două instanțe în memorie, resetarea demo-ului, poziționarea etichetelor, rotația săgeții, actualizările Live Activity și exportul recapitulării la 1080 × 1920 px. Proba radio se face separat, urmând [pașii pentru două iPhone-uri](#pe-două-iphone-uri).

## Tehnologii

Aplicația folosește Swift 6, SwiftUI și framework-uri Apple, printre care CoreBluetooth, CoreLocation, NearbyInteraction, ActivityKit, CryptoKit, VisionKit și UserNotifications. Dashboard-ul folosește HTML, CSS, JavaScript și Canvas 2D. Gateway-ul folosește biblioteca standard Python.

## Limitări

- iOS poate limita schimbul BLE în fundal. Pentru o demonstrație, ține ambele aplicații deschise.
- Orientarea UWB depinde de modelul iPhone-ului, permisiuni, distanță și condițiile din jur. GPS-ul poate fi imprecis sau indisponibil în interior.
- Cererile SOS sunt destinate testelor. Prototipul nu este un serviciu de urgență. În caz de pericol imediat, contactează serviciile de urgență.

## Date și materiale

Harta NIBIRU și fontul Space Grotesk sunt materiale terțe. Găsești sursele, licențele, instrumentele AI și contribuțiile asistate de AI în [`AI_USAGE.md`](AI_USAGE.md).

## Licență

Nu este definită încă o licență pentru codul proiectului. Materialele terțe își păstrează licențele și condițiile proprii.

<div align="center">

**Găsește-ți oamenii. Ține-ți constelația aproape.**

</div>
