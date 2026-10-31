# Piwnica – ekran główny

_28.10.2026 · Full HD 1920×1080 · makieta: `ScreenCellarChute.html`_

Piwnica to ekran, na którym gracz spędza całe życie. Czas płynie tu bez przerwy. Zatrzymuje się tylko na ekranach decyzji, np. przy budowie, otwieraniu Koperty albo na Ladzie Demona.

Liczby i pozycje w px są z makiety. Zasady gry (fale, ceny, karty) są w dokumentach od Kolejki ofiar i od Kopert, tutaj tylko odwołania.

---

## 1. Układ w skrócie

| Strefa | Gdzie | Co w niej jest |
| --- | --- | --- |
| Rama | Wokół pola gry (1512×1056) | Rury, żarówki, tablica stanu u góry |
| Ściana | Góra pola gry, ok. 180 px wysokości | Zsyp, pasek fali, pierścienie, ofiary przy pierścieniach |
| Posadzka | Środek pola gry | Maszyny na siatce, plamy krwi, pomocnicy |
| Dolny pasek | Dół pola gry | Przycisk Ręki; demon tylko przy dialogu albo ofercie |
| Prawy panel | 372 px po prawej | Klepsydra, waluty, zasoby, Waga, zakładki sklepu |

Zasada: **wszystko, co przychodzi z zewnątrz, wchodzi przez ścianę** (ofiary Zsypem). Posadzka należy do gracza.

---

## 2. Rama i tablica

- Rama `panel` z rurami `flesh-dark` i żarówkami `bone`. W alarmie klepsydry (poniżej 30 s) ramka i żarówki zmieniają się na `alarm`.
- **Tablica u góry** pokazuje nastrój demona, np. `HUNGRY · BLOOD ×1.2` (Silkscreen 32). W alarmie: `LAST GRAINS`.
- Tablica to jedyne stałe miejsce, gdzie widać demona na ekranie, i to tylko jako napis. Sam demon nie stoi na ekranie (sekcja 5).

---

## 3. Ściana z Zsypem

Ceglana ściana biegnie przez całą szerokość pola gry. U dołu ma listwę i cień, żeby było widać, gdzie zaczyna się posadzka.

### Zsyp
- Lewy koniec ściany. Żelazny okap z nitami, w środku ciemny otwór i zjeżdżalnia z listew, a na dole blacha wysunięta na posadzkę ze śladem krwi.
- **Pasek fali** nad Zsypem: `NEXT WAVE 0:06` i pasek `flesh`. Kiedy fala spada, napis zmienia się na `FALLING +n`.
- **Pełny Zsyp:** gdy brak wolnych pierścieni, w rynnie widać nogi czekającej ofiary, a pasek fali stoi.
- Spadająca ofiara: krótkie kreski ruchu nad głową, ląduje na blasze i idzie do wolnego pierścienia.
- Zsyp jest klikalny: tooltip z czasem do fali, wielkością fali i ulepszeniami.

### Pierścienie
- Na start 4 pierścienie w ścianie, w odstępach co 140 px. Pod każdym stoi jedna ofiara.
- Nad ofiarą jest plakietka wyceny (Krew za śmierć, Dusze za ocalenie). Niewinny ma ramkę `bone`, Szczególny `flesh`, a ofiara z karty (np. Wicked) `alarm`.
- Wolny pierścień wisi pusty, pod nim napis `FREE`. Limit widać bez licznika.
- Za pierścieniami są puste mocowania kolejnych miejsc z ceną ulepszenia: `RING 60`, `RING 120` (Krew).
- Klik w ofiarę: tooltip z wyceną i grzechem. Klik w ofiarę, potem w Maszynę: ofiara idzie do Maszyny.

---

## 4. Posadzka i Maszyny

- Kafle w rzucie 3/4 i rynny z krwią (piksel grafiki ×3).
- Maszyny stoją na siatce: kolumny co 160 px, rzędy co 180 px, pierwszy rząd pod ofiarami. Mieści się 15 Maszyn (3 rzędy po 5).
- Nad Maszyną: pasek cyklu, łup z ikoną, dymek `PULL!`, gdy czeka na ofiarę. Pomocnik stoi obok, kryształ widać na bryle.
- Ruch tylko przy pracy. Pusta Maszyna stoi nieruchomo.
- Plamy krwi zostają na posadzce. Tryb bez krwi je ukrywa.
- Pas nad dolnym paskiem (ok. 80 px) zostaje wolny, żeby dymek i Ręka nie zasłaniały Maszyn.

