# 10 · Koperty i Karty Losu

**Stan na:** 29.10.2026 · **Kanon:** `../DECYZJE.md` E1–E7, Z4, P2, P4, C1, L4, W2, D1, D2, D8a–k, D14, D14c, D18, sekcja 3 („Koperty”, „Klucz”, „Nawrócenie”, „Ręka”)
**Źródła:** Koperty v2 (28.10) §1–§12; Piwnica v4 §5–§6, §8; Kolejka v3 §2, §5, §8; Krew i Dusze v3 4.1; Lata v3 3.5, 5.4; Perki §4 (gałąź Hazard).
**Liczby robocze**, `data/envelopes/*.tres`, `data/fate_cards/*.tres`. Katalog niżej uwzględnia przemianowania pod Chór (E3 nakazuje katalog „wg mechaniki/koperty_i_karty.md” – ten plik, obecnie `mechaniki/10_koperty_i_karty.md`).

---

## 1. Idea w jednym akapicie

Demon nie sprzedaje talii, tylko **zapieczętowane Koperty** z **Kartami Losu**. Pięć rodzajów: **Szara** (tania, drobiazgi, Złom), **Czerwona** (ścieżka Krwi, wzmocnienia Wyroku, krwawe Pakty), **Popielata** (Dusze, jedna **Łaska** do końca życia, wybór 1 z 3, jawne **klauzule**), **Czarna** (sam piasek, 1 karta w ciemno, 45% zła, tylko tu Klucz, Lata, Onyks, Opal) i **Drobny Druk** (demon podsuwa sam w 5:00 i co 10:00: dobra karta odkryta + zła zakryta z 1–3 pieczęciami, `SIGN` albo `REFUSE`). Gracz nie zna szans ani zawartości przed odsłonięciem; rzadkość (1–7) widać po odwróceniu. Złe karty bolą krótko (jednorazowo albo do 1:00), nigdy do końca życia, i nigdy nie zabijają (zostaje 0:05). **Ręka** ma 2 sloty (max 3 z perkiem Deeper Pockets – D18), trafiają na nią tylko karty Ofiary i Pakty; klik w kartę = zagranie od razu. Katalog MVP: **48 kart** (36 dobrych, 12 złych).

---

## 2. Zasady szczegółowe

### 2.1 Zasady ogólne (E1, E2)

| Zasada | Ustalenie |
| --- | --- |
| Gdzie | zakładka `ENVELOPES` w prawym panelu; Drobny Druk od demona na dolnym pasku |
| Zakup | klik = zakup; widać tylko cenę; **szans i zawartości nie pokazujemy** |
| Cena | czas + jedna waluta (Czarna: sam czas); liczby kończą się na 0/5; kolejna tego samego rodzaju droższa; reset co życie |
| Otwieranie | pauza `envelope`; wszystkie karty ten sam rewers; rzadkość po odsłonięciu |
| Kiedy działa | `instant` – po `TAKE`; `hand` – gracz zagrywa; `life` – do końca życia (tylko Łaski) |
| Złe karty | jednorazowe albo ≤ 1:00; nigdy do końca życia; nie zabijają (`curse_floor_s` 5) |
| Ręka | 2 sloty; max 3 (Deeper Pockets – perk Hazardu II, +1 slot; D18). Tylko Ofiary i Pakty (D8i) |
| Waluta z kart | wpada do puli; nie wpływa na Wagę |
| Kajdany | nigdy z Kopert |
| Bez gwarancji | brak licznika pecha (`pity_counter` usunięty) |

### 2.2 Wzmocnienia i przekleństwa na czas (E6)

- Żeton pod klepsydrą: ikona + licznik czasu (`0:20`) albo użyć (`3×`); dobre ramka `bone`, złe `alarm`.
- Ta sama karta drugi raz: **odświeża** licznik (nie sumuje). Różne efekty **dodają się** (+20% i +25% = +45%), nie mnożą.
- Licznik czasu płynie z czasem gry; stoi w pauzie.
- „Następne N” liczy tylko pasujące zdarzenia.

### 2.3 Rodzaje Kopert (E1)

