# Drzewko Maszyny – ulepszenia na to życie (D269)

> Kanon: `../DECYZJE.md` D269 (21.11.2026). Propozycja z uzasadnieniem, mapą stary → nowy i limitami: `propozycja_2026-11-21_drzewko_w_runie.md`. Zastępuje D3 (70 węzłów, proporcja 22/22/13/13) i D255 (waluta per gałąź). Historia dawnych 70 zębatek: git. **Wszystkie liczby ROBOCZE** (stroi Analityk po etapie 1, Q-332).

## 1. Zasady

- Drzewko kupuje się **w trakcie życia za Krew albo Dusze** (waluta per węzeł, kolumna `cur`; kolor ramki = waluta), plus piasek dopłaty przy NOTABLE i KEYSTONE. Reset po śmierci, bez zwrotu. Ekran decyzji – piasek stoi (`Hourglass.push_pause("upgrade_tree")`).
- **Gałąź = obszar, tor = podtemat, węzeł = pomysł.** Każdy węzeł ma własną nazwę, zero numerów rzymskich.
- Struktura: 4 gałęzie × 5 pierścieni (k = 0…4) × 3 tory + 1 KEYSTONE = **64 węzły**. Pierścień 0 = płaski kręgosłup, 1–3 = warunkowe i zmiany zachowania, 4 = zwieńczenie z wadą albo warunkiem.
- **Typy (kolumna `style`):** `flat` (koło, zawsze działa) · `cond` (sześciokąt, działa, gdy spełniony jest widoczny warunek; żeton stanu w Piwnicy) · `flaw` (kwadrat z pęknięciem, mocny, ale z jawnym kosztem w tym samym zdaniu; nigdy w `sand_rate_mult` ani `quiet_sand_pct`, D145) · `notable` (jedyny: PRASA KRWI) · `keystone` (zmiana zasad, 1 na gałąź).
- Sąsiedztwo, rury, pozycje i `requires_all` (D241: środkowy tor od pierścienia 2 wymaga poprzednika i obu węzłów bocznych tego pierścienia) – wyłącznie z generatora i `balance.json → upgrade_tree`.
- **Węzły [N]** (kolumna `planned` = numer zamówienia z propozycji §6.1) są widoczne i niekupowalne (przygaszone), nie blokują toru; działają po Q-333 (etap 2).
- Każdy węzeł zmieniający miks ofiar ma lustro w drugiej walucie i wadę. S5, D2, E2: żaden węzeł nie odblokowuje schematu, nie dotyka zakładów ani Kopert; brak węzłów z Naznaczonymi i Latami; capy `trial_survive_cap` 0,95 i `survivor_chance_cap` 0,90 nietknięte.
- Limity Analityka (podaż ≤ ×1,3, cykl ≤ −25%, Gniazda ≤ +2, dochód ≤ +40% na walutę, czas stały ≤ 0,07 s/s, wlewy skończone ≤ 3:00): tabela kontrolna w propozycji §5; weryfikuje Q-332.

## 2. Gałęzie i tory

| Gałąź | Podtytuł na ekranie | Tor 0 | Tor 1 (środkowy, D241) | Tor 2 | KEYSTONE | Węzły Kr / Du |
| --- | --- | --- | --- | --- | --- | --- |
| **DRIVE** | MACHINES & HANDS | BUDOWA I GNIAZDA (`bs`) | TEMPO (`tm`) | POMOCNICY (`hp`) | NIGHT SHIFT / ZMIANA NOCNA | 11 / 5 |
| **HOOK** | THE CHUTE | FALE (`wv`) | LICZBA OFIAR (`sz`) | LOSOWANIE (`dr`) | THE JAM / ZATOR | 6 / 10 |
| **SPRING** | THE HARVEST | KREW (`bl`) | DUSZE I OCALENIE (`so`) | PRÓBA (`pr`) | IRON JAWS / ŻELAZNE SZCZĘKI | 8 / 8 |
| **FLOOR** | THE BACKROOM | ALEMBIK I CHÓR (`ch`) | HAKI I PIEC (`hk`) | ZŁOMOWISKO I WARSZTAT (`sc`) | CRUCIBLE / TYGIEL | 9 / 7 |

Id: `<gałąź>_<kod toru>_<pierścień>` (np. `drive_tm_2`), KEYSTONE `<gałąź>_keystone`.

## 3. Ceny

