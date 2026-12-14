# Drzewko Maszyny w runie – diagnoza pod przeprojektowanie (Analityk, 21.11.2026)

Źródła: `[sim]` = istniejące pomiary + 1 nowy tani przebieg, `[papier]` = rachunek z danych. Gra: HEAD `ebe9815` + niezacommitowane zmiany Mechanika (`dirty`). Dane: `data/upgrade_nodes/*.tres` (71 = 70 + hub), `data/stats.json`, `data/effects_catalog.json`, `data/balance.json`.

- `sim/wyniki/2026-11-19-macierz-perki-drzewko/`: 1 224 życia, 17 kont × 4 polityki drzewka × 3 boty × 3 seedy. Z niego udziały zakupów węzłów i życie z drzewkiem i bez.
- `sim/wyniki/2026-11-21-drzewko-podaz-vs-tempo/` (nowy, scenariusz `sim/scenariusze/drzewko/podaz_vs_tempo.yaml`): konto `perki-0`, bez drzewka, krwawy i duszny, seedy 8000/9000/10000, 24 życia, 3,4 min.

Symulacja nie pokazuje: czy perk jest ciekawy, czy da się go odczytać i jak gra człowiek (bot kupuje najtańszy węzeł obok, nie najlepszy). Przy 3 seedach rozrzut wynosi ±30%.

## 0. Najważniejsze (5 punktów)

1. **Drzewko dziś skraca życie** `[sim]`. W 10 z 12 komórek (bot × polityka) życie z drzewkiem jest krótsze niż bez niego. Średnie z 17 kont, wariant „dziś”:
   - krwawy: 672 → 549 s (−18%),
   - duszny: 848 → 721 s (−15%),
   - 50/50 z gałęziami „duszymi”: 921 → 1 313 s (+43%) – jedyny wyraźny zysk.

   Przyczyna: waluta wydana na węzeł nie idzie na czas (T1 Fiolka, T2 Knot, Upust, Okup). Węzły dają walutę, a waluta zamienia się na czas tylko przez kanały z limitem.
2. **Dochód ≠ czas** `[sim]`. Podaż ×2 daje krwawemu +63% ofiar/min i ×1,93 Krwi/min, a życie spada 647 → 587 s. Żaden mnożnik dochodu nie przesuwa D258 (drenaż piasku). Robią to tylko węzły czasu, tempa piasku i oszczędności piasku.
3. **Tempo Maszyn jest martwe przy bazowej podaży** `[sim]`. Cykl ×0,57 (cały tor SPEED razem z IRON HEART) daje krwawemu −7% ofiar/min (szum), a bezczynność Maszyn rośnie 0,33 → 0,56. Wąskim gardłem jest Zsyp (2 ofiary co 12 s = 0,167/s), a 4 Maszyny przerabiają około 0,4/s. To dotyczy 18 węzłów: SPEED, TRIAL TIME, HELPER SPEED, FLYWHEEL i IRON HEART. Ożywają dopiero przy podaży ≥ pojemności – przy podaży ×2 bezczynność spada do 0,02.
4. **45 z 70 węzłów to te same „+X%”** na 12 statach. Do tego 4 NOTABLE/KEYSTONE z tymi samymi statami. Unikatowych mechanik jest 21.
5. **Ceny są za niskie na start** `[sim]`. Pierwszy zakup przychodzi w 15–26 s życia, a cel D255 to ≥ 45 s. Bot w życiu 8–14 min kupuje 25–35 węzłów, a HOOK i FLOOR prawie w 100% (HOOK cały = 690 Dusz, FLOOR = 1 140 Krwi). Taniość robi z nich gałęzie obowiązkowe.

## 1. Inwentarz 70 węzłów (+ hub)

### 1a. Drabinki „+X%” (45 węzłów) – duplikaty