| Koperta | Kod | Skąd | Cena (1.) | Wzrost | Karty | Jak się otwiera | Złe karty |
| --- | --- | --- | --- | --- | --- | --- | --- |
| Szara | `grey` | sklep | 25 Krwi + 0:05 | ×1,25 | 3 | wszystkie trzy | 10% na kartę, rz. 1–3 |
| Czerwona | `red` | sklep | 60 Krwi + 0:10 | ×1,25 | 3 | wszystkie trzy | 20% na kartę, max 1 |
| Popielata | `ash` | sklep | 120 Dusz + 0:10 | ×1,5 | 3 | gracz bierze 1 z 3 | jawne klauzule (~30% kart) |
| Czarna | `black` | sklep | 2:00 piasku | +0:30 | 1 | w ciemno | 45% |
| Drobny Druk | `fine_print` | demon, 5:00 i co 10:00 | darmowa | – | 2 | obie albo żadna | zawsze 1, zakryta |

Ceny kolejnych zakupów (zaokr. do 5, Dusze do 10): Szara 25/30/40/50/60; Czerwona 60/75/95/120/150; Popielata 120/180/270/400/600; Czarna 2:00/2:30/3:00/3:30/4:00. Czas w cenie (0:05/0:10) stały. Perk Cheap Envelopes −10% Krwi (Szara, Czerwona). Lichwa (karta) +50% następnej; Lichwa (Kajdany) / Demon Pamięta +25%. Talia (Trofeum Hazardzisty) → darmowa Koperta. Pact of the Flock: Koperty +25% Krwi.

Rzadkość (ukryta): Szara 1: 60 / 2: 30 / 3: 9 / 4: 1%; Czerwona 1: 20 / 2: 35 / 3: 30 / 4: 12 / 5: 3%; Popielata 3: 50 / 4: 40 / 5: 10%; Czarna 45% zła (rz. 5–6) / 45% mocna (5–6) / 10% Demoniczna (7); Drobny Druk: dobra rz. 3–5, zła 1 pieczęć = rz. 2–3, 2 = rz. 4, 3 = rz. 5; każdy etap Niepokoju demona +15 pp szansy na 3 pieczęcie.

### 2.4 Popielata – klauzule

- ~30% kart ma klauzulę wypisaną na dole; karta daje **podwójny efekt** (Ciepły Chór (WARM CHOIR) +2, Quiet Sand −4%).
- Klauzula = jednorazowa/krótka kara płacona od razu po wyborze: Haste, Hardened Hearts, Snuffed Candle, Clotting.
- Liczy się do limitu 2 szt.; podwójny Cichy Piasek (−4%) wyczerpuje od razu własny limit Cichego Piasku.
- Każdą Łaskę można mieć **max 2 razy** w życiu (D8b); Łaska z 2 szt. nie wypada. Cichy Piasek ma **własny limit −4%** (2 Łaski), niezależny od limitu Okupu −15% (D8c).

### 2.5 Drobny Druk (E1)

- `life_time_s` 5:00, potem co 10:00 od startu życia (15:00, 25:00… – D8g). Oferta schematu w tej samej minucie ma pierwszeństwo (DD +0:30).
- Dolny pasek: awatar + kwestia + przycisk `FINE PRINT` z paskiem **0:20**; niekliknięty → przepada.
- Ekran (pauza): dobra odkryta (rz. 3–5), zła zakryta z 1–3 pieczęciami; `SIGN` (obie) / `REFUSE` (żadna).

### 2.6 Ręka (E4)

- `HAND 1/2` lewy dolny róg; klik otwiera okno nad przyciskiem (karty 240×344, ×2).
- **Klik w kartę = zagranie od razu** (bez celu): pod kursorem `CLICK · PLAY NOW`, pod resztą `GOES TO · THE CHUTE` / `SIGNED WITH · THE DEMON`. Toast `NAME · PLAYED`.
- Przyzwania działają na Zsyp (`05` 2.9); Pakty od razu + żeton.
- Esc / klik poza oknem zamyka bez zagrania. Ręka znika po śmierci.
- **Pełna Ręka** rozstrzyga się na stole Koperty przy `TAKE`: rząd kart z Ręki + nowa (`NEW`), `HAND IS FULL · PICK ONE TO DISCARD`, klik = ta płonie, bez zwrotu; przy dwóch nowych – dwa razy; piasek stoi.

