# KONCEPT – „Borrowed Time” (robocza nazwa) w jednym dokumencie

> **Po przeglądzie autora 10–13.11.2026 (DECYZJE D204–D223, plan `docs/przeglad_13_11/plan/…`) poprawione: fale bez kumulacji, pomocnik, `SIN MATCH` usunięty, kucie pierścieni w Ladzie, klik Maszyny → ofiary, Drzewo Blizn (przytrzymanie), menu, demon, Danina (nowa); wdrożenie: zadania Z01–Z26, brief `docs/briefy/2026-11-14-przeglad.md`.** Stan na 29.10.2026. To jest aktualna, spójna wersja Konceptu v2 po wszystkich decyzjach z 21–29.10 (w tym druga runda 29.10: D1, D5b, D13b, D14b/c, D17b, D22b) (szczegóły i sprzeczności: `DECYZJE.md`; liczby: `balans.md`; każda mechanika osobno: `mechaniki/`). Czytasz ten plik, żeby zrozumieć **całą grę w 15 minut**.

## 1. Gra w sześciu zdaniach

Inkrementalna gra 2D z ilustracją tuszem v3 i pikselowym UI (Godot 4, Full HD, Steam, PEGI 18, gore z suwakiem krwi). Sprzedałeś duszę demonowi czasu i żyjesz na **Klepsydrze**: piasek ciągle spada, jest czasem i walutą naraz, a przy decyzjach się zatrzymuje. W piwnicy demona stawiasz **Maszyny** (Wyrok, Pokuta, Próba), a przez **Zsyp** w ścianie spadają falami **Potępieni** – kładziesz ich na Maszynach i zbierasz **Krew** (za śmierć) albo **Dusze** (za cierpienie i ocalenie). Krew kupuje rzeczy „na teraz” (Koperty z Kartami Losu, boosty, czas), Dusze rzeczy „na później” (Chór, pomocnicy, Okup), a z obu rosną Maszyny, schematy i Zaplecze. Gdy piasek się skończy, dostajesz **Blizny** i wydajesz je na **Drzewie Blizn** na perki na zawsze; w międzyczasie w każdym życiu od zera zbierasz **Lata** – gdy uzbierasz Próg dwa razy w jednym życiu, demon musi cię wypuścić. Im bliżej Progu, tym bardziej demon przeszkadza (**Kajdany**), a po pierwszym Progu zabiera 10% lat i zakłada **Ostatnie Kajdany**.

## 2. Premisa i klimat

Demon zabrał ci wszystkie lata, które miałeś przeżyć, i zostawił cię w swojej piwnicy z klepsydrą na kilka minut. Teraz to ty testujesz innych: demon przysyła potępionych, a ty budujesz dla nich próby. Ofiary to ludzie w maskach i workach – krwawią i krzyczą, ale maski odbierają im twarze. Gore pokazane wprost, tuszem; tryb „krew ograniczona” zmienia każdy krwawy element na wariant bez krwi. Nie kopiujemy znaków „Piły”; bierzemy tylko ideę próby z ceną. Demon oszukuje w słowach, nigdy w liczbach: każda szansa i cena jest widoczna przed decyzją.

## 3. Pętla jednego życia