| Tor | Węzły | Stat | Suma toru | Uwagi |
| --- | --- | --- | --- | --- |
| DRIVE/0 HELPER SPEED | `drive_hs_0–3` | `helper_machine_speed_mult` | +14% | martwe przy podaży bazowej (pkt 0.3); działa tylko na Maszynę z pomocnikiem |
| DRIVE/1 SPEED | `drive_sp_0,1,2,4,5,6` | `machine_cycle_mult` | −20% (−43% z NOTABLE i KEYSTONE) | martwe przy podaży bazowej; **duplikat** HELPER SPEED i TRIAL TIME (ta sama dźwignia: czas cyklu) |
| DRIVE/2 DOUBLE | `drive_dc_0,1,2,3,5` | `double_cycle_chance_pct` | +7 pkt | +1 pkt = +1% łupu, nieistotne; niespójne z `drive_dc_4` (co 8. cykl ×2 = +12,5% w jednym węźle) |
| SPRING/0 BUILD | `spring_bc_0,1,2,3,5` | `build_cost_sand_add_s` | −14 s/budowę | jedyny tor, który oddaje piasek (5–8 budów/życie → 70–110 s); generyczny, ale ważny dla D258 |
| SPRING/1 BLOOD | `spring_bl_0,1,2,6` | `blood_mult` | +14% (+49% z NOTABLE i KEYSTONE) | dochód Krwi; **duplikat** SOULS i DOUBLE (ta sama dźwignia: łup ×); płatny Duszami (D255) |
| SPRING/2 TRIAL TIME | `spring_tt_0,1,2,3,4,6` | `machine_cycle_mult_trial` | −19% | martwe (jak SPEED), do tego tylko rodzina Próba |
| HOOK/0 RARE | `hook_rg_0` | `rare_pct_add` | +2 pkt | +6% wartości ofiary w obu walutach `[papier]` – działa |
| HOOK/1 WAVES | `hook_wv_0,1` | `wave_interval_mult` | −7% | podaż – działa (pkt 3) |
| HOOK/2 SOULS | `hook_so_0,1,2` | `souls_mult` | +9% | dochód Dusz; ponad 3× słabszy niż tor BLOOD |
| FLOOR/0 TROPHY | `floor_tr_0,1,2` | `trophy_chance_add` | +7 pkt | wartość ograniczona tacą (4) i Hakami (2) |
| FLOOR/1 SURVIVOR | `floor_sv_0,1,2` | `survivor_chance_add` | +7 pkt (+10 z `sv_3`) | ważne dla dusznego; nasyca się na miejscach Chóru i kotłach |
| FLOOR/2 ALEMBIC | `floor_at_0,1,3` | `alembic_time_mult` | −20% | tylko przy pełnym Alembiku |

NOTABLE/KEYSTONE z tymi samymi statami:

| Węzeł | Efekt |
| --- | --- |
| `drive_notable` | −8% cyklu; odblokowuje Hartowanie, a ono daje ×1,01 Krwi (P-098) – martwe |
| `drive_keystone` | −15% cyklu, utrzymanie pomocników ×1,5 – kupowany w 0–20% żyć |
| `spring_notable` | +10% Krwi i Prasa |
| `spring_keystone` | +25% Krwi i −15% Dusz – kupowany w 0–12% żyć |

### 1b. Unikatowe mechaniki (21 węzłów) – baza do zachowania