### 2.7 Przebieg otwierania (Koperty §8)

1. Zakup (klik; bez potwierdzenia). 2. Stół nad Piwnicą, `TIME PAUSED`, demon komentuje rodzaj. 3. Klik w Kopertę: pieczęć pęka, karty rewersem w rzędzie. 4. Klik w kartę / `REVEAL ALL`; efekt rzadkości: 1–3 zwykłe; 4 błysk ramki; 5 rozbłysk `blood` + iskry; 6 pulsująca `alarm`, iskry, wstrząs 2 px; 7 holo zostaje; zła: ramka `alarm`, drganie, zgrzyt. 5. Popielata: wybór 1, dwie płoną. 6. Drobny Druk: `SIGN`/`REFUSE`. 7. `REROLL` (perk Free Reroll, raz na życie, przed zamknięciem) losuje całą zawartość od nowa. 8. `TAKE`: natychmiastowe działają, karty na Rękę → `HAND`, Łaski → ikony pod klepsydrą; przy pełnej Ręce – 2.6.

### 2.8 Rodzaje kart (E3)

| Rodzaj | Kod | Kiedy | Co robi |
| --- | --- | --- | --- |
| Czas | `time` | instant | +piasek, zatrzymanie |
| Części | `parts` | instant | Złom (jedyna część, D14) |
| Kryształ | `crystal` | instant | 4 kryształy |
| Waluta | `currency` | instant | +Krew / +Dusze |
| Wzmocnienie | `boon` | instant, na chwilę | krótki efekt |
| Łaska | `blessing` | life | trwały plus (tylko Popielata) |
| Ofiara | `summon` | hand | zmiana Zsypu |
| Pakt | `pact` | hand | daje, potem krótko zabiera |
| Klucz | `key` | instant | +1 klucz; przy użyciu gracz wybiera: pomieszczenie albo +1 Gniazdo (+1 rok tylko gdy nie chce żadnego – D1, `08` §2.3) |
| Lata | `years` | instant | ±Lata |
| Przekleństwo | `curse` | instant / na chwilę | strata |

### 2.9 Katalog – 36 dobrych kart

Skróty: Sz Szara · Cz Czerwona · Po Popielata · Ca Czarna · DD Drobny Druk. Timing: I = instant, H = hand, L = life.

