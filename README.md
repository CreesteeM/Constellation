<div align="center">

<img src="Constellation-Logo.svg" alt="Constellation" width="540">

### La NIBIRU, nu-ți pierzi niciodată constelația.

**Constellation** este un prototip iOS offline-first care te ajută să-ți regăsești prietenii la festival. Stelele grupului tău se văd pe hartă, chiar și când internetul nu e disponibil.

[Despre proiect](#despre-proiect) · [Funcții](#ce-poți-face) · [Galerie](#galerie) · [Pornire](#pornire)

</div>

---

## Despre proiect

Constellation explorează un strat offline pentru aplicația NIBIRU: prietenii își partajează pozițiile și mesaje scurte de la telefon la telefon prin Bluetooth Low Energy (BLE). Când dispozitivele compatibile sunt aproape, Nearby Interaction poate oferi orientare pentru ultimii metri. Un dashboard local ilustrează cum ar putea personalul să primească cereri de ajutor.

Proiectul a fost realizat pentru provocarea **Live & Festivals** din HACKSTAGE. Este un prototip de demonstrație, nu un serviciu de localizare sau de urgență.

## Ce poți face

- **Creează sau alătură-te unei constelații** prin cod QR, fără cont.
- **Vezi grupul pe harta NIBIRU**, cu poziții recente, proximitate și un punct de întâlnire.
- **Trimite mesaje rapide** care pot fi retransmise prin dispozitivele din apropiere.
- **Caută un prieten** cu orientare Nearby Interaction pe dispozitivele compatibile; aplicația oferă și o alternativă bazată pe proximitate BLE.
- **Urmărește următorul set** și prietenul apropiat prin Live Activity.
- **Cere ajutorul personalului** prin mesh; un gateway local opțional poate transmite cererea către dashboard.
- **Încearcă modul demo** cu poziții fictive și explorează dashboard-ul cu date marcate ca simulate.

<a id="galerie"></a>
## Cum arată

<table>
  <tr>
    <td width="34%" align="center"><img src="docs/screenshots/map-demo.png" alt="Harta Constellation cu locurile NIBIRU și acțiunile aplicației" width="270"></td>
    <td>
      <h3>Festivalul, dintr-o privire</h3>
      <p>Harta desenată pentru NIBIRU pune locurile și scenele la locul lor. Din comenzile laterale poți recentra harta, fixa un punct de întâlnire, trimite un mesaj sau deschide scanarea de grup.</p>
      <p>În partea de jos apare următorul set, ca să știi ce urmează în timp ce îți cauți prietenii.</p>
      <sub>Captură din simulator. Numele și pozițiile afișate sunt fictive.</sub>
    </td>
  </tr>
</table>

## Cum funcționează

```text
GPS → ultima poziție cunoscută → BLE mesh → harta grupului
                                  ├── mesaje rapide
                                  └── cerere SOS → gateway local (opțional) → dashboard
BLE RSSI → proximitate                         Nearby Interaction → căutare de aproape
```

Pozițiile sunt afișate cu momentul ultimei actualizări; o poziție mai veche poate să nu mai reflecte locul actual al persoanei. Funcțiile de bază sunt concepute pentru utilizare fără internet, însă SOS-ul confirmat de personal cere gateway-ul local și conectivitatea aferentă.

## Pornire

### Aplicația iOS

- macOS și Xcode compatibile cu proiectul
- iOS 26 sau mai nou
- Două iPhone-uri pentru a demonstra schimbul BLE; funcția Nearby Interaction depinde de compatibilitatea dispozitivului

Generează proiectul și deschide-l în Xcode:

```sh
xcodegen generate
open Constellation.xcodeproj
```

Alege schema **Constellation**, selectează un iPhone sau simulator și pornește aplicația. Pentru testarea BLE și Nearby Interaction, folosește dispozitive fizice. Activează Bluetooth; pentru locația GPS, acordă permisiunea cerută de iOS.

### Dashboard și gateway local

Dashboard-ul poate fi deschis direct în browser:

```sh
open dashboard/index.html
```

Pentru fluxul live SOS, pornește gateway-ul Python și configurează în aplicație adresa lui locală. În rețele care izolează dispozitivele, telefonul și calculatorul trebuie să poată comunica între ele.

## Tehnologii

SwiftUI și Swift 6, cu framework-uri Apple: CoreBluetooth, CoreLocation, NearbyInteraction, ActivityKit, CryptoKit, VisionKit și UserNotifications. Dashboard-ul este HTML/CSS/JavaScript, cu MapLibre GL JS; gateway-ul folosește Python.

## Limitări

- BLE în fundal pe iOS este best-effort; demonstrația mesh-ului e destinată în primul rând aplicației deschise.
- Orientarea UWB depinde de modelul iPhone-ului, permisiuni, distanță și condițiile din jur.
- GPS-ul poate fi imprecis sau indisponibil în interior.
- Dashboard-ul este un prototip. Heatmap-ul și cererile simulate nu reprezintă participanți reali; fluxul live SOS funcționează doar cu gateway configurat.
- Nu folosi aplicația pentru urgențe reale. În caz de pericol imediat, contactează serviciile de urgență.

## Date și materiale

Modul demo folosește prieteni, poziții și cereri fictive. Dashboard-ul indică datele simulate. Harta NIBIRU și fontul Space Grotesk sunt materiale terțe; detaliile privind sursele, licențele, instrumentele AI și contribuțiile asistate de AI sunt documentate în [`AI_USAGE.md`](AI_USAGE.md).

## Licență

Nu este definită încă o licență pentru codul proiectului. Asset-urile terțe își păstrează licențele și condițiile proprii.

<div align="center">

**Găsește-ți oamenii. Ține-ți constelația aproape.**

</div>
