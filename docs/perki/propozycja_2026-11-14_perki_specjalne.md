# Propozycja 14.11.2026 · Perki specjalne, ujścia Krwi/Dusz, reguła węzłów łączących

**Autor:** Projektant perków · **Status:** zatwierdzona → D240–D246 (wpisana do `data/` 14.11.2026 z poprawkami autora: bez STOŁKA, bez Lat za Krew, PRASA/HARTOWANIE odblokowują NOTABLE, miejsca pomocników nic nie blokują – patrz niżej) · **Powód:** uwagi autora po teście 14.11 (perki zbyt generyczne; brak odblokowań; brak wpływu na Zsyp; za dużo Krwi; skoki między gałęziami drzewka).
Liczby są ROBOCZE (do Analityka). Wszystkie propozycje trzymają: S5 (żaden perk nie odblokowuje schematu), F9 (nic nie rusza capów 0,95 / 0,90), D2 (bez zakładów), E2 (Koperty bez zmian), obie ścieżki (Krew / Dusze).

---

## 1. Audyt (stan z `data/`)

### Drzewko Maszyny (`data/upgrade_nodes/`, 70 węzłów + hub)

| Typ | Liczba | Uwagi |
| --- | --- | --- |
| Płaski procent / płaska liczba na jednym staście | **68** (63 zwykłe + 2 NOTABLE + 3 KEYSTONE) | np. `double_cycle_chance_pct +1…3 pkt`, `machine_cycle_mult ×0,98…0,95`, `blood_mult ×1,02…1,06`, `build_cost_sand_add_s −2…−5 s`, `souls_mult`, `alembic_time_mult`, `survivor/trophy_chance_add`; Beczka IRON JAWS `blood_mult ×1,2`, IRON HEART `×0,85`, CRUCIBLE `crystal_find_mult +1` |
| Zmienia zasadę / coś odblokowuje | **2** (3%) | DRAGNET (`wave_size_every_nth`=5 – co 5. fala podwójna), RANSOM CHAIN (`ransom_cap` + limit piasku za zabójstwa) |
| Dubel statów w różnych gałęziach | 3 | `helper_machine_speed_mult`: `drive_hs_*` ×7 + `hook_rg_1`; `wave_interval_mult` w `hook_wv_*` ×4 |

Najgorsze: 7 zębatek BELLOWS to ten sam stat, 7 CRANK to ten sam stat; kolumny rosną +3 → +6% i różnią się tylko ceną (10…170 s). Zero węzłów, które dają Kata, miejsce, Hak, przedmiot Lady, zmianę składu fali.

### Drzewo Blizn (`data/perks/`, 34)

| Typ | Liczba | Które |
| --- | --- | --- |
| Płaski `stat_mod` (add/mult) | **22** | `sand_reserve`, `slow_grains`, `deep_reserve`, `fifth_slot`, `scrap_stash`, `careful_hands`, `longer_queue`, `ripe_sinners`, `richer_damned`, `open_door`, `quick_recruit`, `steady_hand`, `third_hand`, `chalk_outline`, `torn_corner`, `cheaper_ink`, `cheap_envelopes`, `deeper_pockets`, `free_reroll`, `mercy_ledger`, `prayer_bones`, `one_more_chance` |
| Specjalny / odblokowanie / zmiana reguły | **12** | `borrowed_minute`, `quartz_seed`, `remembered_drawing`, `one_stays`, `wax_seal`, `chapel_key`, `masters_workshop`, `clockwork_heart`, `turned_glass`, 3 Pakty |

Z 22 płaskich 5 to „skala” (miejsca/pierścienie/ręce: `fifth_slot`, `longer_queue`, `third_hand`, `deeper_pockets`, `one_more_chance`) – te zostają. **17 czystych procentów** do częściowej wymiany. Drzewo Blizn jest więc już w ~35% specjalne, drzewko Maszyny w 3% – ciężar zmiany leży na Maszynie.

### Odpowiedź na pkt 5 – jak dziś działają połączenia