| # | PL | EN | Rodzaj | Rz. | Efekt (po przemianowaniach pod Chór/Zsyp) | Koperty | Timing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1 | Ziarenka | A FEW GRAINS | time | 1 | +0:10 | Sz | I |
| 2 | Garść Piasku | HANDFUL OF SAND | time | 2 | +0:30 | Sz, Cz, DD | I |
| 3 | Pożyczona Godzina | BORROWED HOUR | time | 5 | +3:00 | Ca | I |
| 4 | Zatrzymana Klepsydra | STILLED GLASS | time | 6 | piasek stoi 0:45 (Maszyny pracują) | Ca | I |
| 5 | Złom | SCRAP | parts | 1 | +3 Złomu | Sz | I |
| 6 | Kupka Złomu | SCRAP HEAP | parts | 2 | +6 Złomu | Sz, DD | I |
| 7 | Garść Złomu (d. Mechanizm) | SCRAP HANDFUL | parts | 3 | +4 Złomu (D14) | Sz, Cz, DD | I |
| 8 | Skrzynia Złomu (d. Skrzynia Mechanika) | SCRAP CRATE | parts | 4 | +12 Złomu (D14) | Cz | I |
| 9 | Kwarc | QUARTZ | crystal | 3 | +1 Kwarc | Sz (rzadko), Po | I |
| 10 | Granat | GARNET | crystal | 4 | +1 Granat | Cz, Po, DD | I |
| 11 | Onyks | ONYX | crystal | 5 | +1 Onyks | Ca | I |
| 12 | Opal | OPAL | crystal | 6 | +1 Opal | Ca | I |
| 13 | Krwawy Zastrzyk | BLOOD RUSH | currency | 2 | +40 Krwi | Cz | I |
| 14 | Dziesięcina | TITHE | currency | 3 | +60 Dusz | Po, DD | I |
| 15 | Naoliwione Tryby | OILED GEARS | boon | 2 | wszystkie Maszyny +20% szybciej, 0:20 | Sz | I |
| 16 | Pełna Garść | FULL HANDS | boon | 2 | następne 5 łupów +25% | Sz | I |
| 17 | Łut Szczęścia | STROKE OF LUCK | boon | 3 | następna Próba +20 pkt (zapis o zakładzie usunięty – D2) | Sz, DD | I |
| 18 | Rzeźnicki Hak | BUTCHER'S HOOK | boon | 3 | następne 5 zabójstw w Wyrokach +50% Krwi | Cz, DD | I |
| 19 | Ostrzałka | WHETSTONE | boon | 3 | Wyroki +25% szybciej, 0:30 | Cz | I |
| 20 | Gorąca Passa | HOT STREAK | boon | 4 | Passa nie wygasa, 0:30 | Cz | I |
| 21 | Cichy Piasek | QUIET SAND | blessing | 3 | Klepsydra −2% (własny limit −4%, niezależny od Okupu – D8c) | Po | L |
| 22 | Szczerość | CANDOUR | blessing | 3 | **koszt rekrutacji −20%** (dawniej Nawrócenie) | Po | L |
| 23 | Ciepły Chór | WARM CHOIR | blessing | 4 | **+1 miejsce w Chórze** (dawniej Ciepła Cela), nie podnosi ceny kolejnych | Po | L |
| 24 | Łaska Prób | MERCY OF TRIALS | blessing | 4 | wszystkie Próby +5 pkt (cap 95%) | Po | L |
| 25 | Żałobny Welon | MOURNING VEIL | blessing | 4 | Dusze z Maszyn Pokuty +10% (Próby i Chór bez zmian) | Po | L |
| 26 | Odkupienie | ATONEMENT | blessing | 5 | każdy Ocalony +0:03 piasku | Po | L |
| 27 | Przetasuj Kolejkę | SHUFFLE THE LINE | summon | 2 | ofiary przy pierścieniach wracają do Zsypu, od razu spada nowa fala | Sz | H |
| 28 | Wezwij Ciężkiego | CALL THE WICKED | summon | 3 | następna ofiara z Zsypu: Ciężka, wycena ×1,5 | Cz | H |
| 29 | Wezwij Niewinnego | CALL THE INNOCENT | summon | 4 | następna ofiara z Zsypu: Niewinny | Po | H |
| 30 | Dwie Strony Monety | TWO-FACED COIN | pact | 4 | następne 3 Próby: łup ×2 (×4 łącznie z mnożnikiem Próby) ; szansa dokładnie 50% (pomocnik, kryształy, Łaski nie działają) | Cz | H |
| 31 | Ostatnia Próba | LAST TRIAL | pact | 5 | następna Próba daje ×3 Krwi; kończy się śmiercią, bez Ocalonego | Cz | H |
| 32 | Krwawy Weksel | BLOOD BOND | pact | 5 | +120 Krwi; przez 0:45 Maszyny Pokuty stoją | Cz, Ca | H |
| 33 | Pożyczka u Demona | DEMON'S LOAN | pact | 5 | +2:00 teraz; po 3:00 demon zabiera 2:30 (floor 0:05); licznik pod klepsydrą | Ca | H |
| 34 | Klucz | THE KEY | key | 7 | **+1 klucz** (`KEYS +1`). Opis na karcie: `KEY · OPEN A ROOM OR +1 SLOT`. Użycie z panelu/mapy: otwórz Warsztat/Kaplicę **albo** +1 Gniazdo do końca życia; `+1 YEAR` tylko jako trzecia opcja, gdy gracz nie chce żadnego (D1). Karta nigdy nie zamienia się sama w `+1 YEAR` | Ca | I |
| 35 | Odzyskany Rok | YEAR RECLAIMED | years | 5 | +2 Lata | Ca | I |
| 36 | Zwrócona Dekada | DECADE RETURNED | years | 7 | +10 Lat | Ca | I |

### 2.10 Katalog – 12 złych kart