| Węzeł | Efekt | Ocena |
| --- | --- | --- |
| `hook_rc_3` | `ransom_cap` 0,15 → 0,40 + pierwszy skazaniec fali Skruszony | **najważniejszy węzeł D258**: tempo piasku do −0,25 s/s (tyle, ile cały limit zabójstw); wymaga 4 200 Dusz na Okup stopni 4–8 |
| `floor_sv_3` | Hymn Chóru T5: +0:15 za Ocalonego w Chórze, 10× = 2:30 | źródło czasu (D256) – zachować |
| `drive_dc_6` | +2 s za podwójny łup (w limicie zabójstw) | czas w limicie – bezpieczny, zachować |
| `spring_bc_6` | pierwsza budowa za darmo | oszczędza 15–60 s piasku – zachować |
| `spring_bc_4` | +1 miejsce na Maszynę | martwe przy podaży bazowej (pomiar 15.11: +1 SLOT bez dochodu), kluczowe przy Tłumie III–IV |
| `drive_hs_4`, `drive_hs_5` | darmowy Kat / Spowiednik | tożsamość stylu „pomocnicy”; Spowiednik w piasku kosztuje 0,10 s/s drenażu |
| `drive_hs_6` | `helper_bonus_mult` +10% | z perkiem Steady Hand (1,6) cap 1,7 obcina zysk do +6% |
| `drive_dc_4` | co 8. cykl podwójny | +12,5% łupu – dziś najmocniejszy węzeł dochodu poza KEYSTONE |
| `spring_bl_4`, `hook_wv_3` | Zatwardziały na czele fali; Zatwardziali ×2 | **duplikat idei** (więcej Krwi z miksu): czoło fali +32% Krwi/ofiarę przy fali 2, ×2 tylko +7% `[papier]` |
| `hook_so_3`, `hook_rc_3`.extra | Skruszeni ×2; Skruszony na czele fali | **duplikat idei** (więcej Dusz z miksu), lustro powyższej pary |
| `hook_wv_2`, `hook_rg_1`, `hook_keystone` | +20% na +1 ofiarę; zwykła ofiara co 2:00; DRAGNET (co 5. fala ×2) | podaż: razem z WAVES drzewko daje ×1,5 ofiar/s (pkt 3) – za dużo |
| `hook_rg_2`, `floor_tr_3` | +1 Hak; taca +1 | Hak działa (+5% Krwi za Trofeum); taca nieistotna (nie zmierzone, ale taca 4 rzadko się zapełnia) |
| `floor_at_2` | +1 miejsce w Chórze | skalowanie dusznego – zachować |
| `floor_keystone` | CRUCIBLE (`crystal_find_mult` +1) | tylko z Alembikiem, kupowany w 0–39% żyć |
| `spring_bl_5`, `spring_tt_5` | zwrot 50% walut przy rozbiórce; śmierć w Próbie daje 25% Dusz | nisza; `tt_5` daje Próbie tożsamość |

### 1c. Werdykt

- **Wyciąć lub zastąpić (24 węzły + unlock Hartowania):**
  - wszystkie drabinki tempa: `drive_hs_0–3`, `drive_sp_*`, `spring_tt_0–4,6`;
  - `drive_dc_0,1,2,3,5` (+1 pkt);
  - jedną z par miksu: zostawić „czoło fali” (`spring_bl_4`, `hook_rc_3`.extra), wyciąć „×2” (`hook_wv_3`, `hook_so_3`) albo zamienić je na nowe staty miksu (pkt 2.5);
  - `floor_tr_3`;
  - unlock Hartowania w `drive_notable`.
- **Zachować i zróżnicować (ważne dla D258 i stylów):**
  - `hook_rc_3`, `floor_sv_3`, `drive_dc_6`, `spring_bc_6`;
  - tor BUILD (zamiast 5× „−2 s” jeden lub dwa mocniejsze węzły oszczędności piasku);
  - `spring_bc_4`, `drive_hs_4/5/6`, `drive_dc_4`;
  - `spring_bl_4`, `hook_wv_2`, `hook_keystone`, `hook_rg_0/2`, `floor_at_2`, `floor_sv_0–2`;
  - `floor_keystone`, `spring_tt_5`.
- **Zostawić jako „+X%”, ale mniej (po 1–2 węzły na tor, wartość ×2–3):** BLOOD i SOULS (wyrównać: dziś Krew do +49%, Dusze +9%), ALEMBIC, TROPHY.

## 2. Dźwignie w obszarach autora

Status „istnieje” = stat jest w `stats.json` i czyta go system (grep `scripts/systems`); efekt = `effects_catalog.json`, wszystkie poniżej mają status `implemented`. „Brak” = do zamówienia u Mechanika.

### 2.1 Pomocnicy (Kat / Spowiednik)