**Drzewo Blizn – NIE ma problemu.** `ScarTreeSystem.is_unlocked`: `requires_any = 0` → trzeba mieć **wszystkie** z `requires`. Zbieg (6 szt.) ma `requires` = III obu sąsiednich gałęzi (np. `chapel_key` ← `remembered_drawing` **i** `richer_damned`), Pakt = IV trzech gałęzi, szczyt = 2 z 3 Paktów (celowo). Gałąź IV wymaga tylko III własnej gałęzi. Reguła autora jest tu już spełniona; zmian w danych/kodzie brak.

**Drzewko Maszyny – TU jest problem.** `UpgradeTreeSystem.reachable()` = `d.neighbors.any(installed)` – wystarczy **jeden** zainstalowany sąsiad. Generator dopisuje do `neighbors` poprzeczne rury co `cross_every = 2` pierścienie (pierścienie 0, 2, 4, 6), **dwukierunkowe** między sąsiednimi torami tej samej gałęzi (np. `drive_dc_2 ↔ drive_sp_2 ↔ drive_hs_2`, `hook_so_2 ↔ hook_wv_2 ↔ hook_rg_2`, `floor_at_2 ↔ floor_sv_2 ↔ floor_tr_2`, `spring_bc_k ↔ spring_bl_k ↔ spring_tt_k`; 25 takich rur). Skutek: kupujesz `drive_sp_0, 1, 2` (środkowy tor) i przez `drive_sp_2 → drive_dc_2` wchodzisz w tor CRANK od pierścienia 2, **omijając** `dc_0, dc_1`, a stamtąd `dc_3…` Tory boczne są więc „pożyczalne” ze środkowego i odwrotnie. NOTABLE (`drive_notable`, `spring_notable`) ma `neighbors = [x_2, x_4]` tego samego toru środkowego – też `any`. (Keystone: osobny przełącznik `upgrade_tree.keystone_requires` = `any_lane_end` | `all_lane_ends` – jest już w `balance.json`, Analityk robi A/B.)

---

## 2. Nowa struktura – reguła „węzeł łączący otwiera się po obu stronach”

Środkowy tor każdej gałęzi to tor łączący (`dc/sp/hs` → środek `sp`; `bc/bl/tt` → `bl`; `rg/so/wv` → `wv`; `at/sv/tr` → `sv`). Propozycja (do potwierdzenia, §8 pyt. 1):

1. **Węzły środkowego toru na pierścieniach poprzecznych (2, 4, 6) i NOTABLE na torze środkowym wymagają: poprzednika we własnym torze ORAZ obu węzłów bocznych na tym samym pierścieniu (`x_k`)**. Przykład: `drive_sp_2` wymaga `drive_sp_1` + `drive_dc_2` + `drive_hs_2`.
2. Rury poprzeczne stają się **jednokierunkowe** (z boku do środka). Tory boczne rosną tylko z własnego toru (pierścień 0 – z hubu), więc nie da się wejść w CRANK ze środka.
3. Pierścienie 0–1 środkowego toru zostają otwarte z hubu (żeby start nie był zablokowany).
4. W tooltipie węzła środkowego lista wymagań z kwadracikami (jak w Drzewie Blizn).
5. Skutek balansowy: środkowy tor (np. OIL CAN = `machine_cycle_mult`, KEEN EDGE = `blood_mult`) jest najsilniejszy – i teraz kosztuje wejście w oba tory boczne. To jest zamierzone; Analityk sprawdza, czy ścieżka „sama Krew” (KEEN EDGE) nie stała się za droga (§7).

**Co zmienić w danych:** `tools/data/gen_upgrade_nodes.py` (Reżyser go posiada, Projektant uruchamia) – dla węzłów toru środkowego na `ring ∈ {2,4,6}` zamiast sąsiadów bocznych w `neighbors` wygenerować nowe pole `requires_all`; rury poprzeczne boczny→środek zostają w `neighbors` tylko jako rysunek (patrz zamówienie Z1). Po regeneracji: harness `dane`.
**Co zmienić w kodzie (zamówienie Z1 dla Mechanika):** `MachineNodeDef.requires_all: Array[StringName]` (domyślnie puste) + `UpgradeTreeSystem.reachable()` = `neighbors.any(installed)` **AND** `requires_all.all(installed)`; `neighbors` nie daje już dostępu *z* węzła środkowego *do* bocznego (albo kierunek rur oznaczony w polu `pipes_from`); `node_json`/tooltip pokazuje `requires_all`; test GUT „skok ze środka zablokowany / środek otwiera się po obu bokach”.