| # | PL | EN | Rodzaj | Rz. | Efekt | Koperty | Timing |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 37 | Sypki Piasek | LOOSE SAND | curse | 1 | −0:10 | Sz, DD | I |
| 38 | Zacięcie | JAMMED | curse | 2 | losowa pracująca Maszyna stoi 0:20 | Sz, Cz, DD | I |
| 39 | Lichwa | USURY | curse | 3 | następna Koperta +50% ceny | Sz, DD | I |
| 40 | Pośpiech | HASTE | curse | 3 | Klepsydra 2× szybciej, 0:15 | Cz, Po (klauzula), DD | I |
| 41 | Zatwardziałość | HARDENED HEARTS | curse | 3 | następne 3 Próby −20 pkt | Cz, Po (klauzula) | I |
| 42 | Zgaszona Świeca | SNUFFED CANDLE | curse | 4 | **jeden zwykły Ocalony ucieka z Chóru** (dawniej z Celi); brak członków → zamienia się w Sypki Piasek (ROBOCZE) | Cz, Po (klauzula), DD | I |
| 43 | Krzepnięcie | CLOTTING | curse | 4 | Passa spada do 0 | Po (klauzula), DD | I |
| 44 | Kruchy Kryształ | BRITTLE CRYSTAL | curse | 5 | następny kryształ włożony do Maszyny pęka | Ca, DD | I |
| 45 | Głód Demona | DEMON'S HUNGER | curse | 5 | −1:00 (floor 0:05) | Ca, DD | I |
| 46 | Utracony Rok | LOST YEAR | curse | 5 | −3 Lata (nie obniża `years_peak`) | Ca | I |
| 47 | Rozbiórka | TORN DOWN | curse | 6 | **najsłabsza** Maszyna tier II+ (najniższy tier, potem najtańsza; remis → najstarsza – D8e) rozebrana: zero zwrotu, kryształ przepada, schemat zostaje; bez tier II+ → Głód Demona | Ca | I |
| 48 | Demon Pamięta | DEMON REMEMBERS | curse | 6 | wszystkie ceny +25% przez 1:00 | Ca | I |

Usunięte z Konceptu v2: Karta Schematu, Kronika, Brzemię, `pity_counter`. Klucz: zamiast dwóch wariantów („tylko pomieszczenie” z Kolejki v3 / „+1 Gniazdo” z Kopert v2) – **jeden Klucz z wyborem przy użyciu** (D1); osobna karta „+1 Gniazdo rz. 7” niepotrzebna. „Pierścień w Ścianie” +1 pierścień – kandydat do puli Szarej/Czerwonej **poza katalogiem 48**.

### 2.11 Pakty – zasada

Pakt **najpierw daje**, potem zabiera; koszt zawsze krótki albo jednorazowy. Zagranie: klik w Ręce (`SIGNED WITH · THE DEMON`). Żeton pod klepsydrą (`DEMON'S LOAN −2:30 IN 2:59`, `TWO-FACED 2/3`). Pakty z Lat (Lata 3.5 „+5 lat, piasek 1,3× przez 3 min”) – **poza katalogiem MVP**.

### 2.12 Perki Hazardu (E7)

| Perk | Efekt |
| --- | --- |
| Cheap Envelopes | Koperty −10% Krwi |
| Deeper Pockets (zastępuje Loaded Help – D18) | +1 slot Ręki (2 → 3); Loaded Help poza MVP (D2, `POZA_MVP.md` P1) |
| Free Reroll | 1 `REROLL` na życie |
| Wax Seal | pierwsza Czarna w życiu nie może dać złej karty |

---

## 3. Przypadki brzegowe i interakcje

