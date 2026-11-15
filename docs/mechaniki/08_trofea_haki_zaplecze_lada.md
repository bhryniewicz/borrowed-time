# 08 · Trofea, Haki, Zaplecze i Lada Demona

**Stan na:** 14.11.2026 (Z08 – D207, D220: Tłum/kucie pierścieni i Sito w Ladzie; D223: pozycja Danina usunięta) / 04.11.2026 (P-050 A, P-051 A, P-052 B) · **Kamień:** M4 (zaimplementowane: Zaplecze – mapa, Złomowisko, Warsztat, Lombard Ciała (D249 – 14.11.2026, zastąpiła Kaplicę), Klucz; Lada – Upust, Okup, Szał, Łaska, Kwarc, Granat; reszta NOT YET) · M7 (zaimplementowane: Trofea, Haki, Piec, specjalne Trofea, Klepsydra, ekran Hakowni – §2.7) · **Kanon:** `../DECYZJE.md` Z1–Z7, C6, M8, P2–P3, P5, O6, K1, L3, S6, D6, D9, D14, D14b, D14c, D1, D24
**Źródła:** Kolejka ofiar v3 §7–§9; Krew i Dusze v3 2.3, 2.6, 4.2–4.3; Lata v3 4.1, 3.6; Maszyny v3 §4–§5; Koperty v2 (Lichwa, Demon Pamięta); Perki §4 (Chapel Key, Master's Workshop); Piwnica v4 §5, §7.
**Liczby robocze** – `data/balance.json → backroom`, `counter`; `data/rooms/*.tres`, `data/counter_items.json` (formuły cen), `data/sacrifices.json` (Lombard Ciała, D249); staty `build_sand_mult`, `souls_to_sand_mult`, `quiet_sand_pct`, `ransom_cap`, `backroom_upgrade_price_mult`.

---

## 1. Idea w jednym akapicie

Zabity zostawia czasem **Trofeum** (`+1 TROPHY` nad Maszyną) – ząb, maskę, pukiel – które trafia na **tacę w Hakowni (max 4)**; piąte automatycznie spala najstarsze. Trofeum można **powiesić** na Haku (+5% Krwi ze wszystkich zabójstw do końca życia; start 2 Haki, max 5) albo **spalić** w Piecu (+0:10 piasku **w limicie zabójstw C3** – 15 s / 60 s dzielone z zabójstwami; P-050 A + P-052 B, D83, ROBOCZE; wcześniej +0:20 w limicie, a przed nim P-044 B +0:05 bez limitu). Zabity Szczególny zostawia **specjalne Trofeum** z własnym efektem po spaleniu; zabity Naznaczony (Wyrok II+) zostawia **Klepsydrę** (+2 lata, nie da się powiesić). **Zaplecze** (`ROOMS`) to mapa pomieszczeń, gdzie czas **płynie**: od startu Chór, Alembik, Hakownia, Piec; do zbudowania Złomowisko (`BUILD`, 60 Krwi + 15 Dusz); za kluczem Warsztat (koszt budowy Maszyn w piasku −15% do końca życia – D14b) ; od startu także **Lombard Ciała** (D249: sprzedaż 12 części ciała + Głowy za piasek, kary do końca życia). **Klucz** z Karty Losu to jeden przedmiot z wyborem przy użyciu (D1): otworzyć zamknięte pomieszczenie **albo** +1 Gniazdo do końca życia; gdy wszystko otwarte, nadal można wziąć Gniazdo; „+1 rok” tylko jako trzecia opcja, gdy gracz nie chce żadnego. **Lada Demona** (`DEMON`, czas **stoi**) sprzedaje za Krew (Upust, kucie pierścienia = Tłum, Szał, Kwarc, Kat), za Dusze (Okup, Sito, Łaska, Granat, Spowiednik) i za Lata (Pieczęć, Zerwanie Kajdan, Ostatnia Szansa). Ruletka o lata – poza MVP (D9, `POZA_MVP.md` P2).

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

Przepływ: `trophy_dropped` → znacznik `+1 TROPHY` nad Maszyną (zwykłe ramka `blood`, specjalne `alarm` + wykrzyknik) → taca w Hakowni (`TRAY 3/4`). Taca pełna + nowe: **najstarsze** spala się samo z efektem spalenia; komunikat `TRAY FULL · TOOTH BURNT · +0:15` (liczba = piasek faktycznie dodany po limicie C3 – `trophy_burnt.sand_s`) (specjalne też – z własnym efektem).

| Wybór | Gdzie | Efekt |
| --- | --- | --- |
| Powieś (`HANG`) | wolny Hak | +5% Krwi z każdego zabójstwa do końca życia (do sumy premii) |
| Spal (`BURN`) | Piec | zwykłe +0:10 (`trophies.burn_sand_s`, P-052 B) w limicie C3 (`trophies.burn_kill_capped`, P-050 A) – podgląd pokazuje piasek po limicie; specjalne wg tabeli |
| Zdejmij i spal (`UNHOOK → BURN`) | Hak → Piec | efekt spalenia, tracisz +5% |
| Klepsydra Naznaczonego | tylko Piec | +2 lata |

Haki: start **2**, kolejne **50 / 100 / 150 Krwi**, max **5** (+25%). Reset co życie. HUD: `HOOKS 1/2`, `TRAY 3/4`.

Specjalne Trofea:

| Szczególny | Trofeum | EN | Spalenie | Powieszenie |
| --- | --- | --- | --- | --- |
| Zegarmistrz | Zegar | THE WATCH | +0:15 piasku (`trophies.special.clock_sand_s`, P-052 B; w limicie C3) | +5% jak zwykłe |
| Kowal | Młot | THE HAMMER | 15 Złomu | +5% |
| Lichwiarz | Sakiewka | THE PURSE | 100 Krwi | +5% |
| Hazardzista | Talia | THE DECK | darmowa Koperta (gracz wybiera rodzaj ze sklepu; Czarna też; nie podnosi licznika ceny – ROBOCZE) | +5% |
| Kapłan | Różaniec | THE ROSARY | jeden Ocalony z Chóru → pomocnik za darmo (wybór i klasa gracza) | +5% |
| Naznaczony | Klepsydra | THE HOURGLASS | +2 lata | **nie da się** |

**Blizna ze spalenia (D6, ROBOCZE):** spalenie Trofeum **Szczególnego** (5 rodzajów: Zegar, Młot, Sakiewka, Talia, Różaniec – **nie** Klepsydra Naznaczonego, P-049, D83) daje **z szansą 50% (ROBOCZE, D6b)** dodatkowo **+1 Bliznę** (krótkie `+1` nad Piecem, bez licznika w HUD). To jedno z dwóch bardzo rzadkich źródeł Blizn w trakcie życia (drugie: Alembik – Onyks/Opal, `06`); wzór Blizn za życie dobiera Analityk po M3.

### 2.2 Zaplecze – mapa (Z3)

| Rodzaj | Pomieszczenia | Jak się dostaje | Czas |
| --- | --- | --- | --- |
| Od startu | **Chór** (`choir`), **Alembik** (`alembic`), **Hakownia** (`hooks`) z **Piecem** (`furnace`), **Lombard Ciała** (`pawnshop`, D249 – nazwa robocza) | są; waluty kupują ulepszenia (miejsca, kotły, Haki); w Lombardu Ciała sprzedaje się części ciała | płynie |
| Do zbudowania | **Złomowisko** (`scrapyard`) | jeden przycisk `BUILD · 60 BLOOD + 15 SOULS`; bez schematu; 5 Złomu / min | płynie |
| Za kluczem | **Warsztat** (`workshop`) | tylko klucz (albo efekt `room_open_start`); bez schematu i budowy. Kaplica (`chapel`) usunięta – D249 | płynie |
| Próg (`threshold`) | czekający Ocaleni | zawsze | – |

Wejście: zakładka `ROOMS` w prawym panelu → mapa (`ScreenBackroom`); klik pomieszczenia → ekran pomieszczenia; Esc wraca. Rama, prawy panel zostają. Demon na dolnym pasku znika na Zapleczu i Ladzie.

Złomowisko: po `BUILD` licznik `+5 IN 0:42`; Master's Workshop (zbieg): zbudowane od startu, „budowle −30%” → cena kotłów/miejsc/Haków −30% (ROBOCZE przemapowanie).

Warsztat (D14b): po otwarciu **koszt budowy Maszyn w piasku −15% do końca życia** (stat `build_sand_mult` 0.85; dotyczy tylko piasku – waluty i Złom bez zmian). **P-036 (D83 2026-11-04):** zniżka obejmuje także **piasek schematów** na Stole (tier II/III; tier I ma 0 – P-032) – stat `schematic_sand_mult` 0.85 (`backroom.workshop_schematic_sand_mult`); Palec z Lombardu Ciała na schematy nie działa (osobny stat). Nic nie produkuje, nie ma licznika; na mapie po otwarciu plakietka `WORKSHOP · BUILD −15% SAND`. Dawne „Warsztat produkuje Mechanizm” (Kolejka v3) i „5 Złomu / min” (robocze z D14) – **nieaktualne**; Mechanizm usunięty (D14, D14c). Krew i Dusze 4.3 podawało dodatkowy koszt (125 Krwi + 25 Dusz) – **nieaktualne**, Kolejka v3: tylko klucz.

### 2.3 Klucze (Z4, D1)

1. Źródło: Karta Losu `KEY` (`THE KEY`, rz. 7, Czarna). Karta daje **+1 klucz** do licznika; sama niczego nie otwiera.
2. Licznik `KEYS n` w prawym panelu i na mapie. **Jeden rodzaj Klucza** – o tym, na co idzie, decyduje gracz przy użyciu.
3. Użycie (D1): klik `KEYS n` w panelu albo kłódki na mapie → okno wyboru z 2–3 opcjami:
   - `OPEN · WORKSHOP` – otwiera Warsztat do końca życia (opcja widoczna tylko, gdy jeszcze zamknięty; `OPEN · CHAPEL` usunięte – D249);
   - `+1 SLOT` – +1 Gniazdo do końca życia (zawsze dostępne; może przekroczyć limit Gniazd z perków, ale nie liczbę miejsc na posadzce – `03`);
   - `+1 YEAR` – **tylko** gdy gracz nie chce żadnego z powyższych (trzecia opcja, zawsze widoczna, ale podrzędna – mniejszy przycisk).
   Klik kłódki na mapie otwiera to samo okno z podświetloną opcją tego pomieszczenia.
4. Następne życie: pomieszczenia zamknięte od nowa, Gniazda wracają do bazy (chyba że perk).
5. Gdy Warsztat otwarty: w oknie zostają `+1 SLOT` i `+1 YEAR`. Karta `KEY` **nie zamienia się** w `+1 YEAR` – zawsze daje klucz.
6. Perki: Chapel Key (zbieg Kreślarz+Ofiary) od D249 nie otwiera pomieszczenia – daje +50% piasku za pierwszą sprzedaną część w życiu (stat `sacrifice_first_sand_mult`, przeróbka – Projektant); Warsztat od startu – perk w gałęzi Maszyn (do dopisania, ROBOCZE: zamiast/obok Careful Hands – zgłoszone).
7. Klucz jest zużywany dopiero po potwierdzeniu wyboru; Esc w oknie wyboru nie zużywa klucza.

### 2.4 Lombard Ciała – sprzedaż części ciała (D249; zastępuje Kaplicę / Pokój Ofiary Z5)

Decyzja gracza: „Gracz wybiera, czy sprzedać kawałek siebie za piasek teraz, bo kara zostaje do końca życia i się sumuje” – w ostatniej chwili ratunek, wcześnie inwestycja w czas.

Pomieszczenie `pawnshop` (`kind start` – otwarte od startu, bez Klucza; nazwa robocza „Flesh Pawnshop” / „Lombard Ciała”, do potwierdzenia). Liczby ROBOCZE w `balance.json → backroom.sacrifice.<part>` (`count`, `sand_s`, `value`), definicje w `data/sacrifices.json`.

| Część | EN | Sztuk | Piasek za sztukę | Kara za sztukę (do końca życia, sumuje się) | W kodzie |
| --- | --- | --- | --- | --- | --- |
| Palec | FINGER | 4 | +0:30 | piasek budowy Maszyn +10% (tylko piasek budowy – Q-084b) | `build_sand_mult` op `layer` 1.1 (mnożąco z Warsztatem i między sobą: 4 palce 1.1⁴ ≈ 1.46) |
| Ucho | EAR | 2 | +0:45 | okno Passy −20% (D74) | `streak_window_s` mult 0.8 (2 uszy: 8 → 4,8 s) |
| Oko | EYE | 2 | +1:00 | Okup −25% siły (też kupiony wcześniej) | `souls_to_sand_mult` mult 0.75 (2 oczy ×0.5) |
| Dłoń | HAND | 2 | +1:30 | pomocnicy pracują 15% wolniej (D241 – bez zabierania miejsc) | `helper_machine_speed_mult` mult 0.85 (2 dłonie ×0.7) |
| Noga | LEG | 2 | +2:00 | Maszyny wolniej o 10% (czas cyklu) | `machine_cycle_mult` mult 1.1 (2 nogi ×1.2) |
| Głowa | HEAD | 1 | +10:00 | brak statu – zamyka resztę (patrz niżej) | `head: true`, bez efektu |

1. Dowolna kolejność; każda sztuka raz na życie. Kary to osobne źródła na sztukę (`sacrifice:<part>:<n>`, n od 1) – sumują się wzorem `perki/00` §5.3 (`mult` → odchylenia dodane, `layer` → iloczyn).
2. **Pierwsza sprzedana część w życiu**: piasek × stat `sacrifice_first_sand_mult` (baza 1.0; Chapel Key → +50%). Dotyczy też Głowy, jeśli idzie pierwsza.
3. **Głowa, gdy zostały inne części** → piasek +10:00, postać żyje, pozostałe części **zamknięte do końca życia** (`why_disabled: head_gone`).
4. **Głowa jako ostatnia** (oddane wszystkie 12 pozostałych sztuk) → **śmierć**: bez piasku, kwestia demona `DEMON_BODY_GONE`, `GameAPI.end_life(body_gone)` – zwykłe podsumowanie i Blizny jak przy każdej śmierci; dymki demona przechodzą na kolejne życie jak po `sand_out`.
5. **Została sama Głowa** (oddane 12 sztuk, Głowa nie) → znacznik `head_only`: zdarzenie `head_only_reached`, pole podsumowania `head_only`, trwały licznik `Meta.totals.head_only` (+1 na życie). Nagroda poza MVP (P29 – najpewniej osiągnięcie Steam).
6. **Bez Lat** za części (D249; dawne `years.chapel_years_each` usunięte).
7. Karta części pokazuje piasek (z premią pierwszej części) i karę „przed → po” w liczbach przed `GIVE` (F9); przy Głowie jako ostatniej – wprost, że to śmierć (`preview.fatal`). Plakietka kary w HUD na sztukę (ikona z tooltipem). Krew ograniczona: ikony z opatrunkiem, bez rozbryzgu.

### 2.5 Lada Demona (Z6, Z7, C6, L3)

Bez pauzy (D237 – czas leci zawsze; wcześniej pauza `counter`). Demon na środku, po lewej Krew, po prawej Dusze, na ladzie Lata. Klik przedmiotu → demon mówi, karta z ceną, `BUY`. Wszystkie ceny liczbami przed zakupem (F9).

| Dział | Pozycja | EN | Waluta | Efekt | Cena | Limit / wzrost |
| --- | --- | --- | --- | --- | --- | --- |
| Krew | Upust | BLEED OUT | Krew | +0:15 | 10% posiadanej (min 25) | +20 pp za zakup (D78; było +5 pp) |
| Krew | Kucie pierścienia (Tłum) | FORGE A RING (`crowd`) | Krew | następny poziom Tłumu: +1 pierścień (`ring_forged` – wbicie w ścianę z iskrami), fala, interwał, wycena (`data/chute_upgrades.json`) | 40 / 80 / 160 / 320 (= `chute.ring_prices`, D28) | 4 poziomy; po max `limit` (Z08, D207, D220 – ROBOCZE: kucie = poziom Tłumu, jak dotychczasowy `RING n`) |
| ~~Krew~~ | ~~Danina~~ | ~~TRIBUTE~~ | | **usunięta (D223)** – jedna Danina = cykliczne żądanie demona (Z24) | | |
| Krew | Szał | FRENZY | Krew | wybrana Maszyna 50% szybciej przez 0:30 | 120 (D192, 09.11; było 40) | ta sama Maszyna: odświeża; różne Maszyny: osobno |
| Krew | Kwarc | QUARTZ | Krew | +1 Kwarc | 75 | oferta 2 szt. (Kwarc/Granat), odnawia się co 5:00 |
| Krew | Kat do wynajęcia | EXECUTIONER FOR HIRE | Krew | pomocnik | 100 | ×1,5 za każdy najem; why `no_free_machine` bez wolnej Maszyny rodziny (feedback 14.11) |
| Krew | +1 miejsce | +1 SLOT (`floor_slot`) | Krew | +1 miejsce na Maszynę na posadzce (efekt `add_floor_slot`) | 120 (`counter.floor_slot_cost`) | ×1,5 za zakup; do `backroom.key_slot_max_spots` (15) **łącznie z Kluczem** – why `floor_full` (feedback 14.11, pkt C – ROBOCZE) |
| Krew | Puszczanie Krwi | BLOODLETTING (`bloodletting`) | Krew | piasek 3% wolniej do końca życia (`sand_rate_mult` × 0,97 za poziom, źródło `counter:bloodletting:<n>`) | 200 | ×1,8; max 5 (Z14 L2 – ROBOCZE; nazwa PL „Upust” zajęta przez BLEED OUT) |
| Krew | Fiolka Godziny | HOUR VIAL (`hour_vial`, D256 T1) | Krew | +0:30 piasku (`add_sand_instant`, poza limitem zabójstw) | 100 (`counter.hour_vial_cost`) | ×1,5 (100, 150, 225, 340, 505, 760); max 6 na życie (`hour_vial_limit`) – ROBOCZE |
| Krew | Godzina na Kredyt | HOUR ON CREDIT (`credit_hour`, D256 T4) | – (0 Krwi) | +1:00 piasku teraz; **następne 2 Daniny +50%** (efekt `sand_on_credit` – dług `TributeSystem.debt`) | 0 (`counter.credit_cost`) | max 2 na życie; `debt_active`, gdy dług trwa (także z Długiej Nocy); `no_tribute`, gdy Danina wyłączona – ROBOCZE (sekcja „blood” robocza – pozycja neutralna) |
| Krew | Prasa Krwi | BLOOD PRESS (`press`) | Krew → Dusze | +50 Dusz | 150 | ×1,25; **po odblokowaniu** (`counter_item_unlock press` – węzeł NOTABLE drzewka, Projektant) (Z14 L1 – ROBOCZE) |
| Krew | Hartowanie | TEMPER (`temper`, cel Maszyna) | Krew | wskazana Maszyna +8% tempa na poziom (`machines.temper_speed_step`) | 120 / 240 / 480 (`counter.temper_prices`, wg poziomu tej Maszyny) | 3 poziomy na Maszynę; **po odblokowaniu** (`counter_item_unlock temper`) (Z14 L3 – ROBOCZE) |
| Dusze | Okup | RANSOM | Dusze | piasek 5% wolniej | 25 / 50 / 100 (dalej 200 / 400 / 800 / 1 200 / 1 600 – ROBOCZE, M10 D145 / P-069 A) | max 3 (−15%) przy bazie `ransom_cap`; węzły drzewka Maszyny (ŁAŃCUCH OKUPU) do 8 (−40%); Cichy Piasek ma własny limit −4% (D8c) |
| Dusze | Łaska | GRACE | Dusze | Próby +20 pkt przeżycia przez 0:30 | 40 | odświeża |
| Dusze | Knot Duszy | SOUL WICK (`soul_wick`, D256 T2) | Dusze | +0:30 piasku (`add_sand_instant`, poza limitem zabójstw) | 60 (`counter.soul_wick_cost`) | ×1,5 (60, 90, 135, 205, 305, 455); max 6 na życie – ROBOCZE |
| Dusze | Granat | GARNET | Dusze | +1 Granat | 150 | jw. oferta |
| Dusze | Spowiednik do wynajęcia | CONFESSOR FOR HIRE | Dusze | pomocnik | 100 | ×1,5 |
| Dusze | Sito | SIEVE (`sieve`) | Dusze | następny poziom Sita: wycena, rzadcy, Lekcy, interwał | 50 / 100 / 200 / 400 | 4 poziomy (Z08, D220) |
| Lata | Pieczęć | THE SEAL | Lata | blokuje najbliższe Kajdany (próg mija bez kary); przy progu z 2 Kajdanami blokuje **jedne z dwóch** – gracz wybiera które (D24) | 5 (D24) | nie działa na Ostatnie Kajdany; jedna aktywna naraz |
| Lata | Zerwanie Kajdan | BREAK THE SHACKLE | Lata | zdejmuje jedne wybrane aktywne Kajdany | 12 | nie Ostatnie |
| Lata | Ostatnia Szansa | LAST CHANCE | Lata | przy 0:00 wracasz z 1:00 | 12 | raz na życie (perk: 2); dostępna też w alarmie z panelu |
| Lata | Reroll oferty schematów | – | Lata | na ekranie oferty (`ScreenDemonOffer`), nie na Ladzie | 3, +1 za użycie (ROBOCZE) | – |

Feedback 14.11.2026 (decyzja autora): **bez** Stołka (+1 miejsce pomocnika – pomocnicy nie mają limitu, `07` §2.2) i bez Lat za Krew; Latarnia (+1 miejsce Chóru za Dusze) – nie dodana, bo to samo daje istniejący `choir_buy_seat` (Z15: stat `choir_slots_add` max 3). Haki: stat `hooks_add` (Z6) dokłada Haki na start w limicie `trophies.hooks_max`.

Mnożniki cen: Lichwa (Kajdany) +25%; Demon Pamięta +25% przez 1:00; Krąg VI: ceny w latach +25%. Loaded Help – poza MVP (D2); Łaska bez zniżki perkowej.

**D256 (decyzja autora 15.11.2026 (D255+)) – czas za waluty:** Fiolka, Knot i Kredyt to wlewy skończone (twardy limit na życie, cena rosnąca ×1,5), nie zmieniają `sand_rate_mult` i **nie liczą się do limitu zabójstw** (`Hourglass.add_sand`, D228). Kolejność `why` w Ladzie bez zmian: `not_yet` → `locked` → `limit` → powody typu (`no_tribute`, `debt_active`) → `sold_out` → `no_target` → `no_currency`. Piasek kupiony na Ladzie (Upust, Fiolka, Knot, Kredyt) liczy `run.counter.sand_bought_s`.

Boosty działają **na czas** (Szał, Łaska): żeton pod klepsydrą z licznikiem; licznik stoi w pauzie.

### 2.6 Reguły dla kodu (M4)

**Zaplecze (`BackroomSystem`, `Run.backroom`).**
1. Start życia (`Run.start_floor`, po perkach): `kind start` (Chór, Alembik, Hakownia, Piec, Lombard Ciała) → `open`; `kind build` (Złomowisko) → `buildable`, albo `built` przy fladze `room_scrapyard_built_at_start` (Master's Workshop) / efekcie `room_prebuilt`; `kind key` (Warsztat) → `locked`, albo `open` przy `room_open_start` (zdarzenie `room_opened {by: perk}`).
2. `build_room {room}`: koszt `build_cost × backroom_upgrade_price_mult` (do 5) – Złomowisko 60 Krwi + 15 Dusz (Master's Workshop ×0.7 → 40 + 10); odmowy `built`, `no_blood`, `no_souls`.
3. Produkcja: pomieszczenie z `produce` po zbudowaniu co `every_s` (60 s) czasu życia bez pauz → `Run.earn(scrap, 5, room:scrapyard)` + `room_produced`. Licznik od chwili zbudowania; w pauzie stoi.
4. Otwarcie/zbudowanie nakłada `on_open_effects` ze źródłem `room:<id>` do końca życia; Warsztat: `stat_mod build_sand_mult mult 0.85` z żetonem `UI_WORKSHOP_DISCOUNT` (D14b) – koszt piasku każdej budowy (akcja `build_machine.cost.sand_s`) ×0,85 (0:20 → 0:17) + `stat_mod schematic_sand_mult mult 0.85` bez żetonu (P-036) – piasek schematu (akcja `buy_schematic.cost.sand_s`) ×0,85 (1:15 → 1:03,75).
5. Klucz (`use_key {target}`, D1): cele = zamknięte pomieszczenia `kind key` + `slot` + `year`. Pomieszczenie → `open` do końca życia + efekty; `slot` → `Run.slots_total += 1` (ponad limit perków; odmowa `floor_full`, gdy `slots_total ≥ min(backroom.key_slot_max_spots, 15)`); `year` → `not_yet` do M9 (typ `add_years` planned). Klucz zużyty dopiero w `decide` – `CANCEL` w `KeyChoicePopup` nie woła akcji. Gniazda z Klucza i otwarte pomieszczenia wracają do bazy przy nowym życiu.
6. Lombard Ciała (`sacrifice {part}`, D249): akcja na rodzaj części, póki zostały sztuki (`preview {sand_s, left, count, head, fatal}`); odmowy `unknown`, `room_closed` (tylko przy nadpisaniu danych), `head_gone`, `already`. Sztuka: `Hourglass.add_sand(sand_for(part), sacrifice)` (nie zabójstwo – poza limitem C3; `sand_for` = `sand_s` × `sacrifice_first_sand_mult` przy pierwszej części w życiu, 0 przy Głowie jako ostatniej), efekt kary z `data/sacrifices.json` (`count`, `sand_s`, `effect.value` = ścieżki do `balance.json → backroom.sacrifice.<part>` – `--override` działa, Q-090) ze źródłem `sacrifice:<part>:<n>` i żetonem `kind: bad`; `body_part_sacrificed {part, index, left, count, head, fatal, first, sand_s, stat, op, value, before, after}`; po Oku przeliczany Okup. Ostatnia sztuka poza Głową → `head_only_reached` + `Meta.totals.head_only`. Głowa jako ostatnia → `DEMON_BODY_GONE` + `end_life(body_gone)` (w środku `decide`). Bez Lat.
7. Ekrany: `open_backroom` (bez pauzy), `open_room {room}` tylko z mapy (szczyt stosu `backroom`): Lombard Ciała i Złomowisko (M4), Chór/Alembik/Hakownia/Piec → `not_yet` (UI: `room_stub`), Warsztat – bez ekranu (`no_room_screen`).

**Lada (`CounterSystem`, `Run.counter`).**
8. `open_counter` → ekran na stosie `Run.screens` bez pauzy (D237); `close_screen` zdejmuje. Zakupy (`buy_counter`) nie wymagają otwartej Lady (boty), UI woła je z ekranu Lady.
9. Pozycje i formuły: `data/counter_items.json` (liczby = ścieżki w `balance.json → counter`). Upust: `max(25, do 5(Krew × (0.10 + 0.20 × zakupy)))` (D78, `counter.discount_step_pp`) → `+0:15` (`sand_added {source: counter:discount}`, poza limitem zabójstw). Okup: ceny `counter.ransom_prices` `[25, 50, 100, 200, 400, 800, 1200, 1600]` (M10: 6 stopni, P-069 A: 8 – ROBOCZE), każdy stopień −5% tempa, łącznie ≤ stat `ransom_cap` (baza 0.15; od M9 zakres 0–0.30, od P-069 A 0–0.40 – Kajdany obniżają, węzły drzewka podnoszą; liczba stopni = max / `ransom_step`); tempo = `1 − min(0.05 × n, 0.15) × souls_to_sand_mult` (`Hourglass.push_rate_mult(&"ransom")`, podmiana); Cichy Piasek (M8) osobno: `rate × (1 − quiet_sand_pct)`, max 0.04 (D8c). Szał: 120 Krwi (D192, 09.11 – zatwierdzone, było 40; cena rosnąca z zakupami – M13), akcja per Maszyna (`machine`), `machine_boost_timed` ×1,5 tempa pracy przez 30 s (licznik stoi w pauzie; ta sama Maszyna odświeża, różne – osobno). Łaska: 40 Dusz (stała – Loaded Help poza MVP), `timed_stat_mod trial_survive_add +20` przez 30 s (źródło `counter:grace`, odświeża). Kwarc 75 Krwi / Granat 150 Dusz z oferty 2+2, odnowienie co 300 s czasu życia.
10. Pozycja z efektem `planned` (najem Kata/Spowiednika, Pieczęć, Zerwanie, Ostatnia Szansa) = `not_yet` – widoczna z ceną liczbą, niekupowalna. Kolejność odmów: `not_yet` → `locked` → `limit` → `sold_out` → `no_target` → `no_currency`.
11. Wszystko zerowane na start życia (zakupy, oferta, Okup, licznik odnowienia).

### 2.7 Reguły dla kodu (M7 – `TrophySystem`, `Run.trophies`)

Decyzja gracza: **powiesić (Krew na resztę życia) czy spalić (czas teraz / efekt specjalny)** – i kiedy zajrzeć do Hakowni, zanim taca sama spali najstarsze.

1. **Źródła** (`ResolveSystem._kill`, strumień `loot`): Szczególny → zawsze jego specjalne Trofeum (`VictimDef.trophy_special`); Naznaczony w Wyroku tier ≥ `trophies.marked_min_tier` (2) → `marked_hourglass` **zamiast** zwykłego rzutu (ROBOCZE, D83 – brief M7 Q4; §2.1 „dodatkowo” nie obowiązuje); inaczej rzut `MachineDef.trophy_chance` + `trophy_chance_add` (+ Kat 10 pkt w Próbie), cap `trophy_chance_cap`. „Nic” (zła waluta) → nigdy. Każde Trofeum: `trophy_dropped {kind}` (licznik schematów) → `TrophySystem.add` → `trophy_added`.
2. **Taca:** pojemność stat `tray_max` (4). Przy pełnej nowe Trofeum najpierw spala **najstarsze** z jego efektem (`trophy_auto_burnt` + `trophy_burnt {auto: true}`; specjalne też – Różaniec/Klepsydra działają normalnie). Plakietka: `unseen` (nowe) i `unseen_special` – zerowane przy `screen_opened {id: hooks}` (Hakownia albo Piec – Piec otwiera ekran Hakowni).
3. **Haki:** `trophies.hooks_start` 2 + kupione `hook_costs` 50/100/150 Krwi do `hooks_max` 5 (bez `backroom_upgrade_price_mult` – ROBOCZE, jak miejsca Chóru w M6). Powieszenie (`trophy_hang`) tylko rodzaj z `hang: true` i wolny Hak (`cant_hang`, `no_hook`). Premia = stat `hook_bonus_each` (0,05) × powieszone → do **sumy premii Krwi** (`ResolveSystem`, Wyrok i Próba, tylko Krew).
4. **Model premii** (`resolve.bonus_model`, ROBOCZE `additive`): `łup = wycena × rodzina × loot_mult × (1 + Passa + Haki + Kat + Grzech + Granat + Kołowrót) × blood_mult…` (mechaniki/02 §2.3 – Granat w sumie; kamień M7 §2 sugerował Granat jako mnożnik – rozjazd, KOLEJKA). `multiplicative` = Π(1 + p) – tylko A/B Analityka. **P-048 (D83): zostaje `additive`, Granat w sumie; P-046: `hook_bonus` 0,05 bez zmian.** Kod M2–M6 był już addytywny – nowa jest tylko premia Haków.
5. **Piec** (`trophy_burn`, `trophy_unhang_burn` – zdjęcie i spalenie to jedna akcja): efekty `data/trophies.json → kinds.<kind>.burn` (liczby = ścieżki `balance.json → trophies.*`), źródło `trophy:<kind>`: zwykłe `add_sand_instant` `trophies.burn_sand_s` 10 s, Zegar `trophies.special.clock_sand_s` 15 s (P-052 B, D83 04.11 – wcześniej 20 / 30; ROBOCZE) – oba **w limicie C3** (`trophies.burn_kill_capped` true, P-050 A, D83; efekt dostaje `kill_capped: true` → `Hourglass.add_kill_sand`, dodaje `min(v, reszta limitu)`, przy zerze `kill_bonus_capped {source: trophy:<kind>}`; Zegar = cały pusty limit 15 s, zwykłe – dwa spalenia na okno 60 s – ROBOCZE), Młot `add_scrap` 15, Sakiewka `add_blood` 100 (do Wagi), Talia `free_envelope` 1 (`Run.free_envelopes`, użycie M8), Różaniec `choir_to_helper_free` (+1 wybór `rosary_pick {member, class}` – członek Chóru z miejsca zwykłego → pomocnik za darmo; Chór bez zwykłych członków → `rosary_fallback_sand_s` 20 s od razu – ROBOCZE; wybór czeka do końca życia, `helpers_full` blokuje), Klepsydra `add_years` 2.
6. **Blizna:** `trophy_burnt {from_special: true}` (rodzaj z `from_special` w `data/trophies.json` – 5 Trofeów Szczególnych; Klepsydra Naznaczonego ma `special: true`, ale `from_special: false` – P-049, D83) → `life.scar_sources` `trophy_special` z szansą 0,5 (D6b, ROBOCZE; strumień `scars`), także przy auto-spaleniu. Szansa do sweepów: `--override=life.scar_sources.trophy_special.chance=0.1` (Q-139 d – pole elementu listy po `id` albo indeksie, reszta listy bez zmian).
7. **Zdjęcie i spalenie** (`trophy_unhang_burn`, P-046 – bez zmian, D83): pełny efekt spalenia × `trophies.unhang_burn_mult` (1.0 – P-050: w limicie bez znaczenia; nadpisanie Analityka, Q-139 b – np. 0,5 = połowa); podgląd akcji (`preview.effect`) i `trophy_burnt.effect` pokazują liczby po mnożniku; `trophy_burnt.unhung` true (Q-139 c).
8. **Podgląd po limicie C3 (F9 – UI = kod, P-050 A):** `TrophySystem.burn_preview(kind, unhung)` liczy piasek z `add_sand_instant` z `burn_effects` tak jak wykonanie w tym samym ticku: efekt z `kill_capped` dostaje `min(v, reszta)`, reszta = `Hourglass.kill_cap_left_s()` (stat `kill_bonus_cap_s_per_min` − suma okna `kill_bonus_window_s`; kolejne efekty jednego spalenia zmniejszają resztę). Wynik: `sand_s` (faktycznie wejdzie), `sand_requested_s` (przed limitem), `sand_capped` (bool), `sand_capped_s` (ile ucięte), `kill_capped`, `kill_cap_left_s`. Te pola są w `preview` akcji `trophy_burn`/`trophy_unhang_burn`, w `trophy_json(t).burn_preview` (taca i Haki – Hak liczony jako „zdejmij i spal”) i w `trophy_burnt`/`trophy_auto_burnt` (`sand_s`, `sand_requested_s`, `sand_capped`). Różaniec (`fallback_sand_s`) nie jest w podglądzie piasku – działa tylko przy pustym Chórze i jest poza limitem.
9. **Kwarc w Pokucie a limit (Q-142 → P-051 A, D83 04.11):** `crystals.quartz_penance_capped` domyślnie `true` – piasek Kwarcu z Pokuty liczy się do limitu C3 zabójstw (dzielony z zabójstwami, Piecem i Zegarem; `false` = stara zasada, poza limitem – tylko nadpisanie Analityka). `true` → `ResolveSystem._crystal_on_spare` dodaje `sand_per_victim_s` przez `Hourglass.add_kill_sand` (źródło `crystal:<id>`); `victim_spared.crystal_sand_s` = faktycznie dodane (0 przy wyczerpanym limicie).
8. Wszystko na jedno życie (nowy system przy starcie). Hakownia **bez pauzy**.

---

## 3. Przypadki brzegowe i interakcje

- **Taca pełna, spalane najstarsze = Klepsydra Naznaczonego:** +2 lata automatycznie (zgodnie z zasadą). Gracz dostaje toast `TRAY FULL · HOURGLASS BURNT · +2 YEARS`.
- **Talia spalona automatycznie:** darmowa Koperta czeka jako żeton `FREE ENVELOPE` w zakładce `ENVELOPES` do użycia (ROBOCZE).
- **Różaniec spalony automatycznie przy pustym Chórze:** efekt przepada (toast `ROSARY BURNT · NO ONE TO FREE`) – ROBOCZE; alternatywa: żeton do użycia później.
- **Piec przy wyczerpanym limicie C3 (P-050 A):** spalenie jest zawsze dozwolone (efekty nie-piaskowe działają w całości), piasek = 0 i `kill_bonus_capped {source: trophy:<kind>}`; podgląd pokazuje `+0:00` z `sand_capped: true` przed decyzją. Auto-spalenie piątego Trofeum też w limicie. Okno 60 s liczy czas życia bez pauz, więc Hakownia (bez pauzy) nie „odnawia” limitu szybciej niż gra.
- **Hak zdjęty:** Trofeum wraca na tacę? **Nie** – „zdejmij i spal” to jedna akcja (Hak → Piec). Nie ma zdjęcia bez spalenia.
- **+5% a Niewinny/Szczególny zabity:** liczy się normalnie.
- **Pieczęć kupiona, a próg daje 2 Kajdany (75%):** Pieczęć blokuje **jedne z dwóch** – na ekranie Kajdan gracz wybiera, które Kajdany zdjąć Pieczęcią, drugie przyjmuje normalnie (D24).
- **Zerwanie Kajdan przy 0 aktywnych:** nieaktywne.
- **Upust a Demon Pamięta:** procent ×1,25.
- **Tłum/Sito w Ladzie (Z08):** Lada pauzuje – zakup pierścienia już nie w biegu przy Zsypie; cena = koszt następnego poziomu (`price.mode` `chute_level`), max poziom = `limit`; Lichwa / Demon Pamięta mnożą też te ceny (`price_mult_all`). Nowy pierścień pusty do następnej fali (D204).
- **Oferta kryształów a kupienie obu:** puste do odnowienia (`NEW IN 3:12`).
- **Lada w alarmie:** dostępna (pauza), Ostatnia Szansa widoczna na ladzie i w panelu – ten sam zakup.
- **Karta KEY:** w oknie wyboru `OPEN · WORKSHOP` (gdy zamknięty), `+1 SLOT`, `+1 YEAR`; Warsztat otwarty → `+1 SLOT` albo `+1 YEAR` (D1). Lombard Ciała nie wymaga Klucza (D249).
- **Klucz a Gniazda na limicie z perków:** `+1 SLOT` działa ponad limit perkowy; blokuje tylko fizyczny brak miejsca na posadzce (15) – wtedy opcja wyszarzona z powodem `FLOOR FULL`.
- **Warsztat a Palce z Lombardu Ciała:** mnożniki się składają (×1,1 na palec × 0,85 – op `layer`; 1 palec: ×0,935, 4 palce: ×1,24). Palec dotyczy tylko piasku budowy (decyzja autora 2026-11-03) – waluty i Złom bez zmian.
- **Głowa w Lombardu Ciała:** jako nie-ostatnia zamyka resztę (`head_gone`); jako ostatnia kończy życie w środku `decide` (`life_ended {reason: body_gone}` przed zwrotem akcji). Boty domyślnie nie oddają Głowy (`BotBase.allow_head`).
- **Ten sam tick:** sprzedaż przy 0:00 piasku (przed `LifeSystem` w kolejnym ticku) ratuje życie jak każdy przyrost piasku.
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
- **Mapa Zaplecza** (`ScreenBackroom`): plan pomieszczeń w stylu Piwnicy; Chór, Alembik, Hakownia+Piec, Złomowisko (`BUILD` z ceną / `+5 IN 0:42`), Warsztat jako ciemna sylwetka z kłódką (`USE A KEY` / `LOCKED · NEED A KEY`), Próg z czekającymi, licznik `KEYS 1` (klik → okno wyboru Klucza, D1; `13` §UI).
- **Hakownia** (`RoomHooks`): belka z Hakami (`HOOKS 2/2 · +10%` – suma 2 powieszonych × 5%, puste mocowania z ceną `50 BLOOD`), taca `TRAY 3/4` z Trofeami (specjalne z wykrzyknikiem i tooltipem efektu), Piec z płomieniem; klik Trofeum → `HANG` / `BURN · +0:15` (liczba = `preview.sand_s` akcji `trophy_burn` – po limicie C3; gdy `preview.sand_capped`, obok ucięta część, np. `+0:15 · CAP` / `+0:00 · CAP`, i pasek limitu z `run.trophies.kill_cap_left_s`); klik powieszonego → `UNHOOK & BURN`.
- **Lombard Ciała** (`pawnshop`, ekran `pawnshop`, D249): stół z kartami 6 rodzajów części (`FINGER 3/4 · +0:30 · BUILD SAND +10%`), licznik sztuk (`left/count`), `GIVE`; karta Głowy z ostrzeżeniem, gdy `preview.fatal`; po Głowie reszta wyszarzona (`locked_why: head_gone`); premia pierwszej części widoczna w `sand_s`. Animacja krótka, krew na stole (`_reduced`: opatrunek). Czyta `snapshot().run.backroom.sacrifices[]`, woła `sacrifice {part}`.
- **Warsztat** (`RoomWorkshop`): bez własnego ekranu – po otwarciu obiekt na mapie z plakietką `BUILD −15% SAND` i tooltipem „koszt budowy Maszyn w piasku −15% do końca życia” (D14b); w HUD mały żeton przy `SLOTS`/koszcie budowy (jak plakietki Kaplicy, ale „dobra”).
- **Okno wyboru Klucza** (`KeyChoicePopup`, D1): tytuł `USE A KEY · KEYS n`, 2–3 opcje w rzędzie (`OPEN · WORKSHOP`, `OPEN · CHAPEL`, `+1 SLOT`), pod nimi mniejszy `+1 YEAR`; `CANCEL`/Esc bez zużycia klucza; czas płynie (to Zaplecze/Piwnica).
- **Lada** (`ScreenDemonCounter`): `TIME PAUSED`, demon za ladą (reaguje spojrzeniem na klik przedmiotu), trzy strefy, karta przedmiotu z ceną i `BUY`; ceny w latach w osobnym kolorze (L6); pozycje niedostępne wyszarzone z powodem (`MAX`, `NEED 12 YEARS`, `CLOSED`).
- **Prawy panel:** `HOOKS 1/2`, `TRAY 3/4`, `KEYS 0`; żetony boostów pod klepsydrą (`FRENZY 0:21`, `GRACE 0:08`); plakietki kar Lombardu Ciała (żeton na sztukę).

---

## 5. Dane i kod

| Element | Nazwa |
| --- | --- |
| Zasoby | `TrophyDef` (`id`: `tooth/mask/lock/watch/hammer/purse/deck/rosary/marked_hourglass`, `name_key`, `is_special`, `can_hang`, `burn_effect: Dictionary`, `icon`); `RoomDef` (`id`, `kind`: `start/build/key`, `build_cost`, `upgrades: Array`); `CounterItemDef` (`id`, `section`: `blood/souls/years`, `currency`, `price_mode`: `fixed/table/percent_owned`, `price`, `prices`, `price_pct`, `price_min`, `price_step_pp`, `growth_mult`, `max_buys`, `cooldown_s`, `effect`) |
| Stan | `GameState.tray: Array[TrophyInstance]` (max 4), `hooks: Array[TrophyInstance or null]`, `hooks_total` 2, `rooms_open: Dictionary[room → bool]`, `keys: int`, `backroom.sacrificed: [{part, index, sand_s, …}]`, `head_given`, `head_only`, `counter_buys: Dictionary[item → int]`, `counter_cooldowns: Dictionary`, `seal_active: bool`, `free_envelope_tokens: int` |
| Systemy | `TrophySystem` (`drop`, `hang`, `burn`, `auto_burn`), `BackroomSystem` (pomieszczenia, klucze, Lombard Ciała), `CounterSystem` (ceny, zakupy, oferta kryształów, boosty) |
| Staty | `hook_blood_add` 0.05 × n, `machine_cost_mult`, `build_sand_mult` (Warsztat 0.85 – D14b), `slots_total` (+1 za Klucz – D1), `streak_window_s`, `souls_to_sand_mult`, `helper_slots`, `price_mult_all` (Lichwa, Demon Pamięta), `years_price_mult` (Krąg VI) |
| Sygnały | `trophy_dropped(uid, def_id, machine_id)`, `trophy_hung(uid, hook_index)`, `trophy_burnt(uid, effect, auto)`, `tray_overflow(burnt_uid)`, `hook_bought(count)`, `room_built(room)`, `room_unlocked(room, by)` (`key`/`perk`), `key_gained`, `key_used(target)` (`target`: `room_id` / `slot` / `year`), `body_part_sacrificed {part, index, left, head, fatal, sand_s, before, after}`, `head_only_reached`, `counter_opened`, `counter_bought(item, price, currency)`, `counter_offer_refreshed(items)`, `boost_started(id, duration)`, `boost_ended(id)`, `seal_bought`, `seal_consumed(stage)`, `shackle_broken(id)`, `years_wagered(stake, won, payout)` |
| GameAPI | `decide({type:"trophy", uid, action:"hang"|"burn"|"unhook_burn"})`, `decide({type:"buy_hook"})`, `decide({type:"build_room", room})`, `decide({type:"use_key", target})` (`target` ∈ {`workshop`, `"slot"`, `"year"`}; odmowy: `no_key`, `not_locked`, `floor_full`) – D1, `decide({id:"sacrifice", params:{part}})`, `decide({type:"buy_counter", item, target})`, `decide({type:"wager_years", stake})` |
| Dane | `data/trophies/*.tres` ×9, `data/rooms/{choir,alembic,hooks,furnace,scrapyard,workshop,pawnshop}.tres`, `data/counter_items.json` (13 pozycji), `data/sacrifices.json` (liczby w `balance.json → backroom.sacrifice`) |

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
| Pierwsza Lombard Ciała | `FIRST_PAWNSHOP` (`data/tutorial.json`) | „The pawnshop. Sell a piece of yourself for time. It doesn't grow back.” / „Lombard Ciała. Sprzedaj kawałek siebie za czas. Nie odrośnie.” (`TUT_FIRST_PAWNSHOP`) |

---

## 7. Co sprawdza Analityk

| Metryka | Alarm |
| --- | --- |
| `trophy_hang_vs_burn` (M7: `trophy_hung` vs `trophy_burnt {auto: false}`) | > 85% jedna opcja |
| `tray_overflow_share` – ile Trofeów spalonych automatycznie | > 50% (gracz nie zagląda) |
| `hook_value_s` – zysk z Haka vs piasek Pieca po limicie (`trophy_burnt.sand_s`, do +0:10) | Hak nigdy się nie zwraca przed śmiercią w życiach < 5 min |
| `room_visit_interval_s` | > 3 min między wizytami (Zaplecze zapomniane) |
| `scrapyard_build_minute` | zawsze < 2:00 (obowiązkowy) |
| `key_usage_share` (Warsztat / `+1 SLOT` / `+1 YEAR`) | > 80% jedno; `+1 YEAR` > 10% (gracz nie chce niczego – reszta za słaba) |
| `workshop_sand_saved_s` – piasek zaoszczędzony przez Warsztat do śmierci (budowy + `schematic_bought.sand_saved_s` – D88) | **< 0:15** w życiach > 8 min (Warsztat nie wart klucza); D88: obniżone z 0:30 (na kodzie 18–25,5 s/życie, ROBOCZE); ponowny pomiar po M6–M8 (Q-113) |
| `body_part_share` (per część z `body_part_sacrificed`), `sacrifice_sand_s` (summary), `sacrifice_sand_at_s` (`sand_s` + `life_time_s`), `head_only_rate`, `body_gone_rate` (`life_ended.reason`) | Lombard Ciała używana w > 80% żyć (za tania) / nigdy; jedna część > 60% sprzedaży; `body_gone` > 5% żyć bota zestrojonego |
| `counter_item_buy_share[id]` | pozycja < 2% zakupów (martwa) |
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
- Nagroda za `head_only` (P29, osiągnięcie Steam) – tylko znacznik w MVP.
- Mechanizm – usunięty z gry (D14, D14c); Ruletka o lata – poza MVP (D9, `POZA_MVP.md` P2).
- Warsztat produkujący Mechanizm / Złom (5 / min) – zastąpione zniżką piasku −15% (D14b).
- Wariant „Klucz tylko do pomieszczenia” i osobna karta „+1 Gniazdo rz. 7” – zastąpione jednym Kluczem z wyborem (D1).

---

## 9. Tabela decyzji

| Temat | DECYZJE.md |
| --- | --- |
| Trofea, taca 4, Haki +5%, Piec +0:20 → +0:05 (P-044 B) → +0:20 w limicie C3 (P-050 A) → +0:10 w limicie, Zegar +0:15 (P-052 B), Kwarc Pokuty w limicie C3 (P-051 A), Haki 2→5 | Z1, D83 |
| Specjalne Trofea | Z2 |
| Zaplecze: 3 rodzaje, czas płynie, Złomowisko `BUILD` | Z3 |
| Klucz uniwersalny, perki otwierające | Z4 |
| Jeden Klucz z wyborem: pomieszczenie / +1 Gniazdo / (+1 rok gdy gracz nie chce żadnego); `use_key(target)` | D1 |
| Lombard Ciała: 12 sztuk + Głowa, dowolna kolejność, śmierć po oddaniu wszystkiego (zastępuje Kaplicę Z5, D121) | D249 |
| Lada: działy, boosty na czas | Z6 |
| Krwawa Godzina (Danina z Lady usunięta – D223) | Z7, D223 |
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
| Blizna ze spalenia specjalnego Trofeum (ROBOCZE) – tylko 5 Szczególnych, nie Klepsydra (P-049) | D6, D6b, D83 |

## 10. Testy (M4)

- [x] Złomowisko 60/15 → +5 Złomu po 60 s, w pauzie stoi (`test_backroom_system.gd`)
- [x] Master's Workshop: zbudowane od startu, koszt −30%; `room_prebuilt`/`room_open_start`
- [x] Klucz: pomieszczenie do końca życia (następne życie zamknięte), `+1 SLOT` ponad perki i reset, `floor_full` przy 15, `year` `not_yet`, brak `decide` = klucz zostaje, `all_open` → tylko `slot`/`year`
- [x] Warsztat 0:20 → 0:17 w akcji `build_machine` + stały żeton; z Palcem 0.85 × 1.25
- [x] P-036: Warsztat – piasek schematu tier II/III ×0,85 w `buy_schematic.cost` i pobraniu, tier I 0, waluty/Złom bez zmian, Palec nie działa, jeden żeton (`test_schematic_system.gd::test_workshop_discounts_schematic_sand`)
- [x] Lombard Ciała (D249): sztuki 4/2/2/2/2/1, kary sumowane per sztuka (`sacrifice:<part>:<n>`), przed → po, `sand_added {source: sacrifice}`, bez Lat, Głowa wcześnie → `head_gone`, Głowa jako ostatnia → `body_gone`, `head_only`, `sacrifice_first_sand_mult` ×1.5, bot bez Głowy (`test_backroom_system.gd`)
- [x] Lada: Upust formuła i krok, min 25, `--override counter.discount_pct`; Okup 25/50/100, cap 15% + Cichy Piasek osobno, Oko −2,5%; Szał wymaga Maszyny, przyspiesza cykl, żeton z Maszyną; Łaska +20 na 30 s, odświeża, stała cena; oferta 2/2 i odnowienie co 300 s (stoi w pauzie); NOT YET; reset na życie; pauza `counter` (`test_counter_system.gd`)
- [x] Żetony: to samo źródło odświeża, różne dodają się, stoją w pauzie, `boost_ended` (`test_effect_chips.gd`)
- [x] headless: krwawy kupuje Upust (życie > 180 s), duszny Okup, determinizm JSONL (`tests/sim/test_m4_life.gd`)

## 11. Testy (M7)

- [x] Taca: dodanie, piąte spala najstarsze z efektem (+`burn_sand_s`), `tray_max` ze statu (`test_trophy_system.gd`)
- [x] Haki: wolny Hak, 50/100/150 do 5, `no_blood`, `max_hooks`; +5% za powieszone (35 zamiast 30 przy 2 Hakach), tylko Krew
- [x] Piec: zwykłe +`burn_sand_s` (+ `--override`), 6 efektów specjalnych, Klepsydra bez Haka, zdejmij i spal, reset na życie, Różaniec (wybór + darmowy pomocnik / fallback), plakietka zerowana w Hakowni (także z Pieca), Blizna ze specjalnego
- [x] P-049: Blizna z 5 Trofeów Szczególnych, nie z Klepsydry Naznaczonego (`test_special_burn_scar_chance`)
- [x] Q-139: `burn_kill_capped` (przycięcie do limitu C3), `unhang_burn_mult` (×0,5 przy zdjęciu, z tacy bez mnożnika), `trophy_burnt.unhung` (`test_trophy_system.gd`); `Balance.override` pola elementu listy po indeksie / `id` (`test_balance.gd`)
- [x] P-050 A + P-052 B: domyślnie Piec 10 s, Zegar 15 s (asercja w `test_burn_capped_by_default`, pozostałe testy czytają liczby z danych) w limicie C3; wyczerpany limit → 0 s + `kill_bonus_capped {source: trophy:common}`, `preview.sand_s` 0 / `sand_capped`; częściowy limit → podgląd (akcja, `trophy_json.burn_preview`, `trophies.kill_cap_left_s`) = faktyczny piasek = `trophy_burnt.sand_s`; „zdejmij i spal” po mnożniku i limicie; `false` → pełna liczba (`test_trophy_system.gd`); `Hourglass.kill_cap_left_s`/`kill_sand_preview` bez skutków, okno wygasa bez `add_kill_sand` (`test_hourglass.gd`)
- [x] Q-142 / P-051 A: `crystals.quartz_penance_capped` domyślnie true; nadpisanie false → Kwarc poza limitem; true + wyczerpany limit → 0 s, `crystal_sand_s` 0 (`test_crystals.gd`)
- [x] Model premii: Passa 50 + Haki 10 + Kat 15 + Grzech 50 → ×2,25; `loot_mult` mnoży, Granat w sumie; `multiplicative` (`test_resolve_bonus_model.gd`)
- [x] 10 000 Prób tier I: Trofeum 30 ± 1 pp, z Katem 40 ± 1 (`tests/stats/test_trophy_chances.gd`)
- [x] headless: bot krwawy wiesza, determinizm JSONL (`tests/sim/test_m7_life.gd`)