---

## 5. Demon: tylko dialog i oferty

**Demon nie stoi na ekranie przez cały czas.** Pojawia się na dolnym pasku tylko wtedy, gdy ma coś do powiedzenia albo coś do zaproponowania, i znika, gdy to się skończy.

### Kiedy się pojawia
| Okazja | Co widać | Jak długo |
| --- | --- | --- |
| **Dialog** | Mały awatar (84×84, demon ×3) i dymek w jednej linii obok | ok. 4–6 s, potem znika; klik w dymek zamyka od razu |
| **Oferta** | Awatar, dymek z zachętą i obok przycisk oferty, np. `FINE PRINT` z paskiem czasu | Tyle, ile trwa oferta (Drobny Druk: 0:20). Gdy minie albo gracz ją otworzy, demon znika |
| **Oferta schematu** (Schematy, wariant B) | Tak samo jak Drobny Druk: awatar, dymek i przycisk na dolnym pasku. Klik w przycisk otwiera cały ekran z wyborem 1 z 3 schematów | Tyle, ile trwa oferta |

### Kiedy demon mówi
Demon mówi tylko wtedy, gdy dzieje się coś nowego albo ważnego:

- **Samouczek** – pierwszy raz, gdy pojawia się nowa rzecz (pierwsza fala z Zsypu, pierwsza Maszyna, pierwsza karta w Ręce, pierwsza Koperta, pierwszy Ocalały itd.). Każda kwestia samouczka pada raz na całą grę.
- **Nowe Kajdany** – gdy demon zakłada Kajdany, mówi, co właśnie zabrał.
- **Koniec czasu** – przy wejściu w alarm klepsydry (poniżej 30 s) i przy śmierci.
- **Rzadko: komentarz do runu** – o tym, w którą stronę gracz idzie według Wagi, np. przy krwawej strefie „Widzę krwawą jatkę”, przy dusznej coś o miłosierdziu, przy 50/50 o niezdecydowaniu. Najwyżej raz na kilka minut.

Poza tym demon milczy. Zwykłe zdarzenia (zabójstwo, zakup, zagrana karta) nie mają kwestii.

### Czego demon nie robi
- Nie wisi w rogu ekranu jako stały portret.
- Nie jest skrótem do Lady. **Lada Demona** otwiera się zakładką `DEMON` w prawym panelu (przycisk `GO TO THE COUNTER`).
- Nie zasłania posadzki: dymek ma jedną linię, najwyżej dwie. Dłuższe kwestie zostają na ekranach decyzji.

### Wygląd
- Kolejność na dolnym pasku od lewej: `HAND`, awatar, dymek (do 700 px), przycisk oferty.
- Awatar w ramce `scab` (rzecz trwała), dymek `bone` z tekstem `void`, nagłówek `THE DEMON` w `blood`.
- Pojawienie się: awatar wsuwa się od dołu w 3 klatkach, dymek wyskakuje od razu. Znikanie odwrotnie.
- Kiedy demona nie ma, na dolnym pasku zostaje tylko przycisk Ręki.
- Gdy w kolejce czeka kilka kwestii, oferta ma pierwszeństwo przed dialogiem. Dwóch ofert naraz nie ma.

---

## 6. Ręka

- Przycisk `HAND 2/2` w lewym dolnym rogu. Licznik: karty / sloty.
- Klik otwiera okno nad przyciskiem: karty HD 240×344, 2 sloty na start, kolejne sloty zablokowane perkiem (`+1 SLOT · SCAR TREE PERK`).
- **Klik w kartę od razu ją zagrywa.** Nie ma wyboru celu. Pod kartą pod kursorem jest `CLICK · PLAY NOW`, pod pozostałymi podpis, gdzie zadziała efekt (np. `GOES TO · THE CHUTE`, `SIGNED WITH · THE DEMON`).
- Po zagraniu okno się zamyka, nad przyciskiem jest toast `NAZWA KARTY · PLAYED`, a efekt widać od razu:
  - **Przyzwanie** – następna ofiara spada przez Zsyp z plakietką `alarm` (np. `20 · WICKED`).
  - **Pakt** – zmiana od razu (np. `+2:00` przy klepsydrze) i żeton w panelu pod klepsydrą (np. `DEMON'S LOAN −2:30 IN 2:59`).
- Esc albo klik poza oknem zamyka Rękę bez zagrania.

### Pełna Ręka
Dzieje się na stole otwierania Koperty, nie w Piwnicy:

1. Gracz klika `TAKE`, a wśród kart jest karta na Rękę, choć Ręka jest pełna.
2. Nad stołem wysuwa się rząd: karty z Ręki i nowa karta obok nich, nowa z plakietką `NEW`. Nagłówek: `HAND IS FULL · PICK ONE TO DISCARD`.
3. Klik w kartę: ta karta płonie (ten sam efekt co niewybrane karty w Popielatej), reszta trafia do Ręki. Bez zwrotu i bez cofania.
4. Gdy z jednej Koperty wypadną dwie karty na Rękę, a miejsca nie ma, wybór powtarza się dla każdej po kolei.
5. Piasek dalej stoi, bo to wciąż ekran otwierania (pauza decyzyjna).

---

## 7. Prawy panel (bez zmian)

Od góry: klepsydra z timerem 64 px i tempem piasku, pasek `KILLS`, żetony efektów (Pakty, długi, Łaski), dwa kafle walut (Krew z Passą, Dusze z Celą), siatka zasobów 3×2, Waga (`THE SCALES`), zakładki `MACHINES · CRYSTALS · HELPERS · ENVELOPES · ROOMS · DEMON` i lista zakładki.

---

## 8. Do zrobienia i do decyzji

### Ustalone (28.10.2026)
- [x] Nowe sprite'y ofiar (z „Kolejki ofiar”) zastępują stare sylwetki.
- [x] Karty przyzwania zagrywa się na Zsyp. Call the Wicked / Innocent: „następna ofiara z Zsypu jest…”. Shuffle the Line: ofiary przy pierścieniach wracają do Zsypu i od razu spada nowa fala.
- [x] Demon mówi tylko przy nowościach (samouczek), nowych Kajdanach, końcu czasu i rzadko o kierunku runu (sekcja 5).
- [x] Oferta schematu wygląda jak Drobny Druk na dolnym pasku; klik otwiera cały ekran wyboru.
- [x] **Pełna Ręka:** rozstrzyga się na stole otwierania Koperty, przy `TAKE` (sekcja 6).

### Otwarte
- [ ] Rysunek momentu „Ręka pełna” na ekranie Otwieranie Koperty.


---

## Dopisek z rozmowy (tury 1–3 i 11): kontekst makiety i decyzje po drodze

- Wyjściowe założenia makiety `ScreenCellarChute.html` (Piwnica v4): stara kolejka przy drzwiach zniknęła; na lewym końcu ściany Zsyp z tabliczką `NEXT WAVE 0:06`; 4 pierścienie (3 ofiary z wyceną, czwarty `FREE`); dwa puste mocowania `RING 60` / `RING 120` Krwi; Maszyny przesunięte o rząd niżej.
- Trzy warianty miejsca demona przedstawione autorowi: A – okno w ścianie w prawym górnym rogu (propozycja Claude), B – za Ladą w prawym dolnym rogu, C – demon w lewym górnym rogu, Zsyp po prawej. **Decyzja autora:** demon na dole ekranu jako mały awatar z napisem obok; jeśli są Koperty od niego, przycisk ma być tam na dole – nie zajmuje ekranu.
- Pierwotny pomysł Ręki (tryb celowania: karta `HELD`, dither reszty ekranu, `PLAY HERE` na Zsypie, strzałka do celu, anulowanie PPM/Esc) został odrzucony. **Decyzja autora:** użycie karty jest automatyczne po kliknięciu przy otwartej Ręce – gracz już wie, co robi.
- Po wgraniu do systemu designu (tura 11) Piwnica v4 została dołożona do Piwnicy v3 z innej rozmowy (Ocalony przy Maszynie z kartą Chór / Alembik / Rekrutuj, Trofeum nad Maszyną, nowe sprite'y ofiar; rzadki Lichwiarz z czerwoną poświatą). Demon na dolnym pasku tylko przy dialogu i ofercie, z przyciskiem `FINE PRINT`; na Ladzie i Zapleczu znika z paska; klik w niego dalej otwiera Ladę. W makiecie Ręka jest klikalna (klik zagrywa od razu; uproszczenie: każda karta pokazuje naraz oba efekty – Wicked w Zsypie i `+2:00` z Paktu). Maszyny, Ocalony i Trofeum przesunięte pod ścianę. W sekcji **Ekrany** opis Piwnicy przepisany pod v4 z dwoma zrzutami (zwykły ekran i otwarta Ręka); w spisie ekranów Piwnica ma stan „v4 z Zsypem”.