- **Czarna przy < 2:00 piasku:** niedostępna (`NOT ENOUGH SAND`); przy dokładnie 2:00 kupno zostawia 0 → sekwencja śmierci? **Nie** – zakup wymaga `sand > price + 5 s` (ROBOCZE), żeby Koperta nie zabiła.
- **Głód Demona z 0:40 piasku:** −1:00 → floor 0:05.
- **Pożyczka u Demona a śmierć przed spłatą:** nic (dług przepada).
- **Pożyczka + Ostatnia Szansa:** spłata po powrocie dalej obowiązuje (floor 0:05).
- **Zatrzymana Klepsydra + Pośpiech:** tempo 0.
- **Rozbiórka przy jednej Maszynie tier II+ z pomocnikiem:** pomocnik `UNASSIGNED`.
- **Rozbiórka a Maszyna w `active`:** rozbiórka po zakończeniu cyklu (łup wpada), potem znika (ROBOCZE).
- **Kruchy Kryształ bez kryształów do końca życia:** żeton wisi do końca; nic nie pęka.
- **Zgaszona Świeca przy pustym Chórze:** → Sypki Piasek (ROBOCZE).
- **Lichwa (karta) + Talia (darmowa):** darmowa zostaje darmowa; Lichwa czeka na następną płatną.
- **Ciepły Chór (WARM CHOIR) przy max 7:** → 8 (Łaska przekracza max; ROBOCZE: tak, „darmowe miejsce”).
- **Dwie Strony Monety a Cewka Losu (stałe wyniki):** Cewka ignoruje Pakt dla dwóch stałych ofiar; trzecia 50% – Pakt zużywa się na każdą ofiarę osobno (3 ofiary = 3 Próby).
- **Ostatnia Próba a Naznaczony:** śmierć → +4 lata, Trofeum wg szansy (nie „bez Trofeum” – tylko bez Ocalonego).
- **Dwie karty na Rękę z jednej Koperty, Ręka pełna 2/2:** dwa wybory po kolei.
- **Free Reroll po wyborze w Popielatej:** przycisk dostępny tylko **przed** wyborem karty.
- **Wax Seal a Drobny Druk:** nie dotyczy (tylko Czarna).
- **Niepokój demona a pieczęcie DD:** etap 1: +15 pp na 3 pieczęcie (D8h; bazowe 20% ROBOCZE → 35%); etap 4: 80%.
- **Fałszywe Koperty (Kajdany `gamble`):** +1 zła karta w każdej Kopercie (Szara/Czerwona: 4 karty; Czarna: 2 – jedna zła gwarantowana; Popielata: 1 z 3 kart dostaje klauzulę; DD: 2 złe? ROBOCZE: DD bez zmian). Zgłoszone.
- **Demon nie gra (Ostatnie Kajdany):** zakładka `ENVELOPES` wyłączona, DD nie przychodzi.
- **Karty Lat podnoszą `years_peak`** (przybliżają Kajdany); Utracony Rok obniża tylko `years`.

---

## 4. Na ekranie

- **Zakładka `ENVELOPES`:** 4 Koperty (`Envelope` 128×80 ×2) z ceną (`25 BLOOD + 0:05`), kolejna cena po zakupie; `FREE ENVELOPE ×1` z Talii; perk `REROLL 1/1`.
- **Stół otwierania** (`ScreenEnvelopeOpen`): nakładka, `TIME PAUSED`, Koperta na środku, demon komentuje (dymek na stole), karty `FateCard` 240×344 rewersem, `REVEAL ALL`, `TAKE`; Popielata: `PICK ONE`; DD: `SIGN` / `REFUSE`, pieczęcie na rewersie złej; pełna Ręka: rząd `HAND IS FULL · PICK ONE TO DISCARD`.
- **Karta:** ilustracja, nazwa EN, rodzaj, tekst efektu w liczbach, pasek rzadkości (kolor: 1–2 `ash-light`, 3 `bone`, 4 `flesh`, 5 `blood`, 6 `alarm`, 7 holo), klauzula na dole (`CLAUSE · HASTE 0:15`), zła: ramka `alarm`.
- **Dolny pasek przy DD:** awatar + „Just a signature.” + `FINE PRINT 0:17`.
- **Ręka:** `HAND 1/2`, okno z kartami, `+1 SLOT · SCAR TREE PERK`.
- **Żetony** pod klepsydrą: boony i Pakty z licznikami; Łaski jako stałe ikony (`QUIET SAND −2%`).
- Dźwięki rzadkości 5/6/7 – osobne dla każdej (D8j).

---

## 5. Dane i kod