**Ceny nie są w tabeli** – `data/balance.json → upgrade_tree`: `ring_cost_blood` [60, 100, 165, 270, 440], `ring_cost_souls` [35, 60, 100, 165, 265] (po pierścieniu k), NOTABLE `notable_cost_blood` 600 + `notable_sand_s` 0:15, KEYSTONE `keystone_cost_blood` 1500 / `keystone_cost_souls` 900 + `keystone_sand_s` 0:45. Ceny nie drożeją z zakupem. Zakup: waluta ≥ cena i piasek > dopłata (zakup nie zabija).

## 4. Węzły

### 4.1 Kolumny

Format czyta `tools/data/gen_upgrade_nodes.py` (docstring: kolumny, jednostki, `op`, `extra`, `effects`). `stat`/`value`/`unit` = główny mod; `extra` = dalsze mody `stat wartość jedn. [op]; …`; `effects` = lista efektów z `effects_catalog.json`; `planned` puste = kupowalny. `icon` = tag `icon_cog_<nazwa>`.

### 4.2 Obszary A–H (czytelny skrót)

A. Pomocnicy: `drive_hp_*`, `drive_tm_2`, `drive_keystone` · B. Szybkość fal: `hook_wv_*`, `hook_keystone` · C. Liczba ofiar: `hook_sz_*`, `hook_wv_2` · D. Maszyny i Gniazda: `drive_tm_*`, `drive_bs_2..4` · E. Losowanie i Ocalenie: `hook_dr_*`, `spring_so_*` · F. Pokoje: `floor_*` · G. Czas i piasek: `drive_bs_0..1`, `hook_dr_3`, `spring_bl_3`, `spring_pr_4`, `floor_ch_2` · H. Łup i Próba: `spring_bl_*`, `spring_so_*`, `spring_pr_*`, `spring_keystone`. Pełne opisy z liczbami i pochodzeniem każdego węzła: propozycja §3 oraz teksty `NODE_<ID>_DESC` w `locale/strings.csv`.

### 4.3 Tabela węzłów (źródło generatora; 64 wiersze)

