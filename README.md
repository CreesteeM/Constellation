<div align="center">

<img src="Constellation-Logo.svg" alt="Constellation" width="540">

### La NIBIRU, nu-ți pierzi niciodată constelația.

**Constellation** este un prototip iOS offline-first care te ajută să-ți regăsești prietenii la festival. Stelele grupului tău se văd pe hartă, chiar și când internetul nu e disponibil.

[Despre proiect](#despre-proiect) · [Funcții](#ce-poți-face) · [Galerie](#galerie) · [Pornire](#pornire)

</div>

---

## Despre proiect

Constellation este un prototip iOS autonom care explorează un strat offline pentru NIBIRU: prietenii își partajează pozițiile, mesaje și punctul de întâlnire de la telefon la telefon prin Bluetooth Low Energy (BLE). Când dispozitivele compatibile sunt aproape, Nearby Interaction poate oferi orientare pentru ultimii metri. Dashboard-ul local afișează un heatmap simulat și poate primi cereri SOS prin gateway-ul de demo.

Proiectul a fost realizat pentru provocarea **Live & Festivals** din HACKSTAGE. Este un prototip de demonstrație, nu un serviciu de localizare sau de urgență.

## Ce poți face

- **Creează sau alătură-te unei constelații** prin cod QR, fără cont.
- **Vezi grupul pe harta NIBIRU**, cu poziții recente, proximitate și un punct de întâlnire.
- **Trimite mesaje rapide** care pot fi retransmise prin dispozitivele din apropiere.
- **Caută un prieten** cu orientare Nearby Interaction pe dispozitivele compatibile; aplicația oferă și o alternativă bazată pe proximitate BLE.
- **Urmărește următorul set** și prietenul apropiat prin Live Activity.
- **Trimite o cerere SOS** prin mesh; cu gateway-ul local configurat, cererea ajunge și în dashboard, unde personalul o poate marca preluată.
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

### Mesh-ul: fiecare telefon e un nod

Constellation nu are server: telefoanele formează singure o rețea mesh prin Bluetooth Low Energy. Fiecare telefon emite și ascultă în același timp, se conectează la vecinii din rază și dă mai departe ce primește.

- **Store-and-forward.** Telefonul tău păstrează pachetele pe care le duce, inclusiv pe ale altor grupuri, și le predă fiecărui vecin nou care apare în rază. Un mesaj trimis când nu e nimeni aproape pleacă singur în momentul în care te apropii de cineva.
- **Supraviețuiește închiderii aplicației.** Pachetele duse pentru alții sunt salvate pe telefon, așa că le duci mai departe și după ce iOS închide aplicația.
- **Mai multe salturi.** Un mesaj poate trece prin până la 7 telefoane, o poziție prin până la 4. În fișa prietenului vezi dacă poziția lui a venit direct sau prin câte telefoane a trecut.
- **Criptat pentru grup.** Totul e criptat cu cheia grupului primită prin QR (ChaChaPoly). Telefoanele străine dau mai departe pachetele fără să le poată citi sau modifica, iar identificatorul tău de pe rețea se schimbă în fiecare oră.
- **Fără dubluri.** Același mesaj nu apare de două ori, chiar dacă ajunge pe mai multe drumuri. Pentru fiecare prieten contează doar cea mai nouă poziție.
- **Gândit pentru mulțime.** Mesajele grupului tău și cererile SOS au prioritate și pleacă imediat. Pachetele străinilor așteaptă o fracțiune de secundă și nu mai sunt retransmise dacă vecinii le-au trimis deja, ca rețeaua să nu se înece când mii de telefoane sunt pe aceeași plajă.
- **Expiră singure.** Pozițiile circulă 30 de minute, mesajele 6 ore, cererile SOS 2 ore.

Pozițiile sunt afișate cu momentul ultimei actualizări; o poziție mai veche poate să nu mai reflecte locul actual al persoanei. Schimbul între telefoane și funcțiile de bază sunt concepute pentru utilizare fără internet. Gateway-ul SOS cere ca telefonul și calculatorul să poată comunica în aceeași rețea locală. Heatmap-ul rămâne simulat.

## Pornire

### Aplicația iOS

- macOS și Xcode cu suport pentru iOS 26
- iPhone cu iOS 26 sau mai nou
- Două iPhone-uri pentru a demonstra schimbul BLE; funcția Nearby Interaction depinde de compatibilitatea dispozitivului

Generează proiectul și deschide-l în Xcode:

```sh
xcodegen generate
open Constellation.xcodeproj
```

Alege schema **Constellation**, selectează un iPhone sau simulator și pornește aplicația. Creează o constelație pe un telefon și alătură al doilea telefon scanând codul QR. Pentru BLE și Nearby Interaction folosește dispozitive fizice; activează Bluetooth și acordă permisiunea de localizare când ți se cere. Funcția Nearby Interaction este disponibilă doar pe dispozitive compatibile.

La prima intrare cu QR, aplicația cere accesul la cameră și deschide scanerul după ce apeși „Permite”. După crearea sau alăturarea unei constelații, ghidul cere pe rând Bluetooth, locația și notificările; apasă „Gata” după ultimul prompt pentru a încheia configurarea. Ghidul nu se repetă la ieșirea și reintrarea în constelație. Dacă accesul la cameră a fost refuzat anterior, iOS nu afișează din nou promptul; activează-l din Configurări → Constellation → Cameră. În simulator camera nu este disponibilă, dar poți lipi codul QR manual.

### Capturi din aplicație

Ecrane din buildul iOS actual, capturate pe simulator. Prietenii, mesajele și punctele de întâlnire din capturi sunt date fictive de demo.

<table>
  <tr>
    <td align="center"><img src="docs/screenshots/map-demo.png" width="230" alt="Harta constelației și punctul de întâlnire de demo"><br><b>Hartă și punct de întâlnire</b></td>
    <td align="center"><img src="docs/screenshots/friends.png" width="230" alt="Lista prietenilor și distanțele de demo"><br><b>Prieteni și locații</b></td>
    <td align="center"><img src="docs/screenshots/messages.png" width="230" alt="Mesaje și răspunsuri rapide"><br><b>Mesaje prin mesh</b></td>
  </tr>
</table>

### Dashboard

Deschis direct în browser, dashboard-ul folosește date de aglomerație și cereri SOS fictive:

```sh
open dashboard/index.html
```

### Gateway local pentru SOS

Ai nevoie de Python 3. Pornește serverul din rădăcina proiectului:

```sh
python3 dashboard/gateway.py
```

Terminalul afișează adresa dashboard-ului cu token-ul sesiunii și adresa gateway-ului pentru telefon. Deschide prima adresă în browser, apoi introdu adresa gateway-ului în formularul SOS din aplicație. Telefonul și calculatorul trebuie să poată comunica în aceeași rețea locală. Gateway-ul ține cererile în memorie și le șterge după 24 de ore sau când serverul se oprește.

## Tehnologii

SwiftUI și Swift 6, cu framework-uri Apple: CoreBluetooth, CoreLocation, NearbyInteraction, ActivityKit, CryptoKit, VisionKit și UserNotifications. Dashboard-ul este HTML/CSS/JavaScript și desenează harta și heatmap-ul pe Canvas 2D; gateway-ul folosește biblioteca standard Python.

## Limitări

- BLE în fundal pe iOS este best-effort; demonstrația mesh-ului e destinată în primul rând aplicației deschise.
- Orientarea UWB depinde de modelul iPhone-ului, permisiuni, distanță și condițiile din jur.
- GPS-ul poate fi imprecis sau indisponibil în interior.
- Dashboard-ul este un prototip. Heatmap-ul și cererile simulate nu reprezintă participanți reali; cererile SOS live sunt trimise către gateway-ul local de demo și nu reprezintă un serviciu de urgență.
- Nu folosi aplicația pentru urgențe reale. În caz de pericol imediat, contactează serviciile de urgență.

## Date și materiale

Modul demo folosește prieteni, poziții și cereri fictive. Dashboard-ul indică datele simulate. Harta NIBIRU și fontul Space Grotesk sunt materiale terțe; detaliile privind sursele, licențele, instrumentele AI și contribuțiile asistate de AI sunt documentate în [`AI_USAGE.md`](AI_USAGE.md).

## Licență

Nu este definită încă o licență pentru codul proiectului. Asset-urile terțe își păstrează licențele și condițiile proprii.

<div align="center">

**Găsește-ți oamenii. Ține-ți constelația aproape.**

</div>