| Element | Nazwa |
| --- | --- |
| `EnvelopeDef` | `id` (`grey/red/ash/black/fine_print`), `source` (`shop`/`demon_offer`), `price` {`blood`, `souls`, `sand`}, `price_growth` {`mult` 1.25/1.5 \| `add_sand` 30}, `price_round` 5/10, `card_count`, `pick` (`all`/`one_of`/`blind`/`all_or_nothing`), `rarity_weights: Dictionary[int → float]`, `bad_chance`, `max_bad`, `pool_tags: Array[StringName]`, `clause_chance` 0.3 (ash), `seal_table` (DD), `art` |
| `FateCardDef` | `id`, `name_pl_key`, `name_en`, `kind` (2.8), `rarity` 1–7, `timing` (`instant`/`hand`/`life`), `effects: Array[Dictionary]` (katalog efektów), `duration_s`, `charges`, `pool_tags`, `is_bad`, `art`, `clause_ok`, `max_per_life` (Łaski 2), `fallback_card` (Rozbiórka → Głód, Świeca → Sypki) |
| Stan | `GameState.envelope_buys: Dictionary[id → int]`, `hand: Array[CardInstance]` (max `hand_slots`), `active_boons: Array[BoonInstance]` (`card_id`, `ends_t` / `charges_left`), `blessings: Dictionary[id → count]`, `fine_print_timer_s`, `fine_print_pending: bool`, `usury_pending: bool`, `reroll_used: bool`, `wax_seal_used: bool` |
| System | `EnvelopeSystem` (`buy`, `draw_cards`, `reveal`, `take`, `play_card`, `tick_boons`), `DemonSystem.fine_print` |
| Rng | `Rng.stream(&"envelopes")` |
| Sygnały | `envelope_bought(id, price)`, `envelope_opened(id, cards)`, `card_revealed(uid, def_id, rarity, is_bad)`, `envelope_taken(id)`, `card_to_hand(uid)`, `hand_full_discard(uid)`, `card_played(uid, def_id)`, `boon_started(def_id, duration, charges)`, `boon_refreshed(def_id)`, `boon_ended(def_id)`, `curse_applied(def_id)`, `blessing_gained(def_id, count)`, `fine_print_offered`, `fine_print_signed(good, bad)`, `fine_print_refused`, `fine_print_expired`, `envelope_rerolled(id)` |
| GameAPI | `decide({type:"buy_envelope", id})`, `decide({type:"reveal", uid \| "all"})`, `decide({type:"pick_card", uid})` (ash), `decide({type:"take"})`, `decide({type:"discard", uid})`, `decide({type:"play_card", uid})`, `decide({type:"fine_print", answer:"sign"|"refuse"})`, `decide({type:"reroll_envelope"})` |
| Słownik | Koperta Popielata `envelope.ash`; Drobny Druk `envelope.fine_print`; Łaska `blessing`; Wzmocnienie `boon`; Klauzula `clause`; Pieczęć siły `seal_count`; Deeper Pockets `perk.deeper_pockets`; usunięte: `chronicle`, `blueprint`, `pity_counter`, `burden` |

---

## 6. Samouczek

| Moment | Flaga | EN / PL |
| --- | --- | --- |
| Pierwsza Koperta kupiona (podświetlona zakładka po 25 Krwi w 1. życiu) | `tutorial_seen.envelope` | „Sealed. Could be scrap, could be sand, could be a little curse. Tear it open.” / „Zapieczętowana. Może Złom, może piasek, może mała klątwa. Rozerwij.” |
| Pierwsza zła karta | `tutorial_seen.bad_card` | „Oh dear. It passes. Nothing from an envelope lasts – not even that.” / „Ojej. Minie. Nic z Koperty nie trwa – nawet to.” |
| Pierwsza karta w Ręce | `tutorial_seen.hand` | „That one keeps. Bottom-left pocket. Click it when the moment's right – it plays itself.” / „Ta zostaje. Lewa dolna kieszeń. Kliknij, gdy przyjdzie pora – zagra się sama.” |
| Pierwsza Popielata | `tutorial_seen.ash` | „Three graces, one choice, and the price is written on the card. No tricks. This time.” / „Trzy Łaski, jeden wybór, a cena wypisana na karcie. Bez sztuczek. Tym razem.” |
| Pierwsza Czarna | `tutorial_seen.black` | „Two minutes of your life for one card. Don't look at me like that – you bought it.” / „Dwie minuty twojego życia za jedną kartę. Nie patrz tak na mnie – sam kupiłeś.” |
| Pierwszy Drobny Druk | `tutorial_seen.fine_print` | „Just a signature. The good one's face up. The other… well. Count the seals.” / „Tylko podpis. Dobra leży odkryta. Druga… cóż. Policz pieczęcie.” |
| Pierwsza pełna Ręka | `tutorial_seen.hand_full` | „Pockets are full. Something has to burn.” / „Kieszenie pełne. Coś musi spłonąć.” |