---

## 3. Perki specjalne – drzewko Maszyny (propozycje przeróbek istniejących węzłów)

Zasada: węzeł **zostaje na swoim miejscu i w swojej cenie** (10 × 1,6^k), zmienia się treść. W każdej kolumnie zostają ≥ 3 płaskie węzły jako kręgosłup (CRANK I–III, OIL CAN I–III, KEEN EDGE I–III, BELLOWS I–III itd.). Przeróbki: **19 węzłów** w tabeli (w tym 2 KEYSTONE) + 2 NOTABLE poniżej + istniejące 2 (DRAGNET, RANSOM CHAIN) = **23 / 70 specjalnych (33%)**. Nazwy pól: nowe staty z §6 oznaczone **[N]**.

| Węzeł (obecny → nowy) | Nazwa EN / PL | Efekt (jedno zdanie, liczby ROBOCZE) | Cena | Stat / efekt | Krew/Dusze |
| --- | --- | --- | --- | --- | --- |
| `drive_hs_4` BELLOWS V | APPRENTICE / UCZEŃ | Dostajesz Kata (`executioner`), który pracuje od razu; najem Lady dalej drożeje jak bez niego, utrzymanie 5 Krwi / 0:30 płacisz normalnie. | 65 s | `hire_helper` (class executioner) **przez węzeł [Z2]** | Krew |
| `drive_hs_5` BELLOWS VI | SMALL BELL / DZWONEK | Dostajesz Spowiednika, który pracuje od razu (utrzymanie 0:03 piasku / 0:30). | 105 s | `hire_helper` (class confessor) [Z2] | Dusze |
| `drive_hs_6` BELLOWS VII | EXTRA STOOL / DODATKOWY STOŁEK | +1 miejsce pomocnika (2 → 3, max 4). | 170 s | `helper_slots_start +1` (istnieje) | obie |
| `drive_dc_4` CRANK V | RUNAWAY WHEEL / ZERWANE KOŁO | Co 8. cykl w każdej Maszynie wykonuje się dwa razy. | 65 s | **[N] `cycle_double_every_n`** = 8 | obie |
| `drive_dc_6` CRANK VII | STOLEN HOUR / UKRADZIONA GODZINA | Każdy podwójny cykl dokłada 0:02 piasku (wlicza się do limitu zabójstw 0:15/min). | 170 s | **[N] `double_cycle_sand_s`** = 2 | obie |
| `spring_bc_4` LEVER V | NEW SEAT / NOWE STANOWISKO | +1 miejsce na Maszynę (baza 4, max 15). | 65 s | `slots_start +1` (istnieje) | obie |
| `spring_bc_6` LEVER VII | FIRST CAST / PIERWSZY ODLEW | Pierwsza Maszyna zbudowana w tym życiu nie kosztuje piasku. | 170 s | **[N] `free_build_first`** = 1 | obie |
| `spring_bl_4` KEEN EDGE IV | BLOOD TITHE WAVE / KRWAWA DZIESIĘCINA | Pierwszy skazaniec każdej fali jest Zatwardziałym (20 Krwi, 0 Dusz). | 65 s | **[N] `wave_lead_kind`** = hardened | Krew |
| `spring_bl_5` KEEN EDGE V | LEAKING VEIN / SĄCZĄCA SIĘ ŻYŁA | Każdy Wyrok daje też 15% swojej Krwi jako Dusze. | 105 s | `cross_currency_pct` (implemented; z węzła [Z2]) | obie |
| `spring_keystone` IRON JAWS | IRON JAWS / ŻELAZNE SZCZĘKI | Krew ×1,25, ale Dusze ×0,85 – do końca życia. | 300 s | `blood_mult`, `souls_mult` (istnieją) – kompromis w opisie | Krew |
| `spring_tt_5` WEIGHT VI | DEAD WEIGHT / MARTWY CIĘŻAR | Ofiara, która zginie w Próbie, i tak daje 25% Dusz z wyceny. | 105 s | **[N] `trial_death_souls_pct`** = 0,25 | Dusze |
| `hook_wv_2` LURE LAMP III | WIDE LAMP / SZEROKA LAMPA | Każda fala ma 20% szansy na +1 skazańca. | 25 s | **[N] `wave_extra_chance_pct`** = 0,20 | obie |
| `hook_wv_3` LURE LAMP IV | RED LAMP / CZERWONA LAMPA | Zatwardziali (Krew-only) trafiają do Zsypu 2× częściej (10% → ok. 18% puli zwykłych). | 40 s | **[N] `victim_weight_mult_hardened`** = 2 | Krew |
| `hook_so_3` SOUL COIN IV | PALE LAMP / BLADA LAMPA | Skruszeni (Dusze-only) trafiają do Zsypu 2× częściej. | 40 s | **[N] `victim_weight_mult_contrite`** = 2 | Dusze |
| `hook_rg_1` SMALL BELLOWS | HANGMAN'S CLOCK / ZEGAR WISIELCA | Co 2:00 Zsyp zrzuca dodatkowego, zwykłego skazańca. | 15 s | `periodic` + `summon_next_victim` (implemented; z węzła [Z2]) | obie |
| `hook_rg_2` GOLD CHAIN II | SPARE HOOK / DODATKOWY HAK | +1 Hak na Trofea (2 → 3, kolejne dalej kupowane za Krew z Lady). | 25 s | **[N] `hooks_add`** = 1 | obie |
| `floor_at_2` CAULDRON III | EXTRA PEW / DODATKOWA ŁAWA | +1 miejsce w Chórze (max 7). | 25 s | `choir_slots_add +1` (istnieje, max 2) | Dusze |
| `floor_tr_3` MEAT HOOK IV | HOOK RACK / WIESZAK | Taca Trofeów mieści +1 (4 → 5, spalanie najstarszego dopiero przy 5.). | 40 s | `tray_max +1` (istnieje, max 8) | obie |
| `drive_keystone` IRON HEART | IRON HEART / ŻELAZNE SERCE | Cykle Maszyn ×0,85 (15% szybciej), ale utrzymanie pomocników ×1,5. | 300 s | `machine_cycle_mult`, `helper_upkeep_mult_*` (istnieją) | obie |