| Dźwignia | Stan | Bezpieczny zakres z drzewka (suma gałęzi) |
| --- | --- | --- |
| `helper_machine_speed_mult` (0,5–2,0) | istnieje | ≤ +25%; martwe, dopóki podaż < pojemności |
| `helper_bonus_mult` (1,0–1,7) | istnieje | ≤ +10%, bo z Steady Hand 1,6 i tak dochodzi do capu 1,7 |
| `helper_upkeep_mult_executioner` / `_confessor` (0,5–3) | istnieje | −25% do −50%. **Ważne dla D258:** Spowiednik w piasku = 3 s / 30 s = 0,10 s/s drenażu; −50% oddaje 0,05 s/s na każdego |
| `recruit_cost_mult` (0–1,5), `hire_free_first` (0–1) | istnieje | najem −25% albo 1 darmowy (już jest `hire_helper` w `drive_hs_4/5`) |
| efekt `hire_helper` | istnieje | 1 Kat + 1 Spowiednik na drzewko |
| premia Kata do Krwi (`helpers.executioner_blood_mult` 1,15), punkty Spowiednika w Próbie (`helpers.trial_points` 10), Trofeum Kata (`executioner_trophy_pts` 10) | **brak statu** (tylko `balance.json`) | Kat +15% → +25% max; Spowiednik ±10 → ±15 pkt |
| „Spowiednik robi Ocalonych” (pkt Ocalenia przy jego Maszynie), „Kat podtrzymuje Passę” | **brak** (nowe staty/reguły) | +5–10 pkt Ocalenia; okno Passy ≤ +2 s |

### 2.2 Szybkość fal Zsypu

| Dźwignia | Stan | Bezpieczny zakres |
| --- | --- | --- |
| `wave_interval_mult` (0,5–1,5) | istnieje | drzewko ≤ −15% razem (dziś −7%); działa razem z Tłumem (10,4 → 5,6 s) |
| efekt `periodic` + `summon_next_victim` | istnieje | 1 ofiara co ≥ 2:00 (+5% podaży) |
| Sito (12,8–15,2 s) nadpisuje interwał bazowy | uwaga | w pomiarze `podaz2` interwał bazowy 6 s nie zadziałał u dusznego (kupuje Sito) – mnożnik drzewka sprawdzić na poziomach Sita (Mechanik) |

### 2.3 Liczba ofiar w fali

| Dźwignia | Stan | Bezpieczny zakres |
| --- | --- | --- |
| `wave_extra_chance_pct` (0–0,5) | istnieje | ≤ 0,25 |
| `wave_size_every_nth` (0–10) + `chute.dragnet_wave_mult` 2 | istnieje | co ≥ 5. fala |
| `wave_size` (1–7) jako `stat_mod add` z drzewka | **sprawdzić** – Tłum ustawia rozmiar poziomem (pamięć 14.11: dodatek liczy się jako poziom − baza); prośba do Mechanika, czy +1 sumuje się z Tłumem i Latami (+1 co 25 lat, max +3) | +1 max, i to głęboko (k ≥ 4) |
| pierścienie (`rings_start` 4–8) | tylko Lada (D220) | nadwyżka fali bez pierścienia przepada (D204), więc +ofiary bez pierścieni = 0 |

### 2.4 Maszyny – szybkość i sloty

| Dźwignia | Stan | Bezpieczny zakres |
| --- | --- | --- |
| `machine_cycle_mult` (0,25–1,5), `_verdict/_penance/_trial` (0,5–1,5) | istnieje | drzewko ≤ −25% razem (dziś −43%). Ma sens tylko jako para z podażą (np. KEYSTONE „+podaż i −cykl” w jednej gałęzi) |
| `machine_cooldown_s` (0,25–3, baza 1 s) | istnieje, nieużywany | −0,25 s = 2–3% cyklu – nie warto |
| `slots_start` (1–15), efekt `add_floor_slot` | istnieje | +1 do +2 z drzewka (posadzka 5×3 = 15 pól, Lada +1 SLOT 120 × 1,5^n) |
| `build_cost_sand_add_s` (−30–0), `build_sand_mult` (0,6–1,5), `free_build_first` (0–2) | istnieje | −10 do −15 s na budowę albo ×0,85; to dźwignia D258 – nie usuwać |