---

## 7. Co sprawdza Analityk (Koperty §9)

| Metryka | Alarm |
| --- | --- |
| `grey_ev` – zwrot Szarej w ekwiwalencie Krwi | < cena (ma być lekko na plus) lub rozrzut > 2× ceny |
| `red_ev_vs_bleed_out` | Czerwona lepsza od Upustu przy tej samej Krwi (ma być gorsza) |
| `ash_early_vs_ransom`, `ash_late_vs_ransom` | Popielata kupiona przed 5:00 przegrywa z Okupem / kupiona po 15:00 wygrywa |
| `black_ev` | ≠ 0 ± 10% ceny; `black_loop_profit` > 0 przy dużym zapasie piasku |
| `fine_print_sign_ev` | ujemna dla gracza czytającego pieczęcie |
| `rarity_distribution` vs wagi | odchylenie > 2 pp |
| `card_play_rate[id]` – ile kart na Rękę zagranych przed śmiercią | < 50% (Ręka za mała / karty nudne) |
| `dead_cards` | karta nigdy nie zmieniająca wyniku runu u żadnego bota |
| `curse_death_contribution` | przekleństwo bezpośrednio przed śmiercią w > 10% żyć (floor 0:05 nie wystarcza) |
| `envelope_buy_share` | jedna Koperta > 70% zakupów |

---

## 8. Poza MVP / odrzucone

- Lakowa (nagroda, 5 kart, min. 1 rz. 6, bez złych) – poza MVP.
- Cudza (liścik ofiary, 3%/6%) – poza MVP.
- Kolekcja kart (Kronika) – tylko kosmetyka, jeśli wróci.
- Koperty jako cecha postaci (Hazardzista z tańszą Czarną) – nie w MVP (Q12).
- Karta Schematu, Brzemię, licznik pecha – usunięte.
- Klucz „tylko +1 Gniazdo” (Koperty v2) i „tylko pomieszczenie, +1 rok gdy wszystko otwarte” (Kolejka v3) – oba zastąpione jednym Kluczem z wyborem (D1); „Pierścień w Ścianie” – kandydat poza katalogiem.
- Tryb celowania kart – odrzucony.
- Pakty z Lat (Lata 3.5) – poza katalogiem MVP.
- Rozstrzygnięte 29.10 (D8a–k): Popielata za Dusze; limit 2 na Łaskę; Cichy Piasek z własnym limitem −4%; klauzule zostają; Rozbiórka = najsłabsza tier II+; Pożyczka zostaje; DD w 5. minucie, potem co 10 min od startu życia; DD +15 pp na etap Niepokoju; Ręka tylko Ofiary i Pakty; dźwięki rzadkości 5/6/7 osobne; kryształy zostają w Kopertach i na Ladzie.

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| 5 Kopert, ceny, wzrost | E1 |
| Szanse ukryte, złe krótko, floor 0:05 | E2 |
| Katalog 48, 11 rodzajów | E3 |
| Ręka 2 sloty, klik = zagranie, pełna Ręka na stole | E4 |
| Przyzwania na Zsyp | E5 |
| Efekty na czas | E6 |
| Perki Hazardu | E7 |
| Klucz: jeden przedmiot, wybór pomieszczenie / +1 Gniazdo / (+1 rok) | Z4, D1 |
| Ciepła Cela → Chór | P2, sekcja 3 |
| Szczerość → koszt rekrutacji | P4, sekcja 3 |
| Pauza przy otwieraniu | C1 |
| Fałszywe Koperty (Kajdany) | L4 |
| Drobny Druk na dolnym pasku | W2 |
| Pytania Kopert rozstrzygnięte | D8a–k |
| Ręka 2 sloty, max 3 (Deeper Pockets) | D18 |
| Karty części → Złom | D14 |