Węzły **przeprojektowane na odblokowanie Lady** (kupione = nowa pozycja w DEMON-Ladzie, cena pozycji płatna Krwią/Duszami – to są ujścia z §4): zamień dwa płaskie **NOTABLE** na rdzeniowe:

| Węzeł | Nazwa EN / PL | Efekt | Cena | Stat / efekt |
| --- | --- | --- | --- | --- |
| `spring_notable` COIL | BLOOD PRESS / PRASA KRWI | Odblokowuje w Ladzie pozycję PRESS (zamiana Krwi na Dusze, §4 L1) i nadal daje Krew ×1,1. | 120 s | `counter_item_unlock: press` (implemented; [Z2]) + `blood_mult 1,1` |
| `drive_notable` FLYWHEEL | TEMPERING ANVIL / KOWADŁO | Odblokowuje w Ladzie pozycję TEMPER (ulepszenie jednej Maszyny za Krew, §4 L3) i nadal daje cykl ×0,92. | 120 s | `counter_item_unlock: temper` + `machine_cycle_mult 0,92` |

Węzły, których **nie ruszam**: CRANK I–III/VI, OIL CAN I–VI, KEEN EDGE I–III/VI, BELLOWS I–III, LEVER I–V, WEIGHT I–V/VII, SOUL COIN I–III, GOLD CHAIN I, CAULDRON I–II/IV, HALO I–IV, MEAT HOOK I–III, CRUCIBLE, DRAGNET, RANSOM CHAIN = **47 płaskich** (kręgosłup) – 67% zostaje gładkie, ale z reguły łączenia z §2 te kolumny nareszcie wymuszają inną drogę.