```mermaid
flowchart TD
  A[Start życia: 10:00 piasku (D238), 4 Gniazda, Skrzynia Kluczy] --> B[Zsyp: fala ofiar na 4 pierścienie, nadwyżka przepada]
  B --> C{Klik Maszyny → klik ofiary}
  C -->|Wyrok| D[Śmierć → Krew, +1 s, Passa, szansa na Trofeum]
  C -->|Pokuta| E[Cierpienie → Dusze, szansa na Ocalonego]
  C -->|Próba| F{Los ± pomocnik ± kryształ}
  F -->|śmierć| D2[Krew ×1,15, Trofeum 30–60%]
  F -->|przeżycie| E2[Dusze ×1,15, Ocalony 30–60%]
  D --> G[Krew: Koperty, Upust, Szał, Tłum, Haki, Złomowisko, Maszyny Wyroku]
  E --> H[Dusze: Chór, Okup, Łaska, Sito, Alembik, pomocnicy, Maszyny Pokuty]
  E2 --> I[Ocalony przy Maszynie: CHÓR / ALEMBIK / REKRUTUJ]
  D2 --> J[Trofeum: POWIEŚ +5% Krwi / SPAL +0:10]
  G --> K[Schematy: cel → zakup, oferta demona co 10 min]
  H --> K
  K --> L[Więcej i lepsze Maszyny, kryształy, Zaplecze]
  L --> B
  B -. czas .-> M[Lata rosną z czasem i z Naznaczonych]
  M -->|20/40/55/70/80/90%| N[Kajdany: wybór 1 z 3, 6 etapów – D244]
  M -->|100% pierwszy raz| O[Scena Demona: −10% lat + Ostatnie Kajdany]
  M -->|100% drugi raz| P[KONIEC GRY]
  B -. piasek = 0 .-> Q[Śmierć → Podsumowanie → Blizny → Drzewo Blizn → nowe życie]
```

Jedno życie na starcie trwa ok. 3 minuty, dziesiąte ok. 10–15 minut, a udane (koniec gry na Kręgu I) 40–50 minut po ok. 15–25 życiach.

## 4. Dwie waluty, jeden podatek

| | Krew | Dusze | Czas |
| --- | --- | --- | --- |
| Skąd | Wyrok, przegrana Próba | Pokuta, wygrana Próba, Chór | ucieka 1 s/s; dosypują zabójstwa, także z perków (łącznie max 0:15/min, D70; od M9 limit modyfikowalny – Kajdany w dół, węzły drzewka Maszyny w górę do 0:30, D145/D150; Okup do −40%, D151), Trofea, Upust, Okup, karty, Lombard Ciała |
| Charakter | wybuch teraz, snowball Passą (+5% za zabójstwo w 4 s, max +100%) | procent składany, liniowo (Chór +5 Dusz/20 s za Ocalonego) | wspólna stawka |
| Na co | Koperty, boosty, Upust, Tłum, Haki, Kat do wynajęcia, Maszyny Wyroku | Okup, Łaska, Sito, Chór, Alembik, Spowiednik, Maszyny Pokuty | każdy zakup |
| Ofiary | Zatwardziały (tylko Krew), Ciężki | Skruszony (tylko Dusze), Lekki | Zegarmistrz, Naznaczeni |

Każda Maszyna tier II+ kosztuje ok. 20% w drugiej walucie, Próba po połowie – żaden run nie jest czysto krwawy ani czysto duszny. **Waga** pokazuje tylko, jak demon widzi run (krwawy / 50/50 / duszny) i czym karmi Kajdany.

## 5. Maszyny, części, kryształy, schematy

- **12 Maszyn** w trzech rodzinach, 4 na rodzinę (tier I, II, II z Serią, III z Serią). Stoją swobodnie na posadzce (15 miejsc), **Gniazda** to licznik (4 na start), Maszyna zajmuje 1 / 2 / 4. Bez wytrzymałości; rozbiórka zwraca 50% części, niszczy kryształ.
- **Jedna część: Złom** (DECYZJE.md D14, D14c – Mechanizm usunięty, kryształy osobno). Złom ze Złomowiska, Kopert, Kowala, rozbiórki. Maszyny tier I kosztują tylko piasek; tier II–III waluta rodziny + ~20% drugiej + Złom. **Warsztat** (za kluczem) nie produkuje części – obniża koszt budowy Maszyn w piasku o 15% do końca życia (D14b).
- **Kryształy: Kwarc, Granat, Onyks, Opal** – jeden slot od tier II, efekt zależy od rodziny. Z Alembiku (sączenie Ocalonego ok. 3 min), Lady, Kopert i perka.
- **Schematy** na Stole kreślarskim: drzewko resetuje się co życie; tier I od razu, tier II+ za cel (tier II: 30 ofiar w rodzinie, tier III: 60 + Trofeum/Ocalony – D5b, weryfikacja w balansie) albo z oferty demona (5. minuta, potem co 10 min, 3 do wyboru; tier II z oferty darmowy, tier III płatny – D4). Koszt: waluta rodziny + piasek + Złom (+ kryształ dla lepszych). Schemat tylko odblokowuje – każda sztuka Maszyny jest płatna (D15).
- **Drzewko Maszyny** (osobny ekran): ulepszenia na to życie, 70 zębatek w 4 gałęziach, płatne **walutami** (DRIVE i FLOOR za Krew, SPRING i HOOK za Dusze; piasek tylko dopłata 15 s / 45 s na węzłach NOTABLE / KEYSTONE – D255, ceny ROBOCZE; start bez walut = naturalna blokada). **Czas** poza zabójstwami kupuje się też walutami (Lada: Fiolka Godziny, Knot Duszy, Godzina na Kredyt; Nadpłata Daniny; Hymn Chóru; karta Długa Noc; perk Blizn Klepsydra z Popiołu) – skończone wlewy z limitem na życie (D256). Cel: życie ≥ 10 min, wygrany run ok. 60 min (D258) – treść drzewka do przebudowy w kolejnych iteracjach.