### 2.5 Losowanie ofiar

Każda zwykła ofiara ma Krew + Dusze = 20 (contrite 0/20, light 5/15, medium 10/10, heavy 15/5, hardened 20/0). Miks to więc **gra o sumie zerowej między walutami** – bezpieczny dla D258, ale bez wzrostu całkowitej wartości. `[papier]`, na wagach z `data/victims/*.tres` i logice `VictimSystem._weight_mults`:

| Zmiana | Krew/ofiarę | Dusze/ofiarę |
| --- | --- | --- |
| Zatwardziali ×2 / ×3 | +7% / +13% | −7% / −14% |
| Ciężcy ×2 / ×3 | +8% / +13% | −8% / −13% |
| Ciężcy + Zatwardziali ×3 | +20% | −21% |
| Zatwardziały na czele fali (fala 2 / 4) | +32% / +16% | – |
| rzadcy +2 / +5 / +10 pkt | +6% / +16% / +32% (obie waluty) | |

| Dźwignia | Stan | Bezpieczny zakres |
| --- | --- | --- |
| `victim_weight_mult_hardened` / `_contrite` (0,5–3) | istnieje | ×2–×3 |
| `victim_weight_mult_heavy` / `_medium` / `_light` / `_innocent` | **brak tylko w rejestrze** – kod (`_weight_mults`) czyta `victim_weight_mult_<id>` dla każdego id; wystarczą wiersze w `stats.json` | ×2–×3 (Niewinny ≤ ×2: wartość 60/60 = ×5 zwykłego) |
| `wave_lead_hardened` / `_contrite` (0–2) | istnieje | 1 (2 przy fali 2 = cała fala) |
| `rare_pct_add` (−5–15) | istnieje | drzewko ≤ +5 pkt (+16%) |
| `marked_pct_add` (−6–10) | istnieje | **≤ +1 pkt** – +1 pkt = ×1,15 Naznaczonych, +5 pkt = ×1,83 → Lata (pkt 3) |
| `valuation_mult` (0,5–2) | istnieje | lepiej nie z drzewka (+5% znika w zaokrągleniu do 5, P-027) |
| `survivor_chance_add` (0–30 pkt, cap 0,9), `survivor_chance_mult` (1–2) | istnieje | drzewko ≤ +15 pkt; nasyca się na 3–7 miejscach Chóru i 1–3 kotłach (≈ 1 Ocalony/min już przy +10 pkt na Pokucie T1) |

### 2.6 Pokoje

| Dźwignia | Stan | Bezpieczny zakres |
| --- | --- | --- |
| `alembic_time_mult` (0,5–1,5) | istnieje | ≤ −30% (180 → 125 s) |
| liczba kotłów Alembiku | **brak statu** (`survivors.alembic_cauldrons_start` + zakupy) | +1 |
| `choir_slots_add` (0–3), `choir_income_mult` (0,5–1,5) | istnieje | +1 miejsce; dochód ≤ +20% |
| `crystal_find_mult` (1–3) | istnieje | +1 stopień |
| `hooks_add` (0–3), `hook_bonus_each` (0–0,15), `tray_max` (2–8) | istnieje | +1 Hak; premia Haka 0,05 → ≤ 0,08 |
| `trophy_burn_bonus_sand_s` / `_uses` (T7) | istnieje | ≤ 10 s × 5 (czas skończony) |
| Złom: `scrap_start` (0–20), `salvage_scrap` (0–5), `room_scrapyard_built_at_start` (flaga) | istnieje | start +5; rozbiórka +3 |
| **„więcej Złomu z Maszyny”** – Maszyny dziś nie dają Złomu wcale; produkcja Złomowiska (`backroom.scrapyard_amount` 5/min) nie ma statu | **brak** (np. `scrapyard_rate_mult` albo `scrap_per_victims` = +1 Złom co N przerobionych ofiar) | ≤ +50% przepływu Złomu (5 → 7,5/min = tier III co 80 s); dla „co N ofiar” N ≥ 10 (≈ +1/min przy podaży bazowej). Kryterium D14d: czekanie na Złom ≤ 25% życia |
| Warsztat `build_sand_mult` ×0,85 | istnieje | razem z drzewkiem ≥ 0,7 |