Teksty: `NODE_<ID>_NAME` (EN WIELKIMI, ≤ 18 znaków) – nazwy powyżej; opisy w tooltipie ze `stat/extra` (jedno zdanie).

---

## 4. Ujścia Krwi i Dusz (pkt 4)

Diagnoza: Lada ma dziś Krew → piasek (`discount`, rośnie z % Krwi), Tłum (4 poziomy), Szał, Kwarc, Kat (100 ×1,5), Hak (do 5); Dusze → Okup (cap), Sito, Łaska, Granat, Spowiednik, Lata (pieczęć/zrywanie/szansa). Poziomy są **krótkie i skończone** – po ok. 10 min Krew nie ma gdzie iść. Brakuje ujść **skalowalnych** (kolejne poziomy ×1,5–2) oraz ujścia **Krew → Dusze**.

**A. Pozycje Lady (prośba do Mechanika – nowe wiersze `data/counter_items.json`, wszystkie z jawną ceną, F9):**

| Id | Nazwa EN / PL | Waluta | Efekt | Cena (ROBOCZE) | Odblokowanie |
| --- | --- | --- | --- | --- | --- |
| L1 `press` | BLOOD PRESS / PRASA | Krew → Dusze | zamiana 150 Krwi na 50 Dusz; każda kolejna zamiana +25% ceny (kurs gorszy, bez limitu) | 150 Krwi, ×1,25 | węzeł `spring_notable` (§3) – albo od startu (do decyzji) |
| L2 `bloodletting` | BLOODLETTING / UPUST | Krew | do końca życia piasek spada 3% wolniej (max 5 poziomów = −14%, stat `sand_rate_mult` bez zmiany capów) | 200 Krwi, ×1,8 za poziom | zawsze |
| L3 `temper` | TEMPER / HARTOWANIE | Krew | jedna wskazana Maszyna: +8% szybkości (3 poziomy na Maszynę); cena rośnie z poziomem Maszyny | 120 / 240 / 480 Krwi | węzeł `drive_notable` |
| L4 `spare_stool` | SPARE STOOL / STOŁEK | Krew | +1 miejsce pomocnika (max 4, wspólne z `helper_slots_start`), jednorazowo na życie | 400 Krwi | zawsze |
| L5 `lantern` | SOUL LANTERN / LATARNIA | Dusze | +1 miejsce w Chórze (max 7) | 120 / 200 Dusz | zawsze |
| L6 `blood_for_years` | RED TITHE / CZERWONA DZIESIĘCINA | Krew → Lata | 300 Krwi = +1 rok (max 3 na życie) – przyspiesza Kajdany, **wymaga zgody autora** (zmienia tempo Progu, D24; pyt. 3) | 300 Krwi | – |

**B. Perki, które dokładają ujścia (część §3 i Blizny w §5):** `spring_notable` (PRESS), `drive_notable` (TEMPER), `floor_at_2` / `drive_hs_6` (miejsca – zwiększają zapotrzebowanie na Kata/Duszę), `spare_hook` (+1 Hak odsłania kolejne tańsze Haki z Lady).

Rekomendacja: L2 + L3 + L4 + L1 w pierwszej fali (jedno z nich rozwiązuje „nie wiem, co robić z Krwią”: zamiana na czas i szybkość), L5 dla symetrii Dusz, L6 odłożyć do decyzji.

---

## 5. Perki specjalne – Drzewo Blizn (przeróbki miejsc, bez zmiany liczby 34 i struktury)

Zasada: węzły „skala” zostają; 8 czystych procentów zamieniam na specjalne **w tym samym miejscu i cenie bazowej**. Zbiegi i Pakty bez zmian.

