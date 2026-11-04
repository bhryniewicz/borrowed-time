# 08 · Trofea, Haki, Zaplecze i Lada Demona

**Stan na:** 03.11.2026 · **Kamień:** M4 (zaimplementowane: Zaplecze – mapa, Złomowisko, Warsztat, Kaplica, Klucz; Lada – Upust, Okup, Szał, Łaska, Kwarc, Granat; reszta NOT YET) · M7 (Trofea, Haki) · **Kanon:** `../DECYZJE.md` Z1–Z7, C6, M8, P2–P3, P5, O6, K1, L3, S6, D6, D9, D14, D14b, D14c, D1, D24
**Źródła:** Kolejka ofiar v3 §7–§9; Krew i Dusze v3 2.3, 2.6, 4.2–4.3; Lata v3 4.1, 3.6; Maszyny v3 §4–§5; Koperty v2 (Lichwa, Demon Pamięta); Perki §4 (Chapel Key, Master's Workshop); Piwnica v4 §5, §7.
**Liczby robocze** – `data/balance.json → backroom`, `counter`; `data/rooms/*.tres`, `data/counter_items.json` (formuły cen), `data/sacrifices.json` (Kaplica); staty `build_sand_mult`, `souls_to_sand_mult`, `quiet_sand_pct`, `ransom_cap`, `backroom_upgrade_price_mult`.

---

## 1. Idea w jednym akapicie

Zabity zostawia czasem **Trofeum** (`+1 TROPHY` nad Maszyną) – ząb, maskę, pukiel – które trafia na **tacę w Hakowni (max 4)**; piąte automatycznie spala najstarsze. Trofeum można **powiesić** na Haku (+5% Krwi ze wszystkich zabójstw do końca życia; start 2 Haki, max 5) albo **spalić** w Piecu (+0:20 piasku). Zabity Szczególny zostawia **specjalne Trofeum** z własnym efektem po spaleniu; zabity Naznaczony (Wyrok II+) zostawia **Klepsydrę** (+2 lata, nie da się powiesić). **Zaplecze** (`ROOMS`) to mapa pomieszczeń, gdzie czas **płynie**: od startu Chór, Alembik, Hakownia, Piec; do zbudowania Złomowisko (`BUILD`, 60 Krwi + 15 Dusz); za kluczem Warsztat (koszt budowy Maszyn w piasku −15% do końca życia – D14b) i Kaplica (Pokój Ofiary: 4 części ciała). **Klucz** z Karty Losu to jeden przedmiot z wyborem przy użyciu (D1): otworzyć zamknięte pomieszczenie **albo** +1 Gniazdo do końca życia; gdy wszystko otwarte, nadal można wziąć Gniazdo; „+1 rok” tylko jako trzecia opcja, gdy gracz nie chce żadnego. **Lada Demona** (`DEMON`, czas **stoi**) sprzedaje za Krew (Upust, Danina, Szał, Kwarc, Kat), za Dusze (Okup, Łaska, Granat, Spowiednik) i za Lata (Pieczęć, Zerwanie Kajdan, Ostatnia Szansa). Ruletka o lata – poza MVP (D9, `POZA_MVP.md` P2).

---

## 2. Zasady szczegółowe

### 2.1 Trofea (Z1, Z2)

| Skąd | Szansa |
| --- | --- |
| Wyrok tier II / III | 5% / 10% |
| Próba tier I / II / III (śmierć) | 30% / 40% / 60% |
| Kat przy Próbie | +10 pkt |
| Zabity Szczególny | zawsze, specjalne |
| Zabity Naznaczony w Wyroku tier II+ | zawsze, Klepsydra Naznaczonego (dodatkowo do zwykłego rzutu) |
| Ofiara jednej waluty w złej Maszynie | nigdy („nic”) |

Przepływ: `trophy_dropped` → znacznik `+1 TROPHY` nad Maszyną (zwykłe ramka `blood`, specjalne `alarm` + wykrzyknik) → taca w Hakowni (`TRAY 3/4`). Taca pełna + nowe: **najstarsze** spala się samo z efektem spalenia; komunikat `TRAY FULL · TOOTH BURNT · +0:20` (specjalne też – z własnym efektem).

| Wybór | Gdzie | Efekt |
| --- | --- | --- |
| Powieś (`HANG`) | wolny Hak | +5% Krwi z każdego zabójstwa do końca życia (do sumy premii) |
| Spal (`BURN`) | Piec | zwykłe +0:20; specjalne wg tabeli |
| Zdejmij i spal (`UNHOOK → BURN`) | Hak → Piec | efekt spalenia, tracisz +5% |
| Klepsydra Naznaczonego | tylko Piec | +2 lata |

Haki: start **2**, kolejne **50 / 100 / 150 Krwi**, max **5** (+25%). Reset co życie. HUD: `HOOKS 1/2`, `TRAY 3/4`.

Specjalne Trofea:

| Szczególny | Trofeum | EN | Spalenie | Powieszenie |
| --- | --- | --- | --- | --- |
| Zegarmistrz | Zegar | THE WATCH | +0:30 piasku | +5% jak zwykłe |
| Kowal | Młot | THE HAMMER | 15 Złomu | +5% |
| Lichwiarz | Sakiewka | THE PURSE | 100 Krwi | +5% |
| Hazardzista | Talia | THE DECK | darmowa Koperta (gracz wybiera rodzaj ze sklepu; Czarna też; nie podnosi licznika ceny – ROBOCZE) | +5% |
| Kapłan | Różaniec | THE ROSARY | jeden Ocalony z Chóru → pomocnik za darmo (wybór i klasa gracza) | +5% |
| Naznaczony | Klepsydra | THE HOURGLASS | +2 lata | **nie da się** |

**Blizna ze spalenia (D6, ROBOCZE):** spalenie **specjalnego** Trofeum (Szczególnego lub Klepsydry Naznaczonego) daje **z szansą 50% (ROBOCZE, D6b)** dodatkowo **+1 Bliznę** (krótkie `+1` nad Piecem, bez licznika w HUD). To jedno z dwóch bardzo rzadkich źródeł Blizn w trakcie życia (drugie: Alembik – Onyks/Opal, `06`); wzór Blizn za życie dobiera Analityk po M3.

### 2.2 Zaplecze – mapa (Z3)

| Rodzaj | Pomieszczenia | Jak się dostaje | Czas |
| --- | --- | --- | --- |
| Od startu | **Chór** (`choir`), **Alembik** (`alembic`), **Hakownia** (`hooks`) z **Piecem** (`furnace`) | są; waluty kupują ulepszenia (miejsca, kotły, Haki) | płynie |
| Do zbudowania | **Złomowisko** (`scrapyard`) | jeden przycisk `BUILD · 60 BLOOD + 15 SOULS`; bez schematu; 5 Złomu / min | płynie |
| Za kluczem | **Warsztat** (`workshop`), **Kaplica** (`chapel`) | tylko klucz (albo perk od startu); bez schematu i budowy | płynie |
| Próg (`threshold`) | czekający Ocaleni | zawsze | – |

Wejście: zakładka `ROOMS` w prawym panelu → mapa (`ScreenBackroom`); klik pomieszczenia → ekran pomieszczenia; Esc wraca. Rama, prawy panel zostają. Demon na dolnym pasku znika na Zapleczu i Ladzie.

Złomowisko: po `BUILD` licznik `+5 IN 0:42`; Master's Workshop (zbieg): zbudowane od startu, „budowle −30%” → cena kotłów/miejsc/Haków −30% (ROBOCZE przemapowanie).

Warsztat (D14b): po otwarciu **koszt budowy Maszyn w piasku −15% do końca życia** (stat `build_sand_mult` 0.85; dotyczy tylko piasku – waluty i Złom bez zmian). **P-036 (D83 2026-11-04):** zniżka obejmuje także **piasek schematów** na Stole (tier II/III; tier I ma 0 – P-032) – stat `schematic_sand_mult` 0.85 (`backroom.workshop_schematic_sand_mult`); Palec z Kaplicy na schematy nie działa (osobny stat). Nic nie produkuje, nie ma licznika; na mapie po otwarciu plakietka `WORKSHOP · BUILD −15% SAND`. Dawne „Warsztat produkuje Mechanizm” (Kolejka v3) i „5 Złomu / min” (robocze z D14) – **nieaktualne**; Mechanizm usunięty (D14, D14c). Krew i Dusze 4.3 podawało dodatkowy koszt (125 Krwi + 25 Dusz) – **nieaktualne**, Kolejka v3: tylko klucz.

### 2.3 Klucze (Z4, D1)

1. Źródło: Karta Losu `KEY` (`THE KEY`, rz. 7, Czarna). Karta daje **+1 klucz** do licznika; sama niczego nie otwiera.
2. Licznik `KEYS n` w prawym panelu i na mapie. **Jeden rodzaj Klucza** – o tym, na co idzie, decyduje gracz przy użyciu.
3. Użycie (D1): klik `KEYS n` w panelu albo kłódki na mapie → okno wyboru z 2–3 opcjami:
   - `OPEN · WORKSHOP` / `OPEN · CHAPEL` – otwiera wybrane zamknięte pomieszczenie do końca życia (opcja widoczna tylko dla pomieszczeń jeszcze zamkniętych);
   - `+1 SLOT` – +1 Gniazdo do końca życia (zawsze dostępne; może przekroczyć limit Gniazd z perków, ale nie liczbę miejsc na posadzce – `03`);
   - `+1 YEAR` – **tylko** gdy gracz nie chce żadnego z powyższych (trzecia opcja, zawsze widoczna, ale podrzędna – mniejszy przycisk).
   Klik kłódki na mapie otwiera to samo okno z podświetloną opcją tego pomieszczenia.
4. Następne życie: pomieszczenia zamknięte od nowa, Gniazda wracają do bazy (chyba że perk).
5. Gdy oba pomieszczenia otwarte: w oknie zostają `+1 SLOT` i `+1 YEAR`. Karta `KEY` **nie zamienia się** w `+1 YEAR` – zawsze daje klucz.
6. Perki: Chapel Key (zbieg Kreślarz+Ofiary) otwiera Kaplicę od startu; Warsztat od startu – perk w gałęzi Maszyn (do dopisania, ROBOCZE: zamiast/obok Careful Hands – zgłoszone).
7. Klucz jest zużywany dopiero po potwierdzeniu wyboru; Esc w oknie wyboru nie zużywa klucza.

### 2.4 Kaplica – Pokój Ofiary (Z5)

| Część | EN | Piasek teraz | Kara do końca życia | W kodzie |
| --- | --- | --- | --- | --- |
| Palec | FINGER | +0:36 | budowa Maszyn ×1,25 – **tylko piasek budowy** (decyzja autora 2026-11-03; waluty, Złom i schematy bez zmian) | `build_sand_mult` ×1.25 (op `layer` – mnożąco z Warsztatem: 0.85 × 1.25 = 1.0625) |
| Ucho | EAR | +0:45 | Passa spada po 6 s zamiast 8 (−25%, D74) | `streak_window_s` mult 0.75 |
| Oko | EYE | +1:03 | Dusze dają mniej piasku: Okup, Odkupienie, Zegarmistrz w Chórze ×0,5 (ROBOCZE; M4: Okup −2,5% na stopień, także kupiony wcześniej) | `souls_to_sand_mult` mult 0.5 |
| Dłoń | HAND | +1:30 | −1 miejsce pomocnika | `helper_slots_start` add −1 (czytelnik M6) |

Każda część **raz na życie**; karta pokazuje piasek i karę w liczbach „przed → po” przed `GIVE`. Plakietka kary w HUD (ikona z tooltipem). Krew ograniczona: ikony z opatrunkiem, bez rozbryzgu. Kaplica **nie daje lat** w MVP (Lata 3.6 „2–3 lata” – ROBOCZE: nie; zgłoszone).

### 2.5 Lada Demona (Z6, Z7, C6, L3)

Pauza `counter`. Demon na środku, po lewej Krew, po prawej Dusze, na ladzie Lata. Klik przedmiotu → demon mówi, karta z ceną, `BUY`. Wszystkie ceny liczbami przed zakupem (F9).

| Dział | Pozycja | EN | Waluta | Efekt | Cena | Limit / wzrost |
| --- | --- | --- | --- | --- | --- | --- |
| Krew | Upust | BLEED OUT | Krew | +0:15 | 10% posiadanej (min 25) | +20 pp za zakup (D78; było +5 pp) |
| Krew | Danina | TRIBUTE | Krew | +2 lata | 20% posiadanej (min 150) | +10 pp za zakup, max 5/życie |
| Krew | Szał | FRENZY | Krew | wybrana Maszyna 50% szybciej przez 0:30 | 40 | ta sama Maszyna: odświeża; różne Maszyny: osobno |
| Krew | Kwarc | QUARTZ | Krew | +1 Kwarc | 75 | oferta 2 szt. (Kwarc/Granat), odnawia się co 5:00 |
| Krew | Kat do wynajęcia | EXECUTIONER FOR HIRE | Krew | pomocnik | 100 | ×1,5 za każdy najem |
| Dusze | Okup | RANSOM | Dusze | piasek 5% wolniej | 25 / 50 / 100 | max 3 (−15%); Cichy Piasek ma własny limit −4% (D8c) |
| Dusze | Łaska | GRACE | Dusze | Próby +20 pkt przeżycia przez 0:30 | 40 | odświeża |
| Dusze | Granat | GARNET | Dusze | +1 Granat | 150 | jw. oferta |
| Dusze | Spowiednik do wynajęcia | CONFESSOR FOR HIRE | Dusze | pomocnik | 100 | ×1,5 |
| Lata | Pieczęć | THE SEAL | Lata | blokuje najbliższe Kajdany (próg mija bez kary); przy progu z 2 Kajdanami blokuje **jedne z dwóch** – gracz wybiera które (D24) | 5 (D24) | nie działa na Ostatnie Kajdany; jedna aktywna naraz |
| Lata | Zerwanie Kajdan | BREAK THE SHACKLE | Lata | zdejmuje jedne wybrane aktywne Kajdany | 12 | nie Ostatnie |
| Lata | Ostatnia Szansa | LAST CHANCE | Lata | przy 0:00 wracasz z 1:00 | 12 | raz na życie (perk: 2); dostępna też w alarmie z panelu |
| Lata | Reroll oferty schematów | – | Lata | na ekranie oferty (`ScreenDemonOffer`), nie na Ladzie | 3, +1 za użycie (ROBOCZE) | – |

Mnożniki cen: Lichwa (Kajdany) +25%; Demon Pamięta +25% przez 1:00; Krąg VI: ceny w latach +25%. Loaded Help – poza MVP (D2); Łaska bez zniżki perkowej.

Boosty działają **na czas** (Szał, Łaska): żeton pod klepsydrą z licznikiem; licznik stoi w pauzie.

### 2.6 Reguły dla kodu (M4)

**Zaplecze (`BackroomSystem`, `Run.backroom`).**
1. Start życia (`Run.start_floor`, po perkach): `kind start` (Chór, Alembik, Hakownia, Piec) → `open`; `kind build` (Złomowisko) → `buildable`, albo `built` przy fladze `room_scrapyard_built_at_start` (Master's Workshop) / efekcie `room_prebuilt`; `kind key` (Warsztat, Kaplica) → `locked`, albo `open` przy `room_chapel_open_at_start` (Chapel Key) / `room_open_start` (zdarzenie `room_opened {by: perk}`).
2. `build_room {room}`: koszt `build_cost × backroom_upgrade_price_mult` (do 5) – Złomowisko 60 Krwi + 15 Dusz (Master's Workshop ×0.7 → 40 + 10); odmowy `built`, `no_blood`, `no_souls`.
3. Produkcja: pomieszczenie z `produce` po zbudowaniu co `every_s` (60 s) czasu życia bez pauz → `Run.earn(scrap, 5, room:scrapyard)` + `room_produced`. Licznik od chwili zbudowania; w pauzie stoi.
4. Otwarcie/zbudowanie nakłada `on_open_effects` ze źródłem `room:<id>` do końca życia; Warsztat: `stat_mod build_sand_mult mult 0.85` z żetonem `UI_WORKSHOP_DISCOUNT` (D14b) – koszt piasku każdej budowy (akcja `build_machine.cost.sand_s`) ×0,85 (0:20 → 0:17) + `stat_mod schematic_sand_mult mult 0.85` bez żetonu (P-036) – piasek schematu (akcja `buy_schematic.cost.sand_s`) ×0,85 (1:15 → 1:03,75).
5. Klucz (`use_key {target}`, D1): cele = zamknięte pomieszczenia `kind key` + `slot` + `year`. Pomieszczenie → `open` do końca życia + efekty; `slot` → `Run.slots_total += 1` (ponad limit perków; odmowa `floor_full`, gdy `slots_total ≥ min(backroom.key_slot_max_spots, 15)`); `year` → `not_yet` do M9 (typ `add_years` planned). Klucz zużyty dopiero w `decide` – `CANCEL` w `KeyChoicePopup` nie woła akcji. Gniazda z Klucza i otwarte pomieszczenia wracają do bazy przy nowym życiu.
6. Kaplica (`sacrifice {part}`, Kaplica `open`): raz na część na życie; `Hourglass.add_sand(sand_s, sacrifice)` (nie zabójstwo – poza limitem C3), efekt kary z `data/sacrifices.json` (liczby `sand_s` i `effect.value` = ścieżki do `balance.json → backroom.sacrifice.<part>` – `--override` działa, Q-090) ze źródłem `sacrifice:<part>` i żetonem `kind: bad` (plakietka w HUD); `body_part_sacrificed {before, after}`; po Oku przeliczany Okup.
7. Ekrany: `open_backroom` (bez pauzy), `open_room {room}` tylko z mapy (szczyt stosu `backroom`): Kaplica i Złomowisko (M4), Chór/Alembik/Hakownia/Piec → `not_yet` (UI: `room_stub`), Warsztat – bez ekranu (`no_room_screen`).

**Lada (`CounterSystem`, `Run.counter`).**
8. `open_counter` → `Hourglass.push_pause(&"counter")`; `close_screen` zdejmuje. Zakupy (`buy_counter`) nie wymagają otwartej Lady (boty), UI woła je z ekranu Lady.
9. Pozycje i formuły: `data/counter_items.json` (liczby = ścieżki w `balance.json → counter`). Upust: `max(25, do 5(Krew × (0.10 + 0.20 × zakupy)))` (D78, `counter.discount_step_pp`) → `+0:15` (`sand_added {source: counter:discount}`, poza limitem zabójstw). Okup: ceny `[25, 50, 100]`, każdy stopień −5% tempa, łącznie ≤ `ransom_cap` 0.15 (twardy limit); tempo = `1 − min(0.05 × n, 0.15) × souls_to_sand_mult` (`Hourglass.push_rate_mult(&"ransom")`, podmiana); Cichy Piasek (M8) osobno: `rate × (1 − quiet_sand_pct)`, max 0.04 (D8c). Szał: 40 Krwi, akcja per Maszyna (`machine`), `machine_boost_timed` ×1,5 tempa pracy przez 30 s (licznik stoi w pauzie; ta sama Maszyna odświeża, różne – osobno). Łaska: 40 Dusz (stała – Loaded Help poza MVP), `timed_stat_mod trial_survive_add +20` przez 30 s (źródło `counter:grace`, odświeża). Kwarc 75 Krwi / Granat 150 Dusz z oferty 2+2, odnowienie co 300 s czasu życia.
10. Pozycja z efektem `planned` (Danina, najem Kata/Spowiednika, Pieczęć, Zerwanie, Ostatnia Szansa) = `not_yet` – widoczna z ceną liczbą, niekupowalna. Kolejność odmów: `not_yet` → `locked` → `limit` → `sold_out` → `no_target` → `no_currency`.
11. Wszystko zerowane na start życia (zakupy, oferta, Okup, licznik odnowienia).

---

## 3. Przypadki brzegowe i interakcje

- **Taca pełna, spalane najstarsze = Klepsydra Naznaczonego:** +2 lata automatycznie (zgodnie z zasadą). Gracz dostaje toast `TRAY FULL · HOURGLASS BURNT · +2 YEARS`.
- **Talia spalona automatycznie:** darmowa Koperta czeka jako żeton `FREE ENVELOPE` w zakładce `ENVELOPES` do użycia (ROBOCZE).
- **Różaniec spalony automatycznie przy pustym Chórze:** efekt przepada (toast `ROSARY BURNT · NO ONE TO FREE`) – ROBOCZE; alternatywa: żeton do użycia później.
- **Hak zdjęty:** Trofeum wraca na tacę? **Nie** – „zdejmij i spal” to jedna akcja (Hak → Piec). Nie ma zdjęcia bez spalenia.
- **+5% a Niewinny/Szczególny zabity:** liczy się normalnie.
- **Pieczęć kupiona, a próg daje 2 Kajdany (75%):** Pieczęć blokuje **jedne z dwóch** – na ekranie Kajdan gracz wybiera, które Kajdany zdjąć Pieczęcią, drugie przyjmuje normalnie (D24).
- **Zerwanie Kajdan przy 0 aktywnych:** nieaktywne.
- **Danina przy 150 Krwi (min):** 20% = 30 → min 150 → cena 150 (cała Krew). Wymaga ≥ 150.
- **Upust/Danina a Demon Pamięta:** procent ×1,25.
- **Oferta kryształów a kupienie obu:** puste do odnowienia (`NEW IN 3:12`).
- **Lada w alarmie:** dostępna (pauza), Ostatnia Szansa widoczna na ladzie i w panelu – ten sam zakup.
- **Kaplica otwarta perkiem + karta KEY:** w oknie wyboru `OPEN · WORKSHOP`, `+1 SLOT`, `+1 YEAR`; drugi KEY (wszystko otwarte) → `+1 SLOT` albo `+1 YEAR` (D1).
- **Klucz a Gniazda na limicie z perków:** `+1 SLOT` działa ponad limit perkowy; blokuje tylko fizyczny brak miejsca na posadzce (15) – wtedy opcja wyszarzona z powodem `FLOOR FULL`.
- **Warsztat a Palec z Kaplicy:** mnożniki się składają (×1,25 × 0,85 = ×1,0625 na piasek; M4: Palec jako warstwa `layer`). Palec dotyczy tylko piasku budowy (decyzja autora 2026-11-03) – waluty i Złom bez zmian.
- **Upust przy dużej Krwi (M4, D78):** cena rośnie o 20 pp na zakup – 10, 30, 50, 70, 90% posiadanej Krwi, od 5. zakupu ≥ 100% (praktyczny limit ok. 5 zakupów); Analityk sprawdza „nieskończone życie”.
- **Oko po Okupie (M4):** Okup −15% → −7,5% od chwili oddania Oka (ROBOCZE – wariant z §3 wyżej).
- **Szał na Maszynie w trakcie cyklu:** przyspiesza resztę bieżącego cyklu (tempo ticków pracy); rozbiórka zdejmuje Szał.
- **Złomowisko a Pakt Master's Workshop:** `BUILT` od startu, przycisk `BUILD` znika.
- **Oko a Okup kupiony przed Okiem:** mnożnik 0,5 działa na tempo od chwili oddania (Okup −15% → −7,5%) – ROBOCZE; prostsza alternatywa: Oko dotyczy tylko przyszłych efektów. Zgłoszone.
- **Dłoń przy 2/2 pomocnikach:** nikt nie znika (`07`).
- **Esc na Ladzie w trakcie animacji demona:** zamyka natychmiast.

---

## 4. Na ekranie

- **Piwnica:** `+1 TROPHY` nad Maszyną (klik → otwiera Hakownię); przycisk Zaplecza (zakładka `ROOMS`) z licznikiem Trofeów i czerwonym wykrzyknikiem przy specjalnym do obejrzenia i przy rzadkim na Progu.
- **Mapa Zaplecza** (`ScreenBackroom`): plan pomieszczeń w stylu Piwnicy; Chór, Alembik, Hakownia+Piec, Złomowisko (`BUILD` z ceną / `+5 IN 0:42`), Warsztat i Kaplica jako ciemne sylwetki z kłódką (`USE A KEY` / `LOCKED · NEED A KEY`), Próg z czekającymi, licznik `KEYS 1` (klik → okno wyboru Klucza, D1; `13` §UI).
- **Hakownia** (`RoomHooks`): belka z Hakami (`HOOKS 2/2 · +10%` – suma 2 powieszonych × 5%, puste mocowania z ceną `50 BLOOD`), taca `TRAY 3/4` z Trofeami (specjalne z wykrzyknikiem i tooltipem efektu), Piec z płomieniem; klik Trofeum → `HANG` / `BURN · +0:20`; klik powieszonego → `UNHOOK & BURN`.
- **Kaplica** (`RoomChapel`): ołtarz z 4 kartami części (`FINGER · +0:36 · BUILD ×1.25`), `GIVE`; oddane karty wyszarzone; animacja krótka, krew na ołtarzu (`_reduced`: opatrunek).
- **Warsztat** (`RoomWorkshop`): bez własnego ekranu – po otwarciu obiekt na mapie z plakietką `BUILD −15% SAND` i tooltipem „koszt budowy Maszyn w piasku −15% do końca życia” (D14b); w HUD mały żeton przy `SLOTS`/koszcie budowy (jak plakietki Kaplicy, ale „dobra”).
- **Okno wyboru Klucza** (`KeyChoicePopup`, D1): tytuł `USE A KEY · KEYS n`, 2–3 opcje w rzędzie (`OPEN · WORKSHOP`, `OPEN · CHAPEL`, `+1 SLOT`), pod nimi mniejszy `+1 YEAR`; `CANCEL`/Esc bez zużycia klucza; czas płynie (to Zaplecze/Piwnica).
- **Lada** (`ScreenDemonCounter`): `TIME PAUSED`, demon za ladą (reaguje spojrzeniem na klik przedmiotu), trzy strefy, karta przedmiotu z ceną i `BUY`; ceny w latach w osobnym kolorze (L6); pozycje niedostępne wyszarzone z powodem (`MAX`, `NEED 12 YEARS`, `CLOSED`).
- **Prawy panel:** `HOOKS 1/2`, `TRAY 3/4`, `KEYS 0`; żetony boostów pod klepsydrą (`FRENZY 0:21`, `GRACE 0:08`); plakietki kar Kaplicy.

---

## 5. Dane i kod

| Element | Nazwa |
| --- | --- |
| Zasoby | `TrophyDef` (`id`: `tooth/mask/lock/watch/hammer/purse/deck/rosary/marked_hourglass`, `name_key`, `is_special`, `can_hang`, `burn_effect: Dictionary`, `icon`); `RoomDef` (`id`, `kind`: `start/build/key`, `build_cost`, `upgrades: Array`); `CounterItemDef` (`id`, `section`: `blood/souls/years`, `currency`, `price_mode`: `fixed/table/percent_owned`, `price`, `prices`, `price_pct`, `price_min`, `price_step_pp`, `growth_mult`, `max_buys`, `cooldown_s`, `effect`) |
| Stan | `GameState.tray: Array[TrophyInstance]` (max 4), `hooks: Array[TrophyInstance or null]`, `hooks_total` 2, `rooms_open: Dictionary[room → bool]`, `keys: int`, `chapel_given: Array[StringName]`, `counter_buys: Dictionary[item → int]`, `counter_cooldowns: Dictionary`, `seal_active: bool`, `free_envelope_tokens: int` |
| Systemy | `TrophySystem` (`drop`, `hang`, `burn`, `auto_burn`), `BackroomSystem` (pomieszczenia, klucze, Kaplica), `CounterSystem` (ceny, zakupy, oferta kryształów, boosty) |
| Staty | `hook_blood_add` 0.05 × n, `machine_cost_mult`, `build_sand_mult` (Warsztat 0.85 – D14b), `slots_total` (+1 za Klucz – D1), `streak_window_s`, `souls_to_sand_mult`, `helper_slots`, `price_mult_all` (Lichwa, Demon Pamięta), `years_price_mult` (Krąg VI) |
| Sygnały | `trophy_dropped(uid, def_id, machine_id)`, `trophy_hung(uid, hook_index)`, `trophy_burnt(uid, effect, auto)`, `tray_overflow(burnt_uid)`, `hook_bought(count)`, `room_built(room)`, `room_unlocked(room, by)` (`key`/`perk`), `key_gained`, `key_used(target)` (`target`: `room_id` / `slot` / `year`), `chapel_given(part, sand, penalty)`, `counter_opened`, `counter_bought(item, price, currency)`, `counter_offer_refreshed(items)`, `boost_started(id, duration)`, `boost_ended(id)`, `seal_bought`, `seal_consumed(stage)`, `shackle_broken(id)`, `years_wagered(stake, won, payout)` |
| GameAPI | `decide({type:"trophy", uid, action:"hang"|"burn"|"unhook_burn"})`, `decide({type:"buy_hook"})`, `decide({type:"build_room", room})`, `decide({type:"use_key", target})` (`target` ∈ {`workshop`, `chapel`, `"slot"`, `"year"`}; odmowy: `no_key`, `not_locked`, `floor_full`) – D1, `decide({type:"chapel_give", part})`, `decide({type:"buy_counter", item, target})`, `decide({type:"wager_years", stake})` |
| Dane | `data/trophies/*.tres` ×9, `data/rooms/{choir,alembic,hooks,furnace,scrapyard,workshop,chapel}.tres`, `data/counter_items.json` (13 pozycji), `data/sacrifices.json` (liczby w `balance.json → backroom.sacrifice`) |

---

## 6. Samouczek

| Moment | Flaga | EN / PL |
| --- | --- | --- |
| Pierwsze Trofeum | `tutorial_seen.first_trophy` | „He left something behind. Hang it for a taste of every kill, or burn it for twenty seconds. It's waiting in the back.” / „Coś po nim zostało. Powieś – posmak każdego zabójstwa; spal – dwadzieścia sekund. Czeka na zapleczu.” |
| Pierwsze specjalne Trofeum | `tutorial_seen.special_trophy` | „Now that's a keepsake. Burn it and see what the man was worth.” / „To dopiero pamiątka. Spal i zobacz, ile był wart.” |
| Pierwsze `TRAY FULL` | `tutorial_seen.tray_full` | „Tray's full. The oldest went into the fire. Tidy up or I will.” / „Taca pełna. Najstarsze poszło w ogień. Sprzątaj albo ja to zrobię.” |
| Pierwsze otwarcie Zaplecza | `tutorial_seen.rooms` | „The back rooms. Time doesn't stop here, so don't dawdle.” / „Zaplecze. Czas tu nie staje, więc nie zwlekaj.” |
| Pierwsza otwarta Lada | `tutorial_seen.counter` | „My counter. Blood on the left, souls on the right, years on the glass. Everything has a price. Everything.” / „Moja lada. Krew po lewej, Dusze po prawej, lata na szkle. Wszystko ma cenę. Wszystko.” |
| Pierwszy klucz | `tutorial_seen.key` | „A key. It opens a door back there – or makes room for one more machine. Your choice.” / „Klucz. Otwiera drzwi na zapleczu – albo robi miejsce na jeszcze jedną Maszynę. Twój wybór.” |
| Pierwszy otwarty Warsztat | `tutorial_seen.workshop` | „The workshop. Every machine you build and every schematic you buy from now on costs less sand.” / „Warsztat. Każda Maszyna, którą od teraz zbudujesz, i każdy schemat, który kupisz, kosztuje mniej piasku.” (P-036) |
| Pierwsza Kaplica | `tutorial_seen.chapel` | „The chapel. Give a piece of yourself for time. The piece doesn't grow back.” / „Kaplica. Oddaj kawałek siebie za czas. Kawałek nie odrośnie.” |
| Pierwsza Danina | `tutorial_seen.tribute` | „Blood for years. Generous of me. The next one costs more.” / „Krew za lata. Hojne z mojej strony. Następna kosztuje więcej.” |

---

## 7. Co sprawdza Analityk

| Metryka | Alarm |
| --- | --- |
| `trophy_hang_vs_burn` | > 85% jedna opcja |
| `tray_overflow_share` – ile Trofeów spalonych automatycznie | > 50% (gracz nie zagląda) |
| `hook_value_s` – zysk z Haka vs +0:20 | Hak nigdy się nie zwraca przed śmiercią w życiach < 5 min |
| `room_visit_interval_s` | > 3 min między wizytami (Zaplecze zapomniane) |
| `scrapyard_build_minute` | zawsze < 2:00 (obowiązkowy) |
| `key_usage_share` (Warsztat / Kaplica / `+1 SLOT` / `+1 YEAR`) | > 80% jedno; `+1 YEAR` > 10% (gracz nie chce niczego – reszta za słaba) |
| `workshop_sand_saved_s` – piasek zaoszczędzony przez Warsztat do śmierci (budowy + `schematic_bought.sand_saved_s` – D88) | **< 0:15** w życiach > 8 min (Warsztat nie wart klucza); D88: obniżone z 0:30 (na kodzie 18–25,5 s/życie, ROBOCZE); ponowny pomiar po M6–M8 (Q-113) |
| `chapel_give_share`, `chapel_death_delay_s` | Kaplica używana w > 80% żyć (za tania) / nigdy |
| `counter_item_buy_share[id]` | pozycja < 2% zakupów (martwa) |
| `tribute_years_share` | Danina > 25% lat w krwawym runie (L2: ≤ 10% Progu naraz, ale suma 5×2 = 10 lat OK) |
| `price_ui_vs_code` | różnica (F9) |

---

## 8. Poza MVP / odrzucone

- Sala Prób, Archiwum (Kronika) – wypadają (Z3).
- Pokoje Ołtarz/Rzeźnia/Cele/Konfesjonał ze strefami Wagi – poza MVP.
- Kuźnia, Kostnica – poza MVP (S6).
- Wymiana Krew ↔ Dusze na Ladzie – poza MVP (K5).
- Lakowa Koperta jako nagroda za Szczególnych – poza MVP.
- Gra z Demonem – poza MVP.
- Haki +10% – zastąpione +5%.
- Efekt zabitego Szczególnego „od razu” – zastąpiony Trofeum.
- Kaplica za lata – ROBOCZE nie w MVP.
- Mechanizm – usunięty z gry (D14, D14c); Ruletka o lata – poza MVP (D9, `POZA_MVP.md` P2).
- Warsztat produkujący Mechanizm / Złom (5 / min) – zastąpione zniżką piasku −15% (D14b).
- Wariant „Klucz tylko do pomieszczenia” i osobna karta „+1 Gniazdo rz. 7” – zastąpione jednym Kluczem z wyborem (D1).

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Trofea, taca 4, Haki +5%, Piec +0:20, Haki 2→5 | Z1 |
| Specjalne Trofea | Z2 |
| Zaplecze: 3 rodzaje, czas płynie, Złomowisko `BUILD` | Z3 |
| Klucz uniwersalny, perki otwierające | Z4 |
| Jeden Klucz z wyborem: pomieszczenie / +1 Gniazdo / (+1 rok gdy gracz nie chce żadnego); `use_key(target)` | D1 |
| Kaplica: 4 części | Z5 |
| Lada: działy, boosty na czas | Z6 |
| Danina, Krwawa Godzina | Z7 |
| Czas na Ladzie: Upust, Okup | C6 |
| Kryształy na Ladzie | M8 |
| Chór, Alembik od startu | P2, P3 |
| Najem pomocników | P5 |
| Klepsydra Naznaczonego | O6 |
| Ostatnia Szansa, Pieczęć, Zerwanie, reroll | L3 |
| Ruletka o lata poza MVP | D9 |
| Pieczęć 5 lat, jedne z dwóch Kajdan | D24 |
| Jedna część: Złom; Mechanizm usunięty | D14, D14c |
| Warsztat: koszt budowy Maszyn w piasku −15% do końca życia | D14b |
| Blizna ze spalenia specjalnego Trofeum (ROBOCZE) | D6 |

## 10. Testy (M4)

- [x] Złomowisko 60/15 → +5 Złomu po 60 s, w pauzie stoi (`test_backroom_system.gd`)
- [x] Master's Workshop: zbudowane od startu, koszt −30%; Chapel Key: Kaplica otwarta; `room_prebuilt`/`room_open_start`
- [x] Klucz: pomieszczenie do końca życia (następne życie zamknięte), `+1 SLOT` ponad perki i reset, `floor_full` przy 15, `year` `not_yet`, brak `decide` = klucz zostaje, `all_open` → tylko `slot`/`year`
- [x] Warsztat 0:20 → 0:17 w akcji `build_machine` + stały żeton; z Palcem 0.85 × 1.25
- [x] P-036: Warsztat – piasek schematu tier II/III ×0,85 w `buy_schematic.cost` i pobraniu, tier I 0, waluty/Złom bez zmian, Palec nie działa, jeden żeton (`test_schematic_system.gd::test_workshop_discounts_schematic_sand`)
- [x] Kaplica: 4 kary (przed → po), raz na życie, `sand_added {source: sacrifice}`, Ucho 8 → 6 s (D74)
- [x] Lada: Upust formuła i krok, min 25, `--override counter.discount_pct`; Okup 25/50/100, cap 15% + Cichy Piasek osobno, Oko −2,5%; Szał wymaga Maszyny, przyspiesza cykl, żeton z Maszyną; Łaska +20 na 30 s, odświeża, stała cena; oferta 2/2 i odnowienie co 300 s (stoi w pauzie); NOT YET; reset na życie; pauza `counter` (`test_counter_system.gd`)
- [x] Żetony: to samo źródło odświeża, różne dodają się, stoją w pauzie, `boost_ended` (`test_effect_chips.gd`)
- [x] headless: krwawy kupuje Upust (życie > 180 s), duszny Okup, determinizm JSONL (`tests/sim/test_m4_life.gd`)