## 3. Ryzyko eksplozji i limity

Model przepływu (z danych):

- podaż S = rozmiar fali / interwał,
- przepustowość T = min(S, pojemność),
- pojemność = sloty / (cykl × `machine_cycle_mult` + 1 s),
- dochód = T × wartość ofiary × (1 + premie) × `blood_mult` × (1 + szansa podwójnego cyklu),
- piasek = min(zabójstwa × 1 s, 15 s/min) + skończone wlewy − tempo × (1 − Okup),
- Lata = T × udział Naznaczonych + 2 za Daninę + Krwawa Godzina.

| Warstwa | Baza | Maks. z danych | Mnożnik |
| --- | --- | --- | --- |
| Podaż S | 2/12 s = 0,167/s | Tłum IV 4/5,6 s; Lata +3; drzewko WAVES −7%; +20% szansy; DRAGNET; Zegar ≈ 1,7/s | **×10** (sama Lada + Lata ×7,5, drzewko ×1,5) |
| Pojemność | 4 sloty / ~9 s ≈ 0,4/s | 15 slotów, cykl ×0,25 (min) ≈ 4/s | ×10 |
| Wartość/ofiarę | 1 | Sito 1,8, rzadcy, BLOOD +49%, DOUBLE | ×2–3 |

- **Gdzie się mnoży** `[sim]`: tempo nic nie daje, dopóki S < pojemności (bezczynność 0,33 → 0,56). Podaż ×2 daje krwawemu ×1,93 Krwi/min. Węzły podaży i tempa mnożą się dopiero razem. Drzewko nie może dawać obu tanio i obok siebie.
- **D258 (drenaż) nie wybuchnie od dochodu**: czas z waluty jest ograniczony (limit zabójstw 15 s/min = 0,25 s/s, T1/T2 po 6 zakupów, Okup 8 stopni). Krew ×1,93 → życie ×0,91.
- **Wybucha za to tempo Lat**: Naznaczony co ~22 ofiary `[papier]` → 0,45/min przy podaży bazowej, 1,9/min przy S = 0,71, 3,4/min przy 1,25. Za szybkie Lata = wygrana < 30 min (P-099) albo Kajdany za szybko.
- **Zapas drenażu na pełnej inwestycji (stałe warstwy)** `[papier]`:
  - wzór: 1,0 × 0,95 (Slow Grains) × 0,96 (Cichy Piasek) × 0,859 (Upuszczenie 5×) × 0,60 (Okup 0,40) − 0,25 (limit zabójstw) ≈ **0,22 s/s**;
  - D258 chce 0,15–0,25. Drzewko może dołożyć **≤ 0,07 s/s stałego czasu**, inaczej grozi nieskończone życie.

| Limit (propozycja do przeprojektowania) | Wartość |
| --- | --- |
| Podaż z drzewka razem (oczekiwane ofiary/s) | ≤ ×1,3 (dziś ×1,5: WAVES 1,075 × szansa 1,10 × DRAGNET 1,20 × Zegar 1,05) |
| Tempo cyklu z drzewka razem | ≤ −25% (dziś −43%), tylko w gałęzi, która też daje podaż |
| Sloty z drzewka | ≤ +2 |
| Mnożnik dochodu jednej waluty (BLOOD/SOULS + DOUBLE + miks) | ≤ +40% na walutę; wyrównać Krew (+49% + 19 pkt podwójnych) i Dusze (+9%) |
| Czas stały z drzewka | ≤ 0,07 s/s (4 s/min) i tylko przez limit zabójstw (`kill_capped`) albo zniżki tempa w `ransom_cap` |
| Czas skończony z drzewka (wlewy) | ≤ 3:00/życie razem (Hymn 2:30 już jest) |
| Lata | żadnego węzła z `marked_pct_add` > +1 pkt ani z Latami wprost; podaż i Naznaczeni nie w jednej gałęzi |
| `ransom_cap` | max 0,40 bez zmian; to jedyny węzeł, który w pełni domyka D258 |