| Miejsce (obecny → nowy) | Nazwa EN / PL | Efekt (ROBOCZE) | Cena baz. | Stat / efekt | Ścieżka |
| --- | --- | --- | --- | --- | --- |
| `slow_grains` (Klepsydra II, −5% tempa) | BLOOD HOURGLASS / KLEPSYDRA KRWI | Co 100 zdobytej Krwi dokłada 0:03 piasku (wlicza się do limitu zabójstw). | 12 | **[N] `blood_to_sand_s_per_100`** = 3 (para `souls_to_sand_mult`) | Krew |
| `ripe_sinners` (Ofiary II, wycena ×1,15) | RED CROWD / CZERWONY TŁUM | Pierwszy skazaniec każdej fali jest Zatwardziałym (Krew 20). | 14 | **[N] `wave_lead_kind`** = hardened | Krew |
| `richer_damned` (Ofiary III) – zostaje, ale `open_door` IV | PALE CROWD / BLADY TŁUM *(nowa treść w `open_door`)* | Fale 15% szybsze (jak dziś) **oraz** Skruszeni 2× częściej – wersja Dusz tego samego zjawiska. | 24 | `wave_interval_mult` + **[N] `victim_weight_mult_contrite`** = 2 | Dusze |
| `quick_recruit` (Pomocnicy I, najem −20%) | FIRST HIRE FREE / PIERWSZY NAJEM GRATIS | Pierwszy najem pomocnika w życiu (Lada lub rekrutacja Ocalonego) kosztuje 0. | 10 | **[N] `hire_free_first`** = 1 | obie |
| `steady_hand` (Pomocnicy II, +10% szybkości) | HEAVY HAND / CIĘŻKA RĘKA | Kat w swojej Maszynie daje +25% Krwi zamiast +15%; Spowiednik +15 pkt zamiast +10 w Próbie. | 14 | **[N] `helper_bonus_mult`** = 1,67 (mnoży premie klasowe) | obie |
| `chalk_outline` (Kreślarz I, budowa −10%) | CHALK RITE / RYSUNEK KREDĄ | Pierwsza Maszyna zbudowana w życiu nie kosztuje piasku. | 10 | **[N] `free_build_first`** = 1 | obie |
| `cheap_envelopes` (Hazard I, Koperta −10% Krwi) | RED FIRST / CZERWONA NA POCZĄTEK | Pierwsza Koperta w życiu jest za darmo (cena Koperty nadal widoczna jako 0, zawartość ukryta – E2). | 8 | `free_envelope` (implemented) | Krew |
| `careful_hands` (Maszyny IV, zwrot +25%) | SALVAGE RIGHT / PRAWO ZŁOMU | Rozmontowanie Maszyny zwraca pełną Krew i Dusze ceny budowy (nie tylko piasek) oraz 2 Złomu. | 24 | `salvage_return_pct` + **[N]** `salvage_scrap` = 2 | obie |

Ocena: Blizny po zmianie = **22 specjalne / 12 pozostałych** (z 12 do 20 specjalnych, ~59%); procenty zostają w Klepsydrze (`sand_reserve`, `deep_reserve`), Ofiarach (`longer_queue`, `richer_damned`), Kreślarzu (`cheaper_ink`, `torn_corner`), Hazardzie (`free_reroll`).

---

## 6. Zamówienia dla Mechanika (nowe staty i efekty – wpisy `planned`)