## 6. Ofiary i Zsyp

Fale spadają przez Zsyp na 4 pierścienie w ścianie (2 ofiary co 15 s – wartości robocze). **Fale się nie kumulują (D204):** ofiary bez wolnego pierścienia przepadają od razu, nad Zsypem szary licznik `−N`; później w życiu fale mają więcej ofiar (+1 co 25 lat, maks. +3 – D226). **Pierścienie, Tłum i Sito kupuje się tylko w Ladzie Demona** (D207, D220), Maszyny ich nie dodają. **Tłum** (za Krew) daje więcej, słabszych; **Sito** (za Dusze) mniej, lepszych i więcej rzadkich. Nad ofiarą widać tylko **Krew i Dusze** (D206); `SIN MATCH` (dopasowanie grzechu) usunięty z gry. **Grzechy usunięte całkowicie; Ciężar (6) zostaje wewnętrznie** (wycena Krew/Dusze, wygląd, karty), bez nazwy na ekranie (D218, Q39). Rzadcy – **Niewinny** i pięciu **Szczególnych** (Zegarmistrz, Kowal, Lichwiarz, Hazardzista, Kapłan) – świecą na czerwono i decyduje o nich tylko gracz; zabici zostawiają specjalne Trofeum, ocaleni dają efekt w Chórze albo mocny wsad do Alembiku. **Naznaczeni** niosą Lata.

## 7. Ocaleni, pomocnicy, Zaplecze

Ocalony staje przy Maszynie z kartą **CHÓR** (pasywne Dusze) / **ALEMBIK** (kryształ) / **REKRUTUJ** (0:15 piasku, od razu wybór klasy). Pomocników można też **wynająć na Ladzie** (100, kolejny ×1,5); **bez limitu miejsc** – hamulcem cena najmu i utrzymanie, fizycznie ≤ liczba Maszyn (D242). **Kat** (Wyrok/Próba, bierze Ciężkich i Średnich, +15% Krwi) i **Spowiednik** (Pokuta/Próba, Lekcy i Średni, +10 pkt przeżycia; Kat +10 pkt śmierci – DECYZJE.md D16) stoją przy swojej Maszynie i gdy ta skończy pracę, **od razu biorą dowolną zwykłą ofiarę** (nie wybierają najlepszej – D205); Maszyna rusza ponownie bez przestoju. Rzadkich nigdy nie biorą.

**Zaplecze** (czas płynie): Chór, Alembik, Hakownia z Piecem (Trofea: powieś +5% Krwi / spal +0:10 w limicie zabójstw 15 s/min (D101); taca max 4), Złomowisko (do zbudowania), Warsztat (−15% piasku na budowę) i **Lombard Ciała** (od startu, bez Klucza – D249). **Klucz** z Karty Losu to jeden przedmiot z wyborem przy użyciu: otworzyć pomieszczenie **albo** +1 Gniazdo do końca życia (+1 rok tylko gdy gracz nie chce żadnego – D1). **Lombard Ciała** (D249): sprzedaż części ciała (Palec ×4, Ucho ×2, Oko ×2, Dłoń ×2, Noga ×2, Głowa ×1) za piasek w dowolnej kolejności; każda daje karę do końca życia; Głowa oddana jako ostatnia kończy życie (`body_gone`).