## 4. Ceny orientacyjne `[papier]`

Dziś (D255): Krew 20 → 335 (k = 0…6), NOTABLE 240, KEYSTONE 600; Dusze 10 → 200 / 145 / 360. Dochód (mediany, konto `perki-0`): krwawy ≈ 420 Krwi/min, duszny ≈ 345 Dusz/min; w 30–45 min życia tempo walut rośnie ×3–3,6 (pomiar 20.11). Przy tych cenach pierwszy zakup przypada na 15–26 s, a cały HOOK/FLOOR na kilka minut.

Propozycja: wzór zostaje (×1,6 na pierścień), baza ×2,5. NOTABLE ≈ k4 × 1,8, KEYSTONE ≈ 5 minut dochodu stylu w 15. minucie.

| k | Krew | Dusze | Kiedy kupowany (cel) |
| --- | --- | --- | --- |
| 0 | 50 | 30 | ≥ 0:45 |
| 1 | 80 | 50 | ~1:30 |
| 2 | 130 | 75 | ~3 min |
| 3 | 200 | 125 | ~5 min |
| 4 | 330 | 200 | ~8 min |
| 5 | 520 | 310 | ~12 min |
| 6 | 840 | 500 | ~18 min |
| NOTABLE | 600 + 0:15 | 360 + 0:15 | ~10 min |
| KEYSTONE | 1 500 + 0:45 | 900 + 0:45 | ~20–30 min |

Cała gałąź 7 pierścieni kosztuje wtedy około 2,5× dzisiejszej (DRIVE ≈ 11 000 Krwi). W runie 60 min drzewko domyka się koło 40. minuty, a w życiu 10 min wchodzi 10–15 węzłów, więc wybór zaczyna mieć znaczenie. Te ceny to rachunek – po przeprojektowaniu trzeba je zweryfikować w `macierz_perki_drzewko`.

## 5. Do zamówienia u Mechanika (po decyzji autora co do kształtu drzewka)

1. Wiersze `victim_weight_mult_heavy` / `_medium` / `_light` / `_innocent` w `stats.json` (kod gotowy).
2. Stat produkcji Złomu (`scrapyard_rate_mult` albo `scrap_per_victims`).
3. Staty pomocników: `executioner_blood_add`, `confessor_trial_points_add`, `confessor_survivor_pts`.
4. Stat kotłów Alembiku (`alembic_cauldrons_add`).
5. Sprawdzić, czy `stat_mod wave_size +1` sumuje się z Tłumem i Latami, a `wave_interval_mult` z poziomami Sita.

## 6. Pomiar

Nowy przebieg `sim/wyniki/2026-11-21-drzewko-podaz-vs-tempo/` (mediana [min–max], 3 seedy, `perki-0`, bez drzewka):

| Wariant | Krwawy: życie s | Krew/min | Ofiary/min | Bezczynność | Duszny: życie s | Dusze/min | Bezczynność |
| --- | --- | --- | --- | --- | --- | --- | --- |
| baza | 648 [605–655] | 423 [372–601] | 17,0 | 0,33 | 489 [421–505] | 346 [193–400] | 0,43 |
| cykl ×0,57 | 569 [536–623] | 359 [148–444] | 15,8 | 0,56 | 603 [502–732] | 347 [226–540] | 0,64 |
| podaż ×2 | 587 [475–666] | 817 [366–824] | 27,7 | 0,02 | 445 [396–502] | 336 [245–397] | 0,38 (Sito nadpisuje interwał – bez efektu) |
| podaż ×2 + cykl ×0,57 | 516 [307–517] | 479 [445–533] | 19,6 | 0,14 | 478 [468–505] | 464 [450–532] | 0,61 |

0 odrzuconych akcji. Rozrzut jest duży, a ekonomia bota (zakupy Tłumu) miesza wyniki. Wariantu łączonego nie da się z tego rozstrzygnąć – trzeba 10+ seedów, gdy powstanie nowe drzewko.