| # | Co | Typ | Zakres / domyślnie | Kto czyta | Przykład wpisu |
| --- | --- | --- | --- | --- | --- |
| **Z1** | Reguła węzła łączącego: `MachineNodeDef.requires_all` + `reachable()` (`any` na neighbors **AND** `requires_all.all`) + jednokierunkowe rury | kod + dane | patrz §2 | `UpgradeTreeSystem` | `requires_all = [&"drive_dc_2", &"drive_hs_2"]` |
| **Z2** | Węzeł drzewka Maszyny może mieć listę dowolnych efektów (`effects`), nie tylko `stat_mod` – wykonywanych przez `EffectSystem.apply_effect(effect, "node:<id>")` przy zakupie (dziś `buy()` stosuje tylko `d.mods()`) | kod | używa istniejących: `hire_helper`, `counter_item_unlock`, `cross_currency_pct`, `periodic` + `summon_next_victim` | `UpgradeTreeSystem.buy` | `effects = [{"type":"hire_helper","class":"executioner","free":true}]` |
| **Z3** | `wave_lead_kind` (flag/set: `""` / `hardened` / `contrite`) – pierwszy skazaniec fali ma wskazany rodzaj | stat typu `set` | `""` | `ChuteSystem` | `{"type":"set","stat":"wave_lead_kind","value":"hardened"}` |
| **Z4** | `victim_weight_mult_hardened`, `victim_weight_mult_contrite`, (opcjonalnie `…_heavy`, `…_light`) | `mult` | 1,0 · min 0,5 · max 3 | `ChuteSystem` (waga w puli zwykłych, `weight_share`) | `hook_wv_3` |
| **Z5** | `wave_extra_chance_pct` – szansa na +1 skazańca w fali | `add` | 0 · max 0,5 | `ChuteSystem.wave_size` (Rng strumień `chute`) | `hook_wv_2` |
| **Z6** | `hooks_add` – dodatkowe Haki na start (dziś `trophies.hooks_start` 2 poza rejestrem) | `add` | 0 · max 3 | `TrophySystem` | `hook_rg_2` |
| **Z7** | `free_build_first` – N pierwszych budów w życiu bez piasku (nie schemat, S5) | `add` | 0 · max 2 | `MachineSystem`/`BuildSystem` | `spring_bc_6`, `chalk_outline` |
| **Z8** | `cycle_double_every_n` (co n-ty cykl Maszyny podwójny; 0 = wył.) i `double_cycle_sand_s` (piasek za podwójny cykl) | `add` | 0 · max 20 / max 3 | `MachineSystem` | `drive_dc_4/6` |
| **Z9** | `trial_death_souls_pct` – % Dusz z wyceny ofiary, która zginęła w Próbie | `add` | 0 · max 0,5 | `ResolveSystem` | `spring_tt_5` |
| **Z10** | `blood_to_sand_s_per_100` – piasek za każde 100 zdobytej Krwi (liczy się do limitu `kill_bonus_cap`) | `add` | 0 · max 10 | `Run`/`HourglassSystem` | Klepsydra Krwi |
| **Z11** | `hire_free_first` – pierwszy najem w życiu za 0 | `add` | 0 · max 1 | `HelperSystem`/Lada | `quick_recruit` |
| **Z12** | `helper_bonus_mult` – mnożnik premii klasowych pomocników (Kat +15% Krwi, ±10 pkt Próby) | `mult` | 1,0 · max 1,7 (zgodnie z capami szansy 0,90 / 0,95 – F9) | `ResolveSystem`, `HelperSystem` | `steady_hand` |
| **Z13** | `salvage_scrap` – Złom za rozmontowanie, oraz tryb zwrotu waluty (obecnie `salvage_return_pct` = piasek?) – Mechanik potwierdza semantykę | `add` | 0 · max 5 | `MachineSystem.dismantle` | `careful_hands` |
| **Z14** | Nowe pozycje Lady L1–L6 (§4) w `data/counter_items.json` + `chute_upgrades`/`counter` w `balance.json` + `desc_args` | dane + kod | – | Lada | w §4 |
| **Z15** | `choir_slots_add` max 2 → rozważyć 3 (Latarnia + `floor_at_2`) | zmiana `max` | – | Chór | – |

Wszystkie statusy w danych: do czasu wdrożenia `waiting_for_effect`.

---

## 7. Ryzyka balansu do sprawdzenia (Analityk)