**Lada Demona** (czas leci – D237): kucie pierścieni, Tłum i Sito (D207, D220), Upust, Szał, Kwarc, Kat (Krew), **+1 SLOT** (miejsce na Maszynę za Krew, cena rosnąca, do 15 miejsc – D243); Okup, Łaska, Granat, Spowiednik (Dusze); Pieczęć, Zerwanie Kajdan, Ostatnia Szansa (Lata).

**Danina demona (D214, D225; liczby ROBOCZE zatwierdzone przez autora):** piasek leci cały czas (D213), a co 90 s (−5 s co 10 lat, min 60 s) demon żąda Krwi **albo** Dusz – zapowiedź 30 s wcześniej (`TRIBUTE IN 0:30`, stały licznik nadchodzącej Daniny – D246), 15 s na zapłatę (`PAY · n`, dostępne nad każdym panelem, który nie pauzuje); kwota = 30 s bieżącego dochodu (min 25 Krwi / 15 Dusz; Dusze = 0,6 × Krew); spłata daje +2 lata i poprawia nastrój demona, brak spłaty odbiera 0:20 piasku (druga z rzędu 0:40) i pogarsza nastrój.

## 8. Koperty i Karty Losu

Pięć Kopert: **Szara** (tania, Złom i drobiazgi), **Czerwona** (krwawa, wzmocnienia Wyroku i Pakty), **Popielata** (za Dusze, wybór 1 z 3, Łaski do końca życia z jawnymi klauzulami), **Czarna** (za 2:00 piasku, jedna karta w ciemno, 45% zła, tylko tu Klucz, Lata, Onyks, Opal) i **Drobny Druk** (demon sam podsuwa: dobra karta odkryta + zła zakryta z pieczęciami, SIGN albo REFUSE). Ok. 70 kart w 11 rodzajach (D107). Zawartości i szans nie pokazujemy **nigdy** – Koperta to tylko cena, kolor i nazwa, a Drobny Druk nie zdradza rodzaju klątwy (D106); złe karty bolą krótko. **Ręka** (2 sloty, max 3 z perkiem Deeper Pockets – D18) na Ofiary i Pakty, klik = zagranie.

## 9. Lata i koniec gry

Lata zerują się co życie. Płyną z Daniny (+2 za spłaconą; z samego upływu czasu już nie – D227), z Naznaczonych (zabij +1 od razu; ocal w Próbie albo w Pokucie +1 co 30 s × 3 – D140, D144, D146), Daniny, Krwawej Godziny, kart (Lat za części ciała już nie ma – D249); Zegarmistrz w Chórze i Klepsydra Naznaczonego lat nie dają (D23, D140). Lata też **kupują**: Ostatnią Szansę (12), Pieczęć (5 – D24), Zerwanie Kajdan (12), reroll oferty (3). Na 20/40/55/70/80/90% Progu (6 etapów, po 1 Kajdanach – D244) demon zakłada **Kajdany** – wybór 1 z 3 kart dobranych do profilu runu. Przy 100% – **Scena Demona** (−10% Progu, Ostatnie Kajdany bez wyboru), przy drugim 100% – koniec gry: krótka scenka (demon zdenerwowany) → ekran `NEW CIRCLE UNLOCKED` → menu (D11) i następny **Krąg** (7 Kręgów, Próg 100 → 250). Od Kręgu V gracz wybiera jeden aktywny Pakt (albo `NO PACT`) na osobnym ekranie na początku gry, przed wyborem postaci – wybór obowiązuje całą grę na tym Kręgu (`ScreenPactChoice`, D13/D13b, `mechaniki/16`). Gdy piasek spadnie do 0: najpierw Ostatnia Szansa, jeśli jej nie ma – Scena Demona, potem śmierć (D25).

## 10. Między życiami