| id | style | cur | stat | value | unit | op | extra | effects | planned | icon | status | name_en | name_pl | note |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| drive_bs_0 | flat | blood | `build_cost_sand_add_s` | -10 | s |  |  |  |  | lever | ready | STURDY LEVER | MOCNA DŹWIGNIA | ROBOCZE |
| drive_bs_1 | flat | blood | `free_build_first` | 1 | count |  |  |  |  | lever | ready | FIRST CAST | PIERWSZY ODLEW | ROBOCZE |
| drive_bs_2 | flat | blood | `slots_start` | 1 | count |  |  |  |  | lever | ready | NEW SEAT | NOWE STANOWISKO | ROBOCZE |
| drive_bs_3 | flaw | blood | `slots_start` | 1 | count |  | build_sand_mult 25 % layer |  |  | lever | ready | CRAMPED CELLAR | CIASNA PIWNICA | ROBOCZE |
| drive_bs_4 | flat | souls | `salvage_currency_pct` | 50 | pts |  |  |  |  | lever | ready | REFUND VEIN | ŻYŁA ZWROTU | ROBOCZE |
| drive_tm_0 | flat | blood | `machine_cycle_mult` | -5 | % |  |  |  |  | oilcan | ready | OIL CAN | OLIWIARKA | ROBOCZE |
| drive_tm_1 | cond | blood |  |  |  |  |  | [{"type": "cond_stat_mod", "stat": "machine_cycle_mult", "op": "mult", "value": 0.92, "cond": {"kind": "rings_waiting_min", "min": 3}}] | N2 | oilcan | draft | BACKLOG BELLOWS | MIECH NAPORU | ROBOCZE |
| drive_tm_2 | cond | blood | `helper_streak_speed_mult` | 25 | % |  | helper_streak_n 5 count |  | N6 | oilcan | draft | EXECUTIONER'S RHYTHM | RYTM KATA | ROBOCZE |
| drive_tm_3 | flaw | blood | `machine_cycle_mult_verdict` | -12 | % |  | blood_mult_verdict -6 % |  |  | oilcan | ready | OVERDRIVE: VERDICT | PRZECIĄŻENIE WYROKU | ROBOCZE |
| drive_tm_4 | flaw | souls | `machine_cycle_mult_penance` | -12 | % |  | souls_mult_penance -6 % |  |  | oilcan | ready | OVERDRIVE: PENANCE | PRZECIĄŻENIE POKUTY | ROBOCZE |
| drive_hp_0 | flat | blood |  |  |  |  |  | [{"type": "hire_helper", "class": "executioner"}] |  | bowl | ready | APPRENTICE | UCZEŃ | ROBOCZE |
| drive_hp_1 | flat | souls |  |  |  |  |  | [{"type": "hire_helper", "class": "confessor"}] |  | bowl | ready | SMALL BELL | DZWONEK | ROBOCZE |
| drive_hp_2 | flat | souls | `helper_upkeep_mult_executioner` | -25 | % |  | helper_upkeep_mult_confessor -25 % |  |  | bowl | ready | SHARED BOWL | WSPÓLNA MISA | ROBOCZE |
| drive_hp_3 | flat | blood | `executioner_blood_add` | 10 | % |  |  |  | N7 | bowl | draft | BLOODY APRON | ZAKRWAWIONY FARTUCH | ROBOCZE |
| drive_hp_4 | flaw | souls | `confessor_trial_points_add` | 10 | pts |  | helper_machine_cycle_mult_confessor 15 % |  | N7 | bowl | draft | CONFESSOR'S HOOD | KAPTUR SPOWIEDNIKA | ROBOCZE |
| drive_keystone | keystone | blood | `helper_upkeep_mult_executioner` | 25 | % |  | helper_upkeep_mult_confessor 25 % | [{"type": "cond_stat_mod", "stat": "helper_machine_speed_mult", "op": "mult", "value": 1.5, "cond": {"kind": "sand_below_s", "min": 60}}, {"type": "cond_stat_mod", "stat": "machine_cycle_mult", "op": "mult", "value": 0.9, "cond": {"kind": "sand_below_s", "min": 60}}] | N2 | night_shift | draft | NIGHT SHIFT | ZMIANA NOCNA | ROBOCZE |
| hook_wv_0 | flat | souls | `wave_interval_mult` | -5 | % |  |  |  |  | bell | ready | LURE LAMP | LAMPA-WABIK | ROBOCZE |
| hook_wv_1 | cond | blood | `wave_rush_on_empty` | 1 | count |  | wave_rush_cooldown_s 45 s |  | N3 | bell | draft | CHUTE BELL | DZWON ZSYPU | ROBOCZE |
| hook_wv_2 | flat | souls |  |  |  |  |  | [{"type": "periodic", "every_s": 180, "effect": {"type": "summon_next_victim", "weight": "medium"}}] |  | bell | ready | HANGMAN'S CLOCK | ZEGAR WISIELCA | ROBOCZE |
| hook_wv_3 | flaw | blood | `wave_interval_mult` | -5 | % |  | lost_victim_sand_s 2 s |  | N4 | bell | draft | HUNGRY CHUTE | GŁODNY ZSYP | ROBOCZE |
| hook_wv_4 | cond | souls | `wave_rush_on_trial` | 1 | count |  | wave_rush_cooldown_s 30 s |  | N3 | bell | draft | TRIAL BELL | DZWON PRÓB | ROBOCZE |
| hook_sz_0 | flat | souls | `wave_extra_chance_pct` | 8 | pts |  |  |  |  | lurelamp | ready | WIDE LAMP | SZEROKA LAMPA | ROBOCZE |
| hook_sz_1 | cond | blood |  |  |  |  |  | [{"type": "cond_stat_mod", "stat": "wave_size_cond_add", "op": "add", "value": 1, "cond": {"kind": "streak_min", "min": 5}}] | N2+N5 | lurelamp | draft | BUTCHER'S MARKET | RZEŹNICKI TARG | ROBOCZE |
| hook_sz_2 | cond | souls |  |  |  |  |  | [{"type": "cond_stat_mod", "stat": "wave_size_cond_add", "op": "add", "value": 1, "cond": {"kind": "choir_min", "min": 3}}] | N2+N5 | lurelamp | draft | PROCESSION | PROCESJA | ROBOCZE |
| hook_sz_3 | cond | blood |  |  |  |  |  | [{"type": "cond_stat_mod", "stat": "wave_size_cond_add", "op": "add", "value": 1, "cond": {"kind": "rings_free_min", "min": 3}}] | N2+N5 | lurelamp | draft | WIDE MOUTH | SZEROKA PASZCZA | ROBOCZE |
| hook_sz_4 | cond | souls |  |  |  |  |  | [{"type": "cond_stat_mod", "stat": "wave_size_cond_add", "op": "add", "value": 1, "cond": {"kind": "sand_below_s", "min": 60}}] | N2+N5 | lurelamp | draft | LAST CALL | OSTATNIE WEZWANIE | ROBOCZE |
| hook_dr_0 | flat | souls | `rare_pct_add` | 3 | pts |  |  |  |  | chain | ready | GOLD CHAIN | ZŁOTY ŁAŃCUCH | ROBOCZE |
| hook_dr_1 | flaw | blood | `victim_weight_mult_heavy` | 60 | % |  | victim_weight_mult_light -40 % |  | N1 | hand | draft | HEAVY HAND | CIĘŻKA RĘKA | ROBOCZE |
| hook_dr_2 | flat | blood | `wave_lead_hardened` | 1 | count |  |  |  |  | chain | ready | BLOOD TITHE WAVE | KRWAWA DZIESIĘCINA | ROBOCZE |
| hook_dr_3 | flat | souls | `ransom_cap` | 25 | % |  | wave_lead_contrite 1 count |  |  | ransom | ready | RANSOM CHAIN | ŁAŃCUCH OKUPU | D258 · ROBOCZE |
| hook_dr_4 | flaw | souls | `victim_weight_mult_light` | 60 | % |  | victim_weight_mult_heavy -40 % |  | N1 | hand | draft | LIGHT HAND | LEKKA RĘKA | ROBOCZE |
| hook_keystone | keystone | souls | `wave_interval_mult` | 50 | % |  | wave_size 1 count |  | N5 | jam | draft | THE JAM | ZATOR | ROBOCZE |
| spring_bl_0 | flat | blood | `blood_mult` | 5 | % |  |  |  |  | keenedge | ready | KEEN EDGE | OSTRZE | ROBOCZE |
| spring_bl_1 | flat | blood | `streak_window_s` | 2 | s |  |  |  |  | keenedge | ready | SLOW HANDS | WOLNE DŁONIE | ROBOCZE |
| spring_bl_2 | flat | blood | `cycle_double_every_n` | 12 | nth |  |  |  |  | crank | ready | RUNAWAY WHEEL | ZERWANE KOŁO | ROBOCZE |
| spring_bl_3 | cond | blood | `double_cycle_sand_s` | 2 | s |  |  |  |  | crank | ready | STOLEN HOUR | UKRADZIONA GODZINA | ROBOCZE |
| spring_bl_4 | cond | blood | `trophy_pts_per_streak_step` | 1 | pts |  | trophy_pts_per_streak_from 5 count; trophy_pts_per_streak_cap 8 count |  | N8 | tally | draft | BUTCHER'S TALLY | RACHUNEK RZEŹNIKA | ROBOCZE |
| spring_so_0 | flat | souls | `souls_mult` | 8 | % |  |  |  |  | aureola_moneta | ready | SOUL COIN | MONETA DUSZ | ROBOCZE |
| spring_so_1 | flat | souls | `survivor_chance_add` | 3 | pts |  |  |  |  | aureola | ready | HALO | AUREOLA | ROBOCZE |
| spring_so_2 | cond | souls |  |  |  |  |  | [{"type": "cond_stat_mod", "stat": "survivor_chance_add", "op": "add", "value": 6, "cond": {"kind": "choir_not_full"}}] | N2 | aureola | draft | DEATHBED CONFESSION | SPOWIEDŹ NA ŁOŻU | ROBOCZE |
| spring_so_3 | notable | blood | `souls_mult` | 5 | % |  |  | [{"type": "counter_item_unlock", "item": "press"}] |  | coil | ready | BLOOD PRESS | PRASA KRWI | ROBOCZE |
| spring_so_4 | flaw | souls | `survivor_chance_add` | 6 | pts |  | machine_cycle_mult_penance 10 % |  |  | aureola | ready | LAST RITES | OSTATNIE NAMASZCZENIE | ROBOCZE |
| spring_pr_0 | flat | souls | `trial_survive_add` | 3 | pts |  |  |  |  | weight | ready | WEIGHT | ODWAŻNIK | ROBOCZE |
| spring_pr_1 | flat | souls | `trial_death_souls_pct` | 25 | pts |  |  |  |  | weight | ready | DEAD WEIGHT | MARTWY CIĘŻAR | ROBOCZE |
| spring_pr_2 | flaw | blood | `trial_loot_mult` | 25 | % |  | trial_survive_add -4 pts |  |  | weight | ready | LOADED PURSE | OBCIĄŻONA SAKIEWKA | ROBOCZE |
| spring_pr_3 | cond | souls |  |  |  |  |  | [{"type": "event_hook", "event": "trial_resolved", "where": {"survived": false}, "effect": {"type": "next_trial_points", "value": 6, "n": 1}}] |  | weight | ready | BAD LUCK CHARM | TALIZMAN PECHA | N13 · ROBOCZE |
| spring_pr_4 | cond | souls | `trial_survive_sand_s` | 3 | s |  | trial_survive_sand_uses 10 count |  | N11 | weight | draft | FRIGHT DIVIDEND | DYWIDENDA STRACHU | ROBOCZE |
| spring_keystone | keystone | blood | `blood_mult_verdict` | 10 | % |  | trophy_chance_add 6 pts; souls_mult_penance -20 % |  |  | iron_jaws | ready | IRON JAWS | ŻELAZNE SZCZĘKI | ROBOCZE |
| floor_ch_0 | flat | souls | `alembic_time_mult` | -10 | % |  |  |  |  | kociol | ready | CAULDRON | KOCIOŁ | ROBOCZE |
| floor_ch_1 | flat | souls | `choir_slots_add` | 1 | count |  |  |  |  | aureola | ready | EXTRA PEW | DODATKOWA ŁAWA | ROBOCZE |
| floor_ch_2 | flat | souls | `choir_join_sand_s` | 15 | s |  | choir_join_sand_uses 10 count |  |  | aureola | ready | CHOIR HYMN | HYMN CHÓRU | D256 T5 · ROBOCZE |
| floor_ch_3 | cond | souls |  |  |  |  |  | [{"type": "event_hook", "event": "choir_joined", "effect": {"type": "alembic_progress_add_s", "value": 20}}] | N10 | kociol | draft | CHOIR FEEDS THE CAULDRON | CHÓR KARMI KOCIOŁ | ROBOCZE |
| floor_ch_4 | flaw | souls | `alembic_time_mult` | -20 | % |  | alembic_no_rare 1 count |  | N10 | kociol | draft | QUICK BOIL | SZYBKI WAR | ROBOCZE |
| floor_hk_0 | flat | blood | `trophy_chance_add` | 4 | pts |  |  |  |  | meathook | ready | MEAT HOOK | HAK RZEŹNICKI | ROBOCZE |
| floor_hk_1 | flat | blood | `hooks_add` | 1 | count |  |  |  |  | meathook | ready | SPARE HOOK | DODATKOWY HAK | ROBOCZE |
| floor_hk_2 | cond | blood |  |  |  |  |  | [{"type": "event_hook", "event": "trophy_burnt", "effect": {"type": "add_scrap", "value": 1}}] |  | meathook | ready | SCRAP FURNACE | PIEC NA ZŁOM | ROBOCZE |
| floor_hk_3 | flat | blood | `hook_bonus_each` | 3 | % |  |  |  |  | meathook | ready | RIPE HOOKS | DOJRZAŁE HAKI | ROBOCZE |
| floor_hk_4 | cond | blood |  |  |  |  |  | [{"type": "cond_stat_mod", "stat": "trophy_chance_add", "op": "add", "value": 4, "cond": {"kind": "hooks_occupied_min", "min": 2}}] | N2 | meathook | draft | FULL HOOKS | PEŁNE HAKI | ROBOCZE |
| floor_sc_0 | cond | blood |  |  |  |  |  | [{"type": "event_hook", "event": "victim_died", "where": {"family": "verdict"}, "every_n": 10, "effect": {"type": "add_scrap", "value": 1}}] | N9 | scrap | draft | SCRAP FROM THE BONE | ZŁOM Z KOŚCI | ROBOCZE |
| floor_sc_1 | flat | blood | `salvage_scrap` | 2 | count |  |  |  |  | scrap | ready | SCRAPPER'S HAND | RĘKA ZŁOMIARZA | ROBOCZE |
| floor_sc_2 | flaw | blood | `scrapyard_rate_mult` | 50 | % |  | scrapyard_upkeep_blood 5 count |  | N9 | scrap | draft | SCRAPYARD OVERTIME | NADGODZINY ZŁOMOWISKA | ROBOCZE |
| floor_sc_3 | flat | blood | `build_sand_mult` | -8 | % | layer |  |  |  | scrap | ready | MASTER'S WORKSHOP | WARSZTAT MISTRZA | ROBOCZE |
| floor_sc_4 | flat | souls | `alembic_cauldrons_add` | 1 | count |  |  |  | N10 | kociol | draft | SECOND CAULDRON | DRUGI KOCIOŁ | ROBOCZE |
| floor_keystone | keystone | souls | `crystal_find_mult` | 1 | step |  |  |  |  | crucible | ready | CRUCIBLE | TYGIEL | ROBOCZE |

Stan: 40 węzłów kupowalnych (istniejące staty i efekty), 24 węzły [N] (`planned`) czekają na Q-333. Zamówienia N1–N13: propozycja §6.1.

## 5. Ikony

`icon` w tabeli to nazwa pliku `icon_cog_<nazwa>`; nowe (status `missing` w `data/assets.json`, Q-330 pkt 7): `bowl`, `bell`, `night_shift`, `jam`, `scrap`, `hand`. Do czasu grafiki węzły pokazują ikonę zastępczą wg Grafika.