1. **Reguła łączenia (§2)** – czy środkowy tor nie stał się martwy (`share < 5%`); czas do pierwszego NOTABLE; zmiana kosztu „zostań przy jednym torze”. Sweep `keystone_requires` razem z nową regułą.
2. **Dodatkowy Kat/Spowiednik za węzeł (65 / 105 s)** i **First Hire Free** oraz **Heavy Hand** – razem to szybka automatyzacja; skok mocy ≤ 1,8× (`max_power_jump`); Kat bez Krwi = UNPAID.
3. **Zsyp** (`wave_lead_kind`, `victim_weight_mult_*`, `wave_extra_chance_pct`) – więcej Zatwardziałych = więcej Krwi i więcej ofiar niepasujących do Pokuty; ryzyko „krwawy styl dominuje” (> 60%, `max_style_share`) – obowiązkowa symetria Dusz (Skruszeni, Blada Lampa, Latarnia).
4. **Nieskończone życie:** `blood_to_sand_s_per_100`, `double_cycle_sand_s`, Upust (−14% tempa) + Zegarmistrz + Okup – razem mogą przebić odpływ 1 s/s; wlicz do limitu zabójstw 0:15/min; alarm „nieskończone życie” > 60 s.
5. **Dusze za Próbę-śmierć** (`trial_death_souls_pct`) – nie może zmienić uczciwości 50/50 (F9): to premia łupu, nie szansy; capy bez zmian.
6. **Ujścia:** PRESS (kurs Krew → Dusze) nie może zrobić z jednej waluty drugiej bez straty (cel: kurs ≥ 3:1 i rosnący); TEMPER + Upust to dźwignie czasu za Krew – sprawdzić ścieżkę „sama Krew” względem „samych Dusz”.
7. **Darmowa Koperta + free build first** – oba tylko pierwsza sztuka; sprawdź życie 1–3.
8. **Free pomocnik w Drive vs Pakt Stada** – Pakt daje wybór klasy + ×1,5 szansy Ocalonego; po zmianie nie może być strictly gorszy.

---

## 8. Pytania do autora (po jednym)

1. Reguła §2: środkowy tor wymaga obu sąsiednich torów **tylko na pierścieniach 2, 4, 6**, czy od razu na pierścieniu 0 (każdy węzeł środkowy po hubie)? Rekomendacja: od 2.
2. Czy zamienić dwa NOTABLE (COIL, FLYWHEEL) w odblokowania Lady (PRESS, TEMPER) – tzn. tych pozycji nie ma od startu?
3. Czy Lata za Krew (L6) wolno dodać (przyspiesza Kajdany)?
4. Czy 8 przeróbek Blizn (§5) wolno wpisać do `data/perks/` bez dodatkowej tabeli (miejsca i ceny bez zmian – to nie nowa gałąź)?

**Następny krok po akceptacji:** zamówienia Z1–Z15 w `KOLEJKA.md` (Mechanik, `planned`), generator `gen_upgrade_nodes.py` (Reżyser → Projektant), `.tres` + `strings.csv` (`NODE_*`, `PERK_*`), `icon_*` jako `missing` + jedna prośba do Grafika, prośba symulacyjna do Analityka (§7).

---

## 9. Wdrożenie 14.11.2026 (D240–D246) – odstępstwa od propozycji

- `drive_hs_6`: STOŁEK wypadł → **BLOODY APRON / ZAKRWAWIONY FARTUCH** (`helper_bonus_mult` ×1,1; razem z HEAVY HAND ×1,6 = cap 1,7). L4 `spare_stool` i L6 (Lata za Krew) odpadły.
- `spring_bl_5`: LEAKING VEIN niewykonalny (`cross_currency_pct` to efekt kryształu) → **REFUND VEIN / ŻYŁA ZWROTU** (`salvage_currency_pct` +50 pkt). `careful_hands` (SALVAGE RIGHT) zwraca 50% (nie 100%) + 2 Złomu, by razem z węzłem dać max 100%.
- `spring_notable` → BLOOD PRESS (`counter_item_unlock: press`), `drive_notable` → TEMPERING ANVIL (`counter_item_unlock: temper`); oba zachowują dawną premię.
- `steady_hand`: ×1,6 (nie 1,67). `third_hand`: `start_with_helper confessor` (zamiast +1 miejsca). `spring_keystone` IRON JAWS: Krew +25% / Dusze −15%; `drive_keystone` IRON HEART: cykl −15%, utrzymanie pomocników +50% (oba stany).
- Pozycje Lady `floor_slot`, `bloodletting`, `press`, `temper` – dane Mechanika. Specjalne węzły: 2 → 23 z 70; specjalne perki Blizn: 12 → 21 z 34 (8 przeróbek + `third_hand`).
- Źródło węzłów: tabela §4.3 w `02_drzewko_maszyny.md` (nowa kolumna `effects`).