**Podsumowanie** (skąd Blizny) → **Drzewo Blizn**: 34 perki w 6 gałęziach (Klepsydra, Maszyny, Kreślarz, Ofiary, Pomocnicy, Hazard) + 6 zbiegów + 3 Pakty z ceną + Druga Szansa (po D2/D17 cztery wolne węzły wypełnia projektant perków od razu w danych – D17b, patrz `perki/01`). Każdy perk +1 do ceny kolejnych (D226: cena `(base_cost + n) × 1,03^n`, całe drzewo ok. 30 dobrych żyć; kolejna Maszyna tego samego tieru ×1,3); reset całego drzewa darmowy. Perk kupuje się **przytrzymaniem 0,6 s**, cena jest tylko w tooltipie; bez minimapy i licznika `PERKS n / 34`, połączenia to korytarze krwi (D209, D210). Perki nigdy nie dają schematów na start – tylko ułatwienia.

**Postacie**: pierwsze życia zawsze Skazańcem; potem ekran wyboru (Rzeźnik, Pokutnik, Hazardzista, Zegarmistrz – każdy 1 plus i 1 minus, inna Maszyna startowa; Zegarmistrz: Skrzynia Kluczy + Kat na start – D22b, minus: utrzymanie jego Kata ×3 – D158; Pokutnik i Zegarmistrz odblokowuje też liczba żyć 6 / 12 – D159), odblokowywane liczbą żyć lub celami.

## 11. Ekrany

Piwnica (główny, v4 z Zsypem; pole do samego dołu, timer fali nad Zsypem, Ręka po lewej, dymek demona z małą ikoną na środku dołu tylko gdy demon mówi – D212, D216; wejście na Zaplecze drzwiami w prawej ścianie i `Tab`) · Budowa · Stół kreślarski · Maszyna (drzewko) · Otwieranie Koperty · Lada Demona · Zaplecze (mapa) · Chór · Alembik · Hakownia i Piec · Kaplica · Wybór Kajdan · Podsumowanie życia · Drzewo Blizn · Wybór Paktu (od Kręgu V, przed postacią – D13) · Wybór postaci · Odblokowanie postaci · Menu (`CONTINUE` ze stanem zapisu / `NEW LIFE` / `SCAR TREE` / `SETTINGS` / `QUIT`, bez PEGI i buildu – D211, D233) / Ustawienia (zakładki, w tym Credits) / Intro / Pauza. Wycofane: Hazard, Zabić czy ocalić.

## 12. Samouczek

Prowadzi głos demona w **modalnym oknie** (D250): ekran ciemnieje, jeden obiekt w czerwonej ramce, kilka kroków klikanych DALEJ, piasek stoi; każda kwestia pada raz na całą grę (INTRO, wejście do pomieszczeń, pierwsze zdobycie rzeczy, rodzaje Kart Losu), a drobne reakcje zostają dymkami. Teksty tylko po polsku, robocze. Pierwsze życie jest krótkie i uczy pętli: fala → Maszyna → łup → śmierć → Blizny → perk. Kolejne „pierwsze razy” (Ocalony, Trofeum, Koperta, Lada, Zaplecze, Schematy, Kajdany, postać) odsłaniają grę warstwa po warstwie. Szczegóły: `mechaniki/14_samouczki.md`.

## 13. Zespół i proces

Zespół agentów: **kustosz, mechanik, projektant perków, grafik, animator, recenzent, analityk** (+ badacz, promotor). Analityk jest szczególnie ważny: symuluje całą grę na prawdziwej logice Godota bez ekranu, nigdy nie zmienia danych, i **po każdym kamieniu milowym przepisuje/rozszerza swój silnik symulacji o nowe elementy**. Plan: `kamienie_milowe/`.

## 14. Co jest poza MVP

Legendarne Maszyny, Serce Demona, Lakowa i Cudza Koperta, Kuźnia i Kostnica, Dyby (drugie miejsce przy Maszynie), wymiana Krew ↔ Dusze, strefy Wagi zmieniające zasady, Gra z Demonem, scena finału na cały ekran, perki z latami, perki postaci, dalsze etapy automatyzacji.
