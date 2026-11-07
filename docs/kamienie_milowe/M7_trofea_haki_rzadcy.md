# M7 – Trofea, Haki, rzadcy, Tłum i Sito

**Szacunek:** 2 dni · **Gałąź:** `m07-trofea-rzadcy` · **Zależy od:** M6 · **Test z autorem:** nie

> **[Poprawka spójności po D100–D111 (Kustosz, 2026-11-07, Q-144; D83)]** Oryginalny tekst kamienia zostaje, wartości zastąpione są przekreślone, obowiązujące – pogrubione: Naznaczeni **2% + 1 pp** (D100, kryterium **8,5–9,5%**, susza wg rozkładu, limit testu 47); Piec **+0:10**, Zegar **+0:15**, oba **w limicie zabójstw C3 15 s/min**, UI pokazuje piasek po limicie (`· CAP`, `KILL LIMIT n LEFT`) – D101, zmiana kanonu Z1; Kwarc w Pokucie w limicie C3 (D101); Hak +5%, **model premii addytywny** (Granat w sumie) – D102; Blizna ze spalenia tylko z 5 Trofeów Szczególnych, Klepsydra Naznaczonego bez Blizny – D103; P-042/P-045/P-047 odłożone do M9 (D104); id Trofeum `marked_glass` = **`marked_hourglass`** w kodzie (`SLOWNIK.md` §18); akcje `buy_crowd`/`buy_sieve` zamiast `upgrade_chute`; stat `hook_bonus_each` zamiast `hook_blood_add`. Test z autorem po M7: brak (D59, D83).

---

## 1. Cel

Druga strona dodatkowego łupu: **Trofea**. `TrophySystem` – `+1 TROPHY` nad Maszyną, taca w Hakowni (max 4, piąte spala najstarsze z komunikatem), **Haki** (start 2, +50/100/150 Krwi, max 5; powieszone +5% Krwi każde), **Piec** (spalenie ~~+0:20~~ **+0:10 w limicie zabójstw C3** – D101), specjalne Trofea Szczególnych (efekt po spaleniu: Zegar ~~+0:30~~ **+0:15 w limicie** (D101), Młot 15 Złomu, Sakiewka 100 Krwi, Talia darmowa Koperta – M8, Różaniec – Ocalony z Chóru pomocnikiem za darmo) i Klepsydra Naznaczonego (+2 lata – M9; nie da się powiesić). **Rzadcy jako ofiary**: Niewinny i 5 **Szczególnych** (Zegarmistrz, Kowal, Lichwiarz, Hazardzista, Kapłan) ze sprite'ami HD 32×48, czerwoną poświatą, własnym dźwiękiem (M12), ramką wyceny `alarm`, wycena 30/30, −15 pkt w Próbie (kara Szczególnego, nie pomocnika – zostaje), ×2 czasu pracy; pomocnik ich nie bierze; w Chórze efekt własny (dane z M6 ożywają); w Alembiku tabela `special`. **Naznaczeni** (~~6%~~ **2%** + 1 pp/ofiarę – D100 bez, ikona klepsydry; zabij Wyrok +4 lata, ocal Próba +1 rok/30 s × 6, Pokuta nic; Wyrok II+ → Klepsydra Naznaczonego) – lata jako licznik `Run.years` już w M7 (HUD pokazuje `YEARS n` bez Progu – pełny `YearsSystem` w M9). **Tłum i Sito** – ulepszenia Zsypu (pierścień = poziom Tłumu – D28; ceny na ścianie 40/80/160/320 Krwi, makieta `RING 60/120` do poprawki, Sita 50/100/200/400 Dusz; mnożniki wyceny, pierścienie, fale, udział rzadkich i Lekkich). Ekran **Hakownia z Piecem**, zakładka ROOMS pełna (wszystkie pomieszczenia prawdziwe).

## 2. Zakres

**Wchodzi:**
- `VictimDef` rzadcy: `innocent` (już; sprite HD + glow), `special_clockmaker/smith/usurer/gambler/priest` (share łącznie 5% rzadkich z O1: Niewinny 3% + Szczególni 2% łącznie → 0,4% każdy; Sito podnosi) – **ROBOCZE podział**; pola `is_rare`, `special_id`, `trial_points_add −15`, `work_time_mult 2.0`, `blood/souls 30/30`.
- `VictimSystem`: `rare_share` z Sita, Niewinny ×2 przy Sicie 4; Naznaczeni: `marked = Rng.roll(&"marked", p_marked)`; `p_marked = base ~~6%~~ **2%** (D100) + 1 pp × victims_since_marked` (reset po trafieniu); Naznaczony może być dowolnego Ciężaru (także rzadki? – **ROBOCZE: nie – rzadcy nie bywają Naznaczeni**); widoczna szansa w tooltipie Zsypu (`MARKED 9%`).
- `TrophySystem`: `tray: Array[TrophyInst {id, kind: common/special_<id>/marked_hourglass, from_victim, created_tick}]`, `hooks: {count: 2, hung: []}`, `add(trophy)` → jeśli `tray.size() == 4` → `burn(oldest, auto=true)` + komunikat `TRAY FULL · TOOTH BURNT · +0:10` (~~+0:20~~, D101; z `· CAP`, gdy limit zabójstw ucina); `hang(trophy)` (wolny Hak; `marked_hourglass` nie), `burn(trophy)` (Piec: common ~~+0:20~~ **+0:10 w limicie C3** – D101; special efekt; marked +2 lata), `unhang_and_burn`, `buy_hook()` (50/100/150, max 5), `hooks_bonus()` = `0.05 × hung.size()` → `ResolveSystem` (sumuje się z innymi % – `(1 + streak + hooks + …)`? – **K2/Z1: „premia sumuje się z innymi premiami procentowymi” → model addytywny: `blood × (1 + streak_bonus + hooks_bonus + helper_bonus_0.15 + sin_0.5)`** – ale Granat „+50%” i Kadź „×2” to mnożniki Maszyny… **ROBOCZE: premie procentowe (Passa, Haki, Kat, grzech) dodają się do jednego współczynnika; ~~`loot_mult` Maszyny i kryształ Granat mnożą~~ → **D102: Granat i Kołowrót także w jednej sumie addytywnej (`resolve.bonus_model` `additive`, `mechaniki/02` §2.3)** – zmiana w `ResolveSystem` z M2, zgłosić; `badge_unseen_special: int` (czerwony wykrzyknik, dopóki gracz nie obejrzy Hakowni).
- Źródła Trofeów: Wyrok II/III 5/10%, Próba I/II/III 30/40/60% (+10 Kat), zabity Szczególny → zawsze specjalne, zabity Naznaczony w Wyroku II+ → zawsze `marked_hourglass` (**dodatkowo do +4 lat**).
- Specjalne Trofea – efekty: `clock` ~~+0:30~~ **+0:15 w limicie** (D101), `hammer` 15 Złomu, `purse` 100 Krwi, `deck` darmowa Koperta (M8 – w M7 `Run.free_envelopes += 1` licznik), `rosary` → jeden Ocalony z Chóru zostaje pomocnikiem za darmo (gracz wybiera członka i klasę; jeśli Chór pusty → **ROBOCZE: +0:20**), `marked_hourglass` +2 lata. **Blizna ze spalenia (D6, ROBOCZE):** spalenie **specjalnego** Trofeum (Szczególnego albo `marked_hourglass`) daje dodatkowo `scar_found(1)` (`+1` nad Piecem) – jedno z dwóch bardzo rzadkich źródeł Blizn w życiu (drugie: Alembik, M6).
- Szczególni w Chórze (dane M6 `choir_specials.json` → kod w `SurvivorSystem`): Zegarmistrz +0:05/min, Kowal 5 Złomu/2 min, Lichwiarz 5% Dusz/min max 25, Hazardzista +5 pkt we wszystkich Próbach (stat `trial_points_add` source `choir:gambler`), Kapłan: rekrutacja darmowa (`recruit_cost_mult` → 0). Szczególnych **nie da się zrekrutować** (P5) – `survivor_recruit` disabled dla `special`.
- `ChuteSystem`: Tłum (`crowd_level` 0–4: pierścienie 4→8, fala 2/15 → 4/7 s, wycena ×1,0→×0,7) i Sito (`sieve_level` 0–4: wycena ×1,0→×1,8, rzadcy 5→18%, Lekcy 30→50%, fala 15→19 s); mnożniki się mnożą; zakup z Piwnicy (klik mocowania → `buy_crowd`) i z tooltipu Zsypu (`buy_sieve`); Sito przesuwa Ciężary: `light_share` rośnie kosztem `heavy` proporcjonalnie (**ROBOCZE: odejmuje po równo z medium/heavy/hardened**); „Niewinni 2× częściej” przy Sicie 4.
- `Run.years` + `YearsSystem` **minimalny** (tylko licznik + źródła z Naznaczonych; czas/Próg/Kajdany M9): `add_years(n, source)` emituje `years_changed`; HUD `YEARS 4` obok Klepsydry (bez paska Progu – M9).
- Ekran **Hakownia z Piecem** (`ScreenHooks.html`): belka z Hakami (`hook.png`), taca `3/4` z Trofeami (`trophy-tooth/mask/hair/clock/glass`), suma `+10%`, Piec (`furnace-cold/burn-0..3`), `HOOK 50 BLOOD` zakup; klik Trofeum → `HANG` / `BURN` (+ opis efektu specjalnego), powieszone → `TAKE DOWN & BURN`.
- Zakładka ROOMS pełna: wszystkie 7 pomieszczeń prawdziwe; skróty `TRAY 3/4 !`, `HOOKS 2/2`.
- Sprite'y HD rzadkich 32×48 ×2, poświata (obrys 1 px `alarm` + dither `scab`, 2 klatki pulsu), ramka wyceny `alarm`, własny dźwięk (hak w M12), Naznaczony: ikona klepsydry na plakietce.
- Akcje: `trophy_hang {trophy}`, `trophy_burn {trophy}`, `trophy_unhang_burn`, `buy_hook`, `buy_crowd`, `buy_sieve`, `rosary_pick {member, class}`, `open_room hooks`.
- Perki: Richer Damned (mask/sack +20%) – od M3 ✓; nic nowego z drzewa.

**NIE wchodzi:** Lata z czasu, Próg, Kajdany, Scena (M9 – `YearsSystem` to tylko licznik), Talia → Koperta (M8 dopina licznik), karty przyzwania Niewinnego/Ciężkiego (M8), dźwięki (M12), limit czekania rzadkich i Dyby (poza MVP), wariant „latowy” Szczególnych (max 1 na życie po 10. min – **L2**: ROBOCZE: w M7 Szczególni nie dają lat; latowy wariant = Zegarmistrz w Chórze +0,25 roku/min – M9 rozważy).

## 3. Zależności

M6 (Chór/Alembik/pomocnicy). Grafika: `Characters/victim-innocent/clockmaker/smith/usurer/gambler/priest.png` 24×36 (**uwaga: system ma 24×36, kanon O5 mówi 32×48 HD** – grafik przerysowuje do 32×48 albo używamy 24×36 ×3 = 72×108 vs zwykli 20×32? – **system designu ma zwykłych 24×36 ×3**; przyjmujemy: zwykli 24×36 ×3, rzadcy `glow` 36×52 ×3 – czyli rzadcy wyróżniają się poświatą i rozmiarem 36×52; zgłosić rozbieżność O5 vs system), `glow-1/2`, `Backroom/hook, beam, trophy-*, furnace-*, map-tray, bg-hooks`, makieta `ScreenHooks.html`.

## 4. Mechaniki

- `../DECYZJE.md`: O2, O5, O6, Z1, Z2, P2 (Szczególni w Chórze), P5, K1, L2 (Naznaczeni), D6, D10, D23, D28.
- `../mechaniki/08_trofea_haki_zaplecze_lada.md` (Trofea, Haki, Piec), `../mechaniki/05_ofiary_i_zsyp.md` (rzadcy, Naznaczeni, Tłum/Sito) – istnieją, mechanik uzupełnia (z Kolejki v3 §2, §4, §7; Lata 3.2; Krew i Dusze 2.6 z poprawką Z2).

## 5. Pliki do utworzenia / zmiany

| Ścieżka | Zawartość |
| --- | --- |
| `data/victims/special_clockmaker.tres` … (5) | `id`, `special_id`, `weight_share` 0.004 (ROBOCZE), `blood 30`, `souls 30`, `is_rare true`, `work_time_mult 2.0`, `trial_points_add −15`, `sprite` HD + `glow`, `trophy_special: clock/hammer/purse/deck/rosary` |
| `data/victims/innocent.tres` (zmiana) | sprite HD + glow, `trophy_special: ""` |
| `data/trophies.json` | `{"common": {"burn": {"add_sand_s": 10}, "hang": true}, "clock": {"burn": {"add_sand_s": 15}, "hang": true, "icon": "trophy-clock"}, "hammer": {"burn": {"add_scrap": 15}}, "purse": {"burn": {"add_blood": 100}}, "deck": {"burn": {"free_envelope": 1}}, "rosary": {"burn": {"choir_to_helper_free": 1, "fallback_add_sand_s": 20}}, "marked_hourglass": {"burn": {"add_years": 2}, "hang": false, "icon": "trophy-glass"}}` |
| `data/chute_upgrades.json` | `crowd: [{cost: 40, rings: 5, wave: 3, interval_s: 13, value_mult: 0.9}, {80, 6, 3, 11, 0.8}, {160, 7, 4, 9, 0.75}, {320, 8, 4, 7, 0.7}]`, `sieve: [{cost: 50, value_mult: 1.2, rare_pct: 8, light_pct: 35, interval_s: 16}, {100, 1.4, 11, 40, 17}, {200, 1.6, 14, 45, 18}, {400, 1.8, 18, 50, 19, innocent_x2: true}]` |
| `scripts/systems/trophy_system.gd` | jak §2; zdarzenia: `trophy_added {kind, from}`, `trophy_auto_burnt {kind, effect}`, `trophy_hung`, `trophy_burnt {kind, effect}`, `hook_bought {count}`, `trophy_special_unseen {n}` |
| `scripts/systems/victim_system.gd` (zmiana) | rzadcy z `rare_pct` (Sito), `innocent_x2`, Szczególni równo; Naznaczeni `p_marked`; `light_pct` z Sita przesuwa Ciężary; `value_mult` Tłum × Sito w wycenie; `marked_chance_now()` dla tooltipu |
| `scripts/systems/chute_system.gd` (zmiana) | `crowd_level`, `sieve_level`, `buy_crowd()`, `buy_sieve()`, parametry fal/pierścieni z tabel; `rings_count = 4 + crowd + stat(rings_bonus) + card (M8)` |
| `scripts/systems/resolve_system.gd` (zmiana) | model premii addytywny (ROBOCZE); Trofea: `trophy_dropped` → `TrophySystem.add`; zabity Szczególny → `special`; Naznaczony: Wyrok → `years +4`; Wyrok tier ≥ 2 → `marked_hourglass`; Próba przeżycie → `YearsSystem.add_stream(1 rok / 30 s × 6, source=marked)`; Pokuta → nic (`marked_lost`); rzadcy `trial_points_add` |
| `scripts/systems/years_system.gd` (minimalny) | `class_name YearsSystem`; `years: int`, `streams: Array[{left, every_ticks, amount, remaining}]`; `add_years(n, source)`, `add_stream(...)`; `tick()` obsługuje strumienie (przepadają przy śmierci); emit `years_changed {years, delta, source}`; M9 rozbuduje |
| `scripts/systems/survivor_system.gd` (zmiana) | Szczególni w `special_seat` → efekty (`choir_specials.json`): tick co 60/120 s; Hazardzista → `EffectSystem.add_mod(trial_points_add +5, source choir:gambler)`; Kapłan → `recruit_cost_mult 0` source; `survivor_recruit` disabled dla `special`; Różaniec: `rosary_pick(member, class)` → `HelperSystem.recruit_free` |
| `scripts/systems/helper_system.gd` (zmiana) | `_pick_victim` już pomija `is_rare`; `recruit_free` |
| `scripts/autoload/run.gd`, `game_api.gd` (zmiana) | `trophies` (tray, hooks), `years`, `free_envelopes`, `crowd_level`, `sieve_level`; akcje §2; `available_actions`: `trophy_*` per Trofeum, `buy_hook` (enabled gdy `hooks < 5` i Krew), `buy_crowd/sieve` (poziom < 4 i waluta), `rosary_pick` gdy aktywny wybór |
| `scenes/screens/hooks/hooks_screen.tscn` + `.gd` | wg `ScreenHooks.html`: tło `bg-hooks` ×3, belka `beam` ×3 z `hook` ×5 (puste/kupione/powieszone z Trofeum), `+10% BLOOD` suma, taca `map-tray` ×5 z 4 polami, Piec `furnace` ×5 (zimny / pali 4 kl. przy spaleniu), `HOOK · 50 BLOOD`; klik Trofeum → karta: nazwa, `HANG +5% BLOOD` / `BURN +0:10` (~~+0:20~~, D101; piasek po limicie, `· CAP`) (specjalne: efekt słownie i liczbą), `marked_hourglass`: `HANG` disabled; powieszone → `TAKE DOWN & BURN`; komunikat auto-spalenia jako toast w Piwnicy; czas płynie |
| `scenes/ui/components/damned.tscn` (zmiana) | rzadcy: sprite `glow` 36×52 (2 kl. puls), ramka wyceny `alarm`, Szczególny: ikona zawodu; Naznaczony: ikona klepsydry na plakietce + `+4 / +6` tooltip; ofiara z karty (M8) `alarm` |
| `scenes/ui/components/trophy_pop.tscn` | `+1 TROPHY` nad Maszyną (ramka `blood`; specjalne `alarm` + `!`), klik → otwiera Hakownię |
| `scenes/cellar/wall.tscn` (zmiana) | mocowania pierścieni z cenami Tłumu (`RING 40` → poziom 1…; pierścień = poziom Tłumu, 40/80/160/320 – D28; makieta Piwnicy v4 z `RING 60/120` do poprawki; napis = cena następnego poziomu Tłumu), klik → `buy_crowd`; tooltip Zsypu: `NEXT WAVE`, `CROWD 1/4 · SIEVE 0/4`, `SIEVE 50 SOULS ▸` przycisk, `MARKED 9%`, `RARE 5%` |
| `scenes/ui/hud/tabs/rooms_tab.tscn` (zmiana) | `TRAY 3/4 !`, `HOOKS 1/2`, `CHOIR 4/5`, `ALEMBIC 1/1 · 2:10`, `SCRAPYARD +5/min` |
| `scenes/ui/hud/right_panel.gd` (zmiana) | `YEARS 4` przy klepsydrze (ikona `years`), plakietka `+4` przy zmianie; licznik `HOOKS` w siatce zasobów |
| `scenes/screens/backroom/backroom_map.tscn` (zmiana) | Hakownia/Piec → prawdziwy ekran; `map-tray` z licznikiem i `!`; `map-hooks-0..2` wg liczby powieszonych |
| `assets/sprites/victims/special_*_hd.png`, `*_glow_1/2.png` (z systemu), `assets/sprites/ui/badge_marked_16.png`, `icon_years_32.png`, `trophy_*_32.png` (×5 z systemu 9–11 px → przerysować do 16 i ×2), `assets/sprites/backroom/hooks_*` import | grafik |
| `assets/anim/victims/rare_glow.tres` (2 kl. 2 fps), `assets/anim/backroom/furnace.tres` (burn 4 kl. 6 fps, cold), `hooks_sway.tres` (2 kl. – powieszone Trofeum), `trophy_pop.tres` | animator |
| `data/balance.json` (zmiana) | `trophies: {tray_max: 4, burn_sand_s: 10 (D101), burn_kill_capped: true, hook_bonus: 0.05, hooks_start: 2, hook_costs: [50,100,150], hooks_max: 5}`; `victims: {rare_pct_base: 5, innocent_share_of_rare: 0.6, marked_base_pct: 2 (D100), marked_pity_pp: 1, marked_kill_years: 4, marked_spare_years_each: 1, marked_spare_every_s: 30, marked_spare_count: 6, special_trial_pts: -15, special_work_mult: 2.0, innocent_work_mult: 1.5}`; `resolve.bonus_model: "additive"` (ROBOCZE) |
| `data/stats.json` (zmiana) | `hook_bonus_each` (0.05), `rare_pct_add`, `marked_pct_add`, `tray_max` |
| `data/effects_catalog.json` (zmiana) | ✓: `trophy_burn:*` (6), `choir_special:*` (5), `add_years`, `years_stream` |
| `data/tutorial.json` (zmiana) | `FIRST_TROPHY` („A keepsake. Hang it for blood, or burn it for time.”), `FIRST_TRAY_FULL`, `FIRST_SPECIAL_VICTIM` („That one's not like the others. Look at the glow.”), `FIRST_INNOCENT`, `FIRST_MARKED` („See the hourglass? He's carrying years. Mine, once. Yours, if you take them.”), `FIRST_SPECIAL_TROPHY`, `FIRST_HOOK`, `FIRST_CROWD`, `FIRST_SIEVE`, `FIRST_YEARS` |
| `locale/strings.csv` (zmiana) | `VICTIM_SPECIAL_*_NAME` ×5, `TROPHY_*_NAME/EFFECT` ×7, `UI_HANG_FMT`, `UI_BURN_FMT`, `UI_TAKE_DOWN_BURN`, `UI_TRAY_FULL_MSG,TRAY FULL · {name} BURNT · {effect}`, `UI_HOOK_FMT,HOOK {n} BLOOD`, `UI_CROWD_FMT`, `UI_SIEVE_FMT`, `UI_MARKED_FMT,MARKED {p}%`, `HUD_YEARS`, `TUT_*` |
| `tests/unit/test_trophy_system.gd`, `test_rare_victims.gd`, `test_marked.gd`, `test_chute_upgrades.gd`, `test_choir_specials.gd`; `tests/stats/test_rare_distribution.gd`, `test_marked_pity.gd`, `test_trophy_chances.gd` | §12 |
| `docs/mechaniki/08_trofea_haki_zaplecze_lada.md`, `rzadcy.md`, `zsyp_i_ofiary.md` (zmiana), `API.md` | spec |

## 6. Dane

**Rzadcy:** `rare_pct_base 5` (Niewinny 60% puli rzadkich = 3%, Szczególni 40% = 0,4% każdy – ROBOCZE), Sito podnosi do 18% (Niewinni ×2 przy 4). **Naznaczeni:** ~~6%~~ **2%** + 1 pp pity (D100). **Trofea:** `trophies.json`. **Zsyp:** `chute_upgrades.json`. **Haki:** 2 start, 50/100/150, max 5, +5% każdy.

## 7. Logika krok po kroku

1. **Losowanie ofiary (zmiana):** `r = randf(&"victims")`; `rare_pct = base + sieve + stat`; jeśli `r < rare_pct/100` → rzadki: Niewinny z `innocent_share` (×2 przy Sicie 4), inaczej jeden z 5 Szczególnych równo; inaczej Ciężar z udziałów przesuniętych Sitem (`light_pct` z tabeli; reszta proporcjonalnie). `marked`: nie dla rzadkich; `roll(&"marked", (6 + pity)/100)`; trafienie → `pity = 0`, inaczej `pity += 1`. Wycena × `value_mult(crowd) × value_mult(sieve) × progress`.
2. **Trofeum:** `ResolveSystem._kill` → `trophy` roll jak dotąd (+10 Kat); Szczególny → zawsze `special_<trophy_special>`; Naznaczony w Wyroku tier ≥ 2 → `marked_hourglass` (dodatkowo do ewentualnego zwykłego? – **ROBOCZE: zamiast zwykłego**); `TrophySystem.add(kind, from)`; taca pełna → `burn(oldest, auto)` → efekt + toast. Specjalne → `badge_unseen += 1`.
3. **Hakownia:** `hang(t)` → wymaga `hung.size() < hooks` i `kind != marked_hourglass`; `hooks_bonus` rośnie; `burn(t)` → efekt z `trophies.json`: `add_sand_s`, `add_scrap`, `add_blood`, `free_envelope`, `choir_to_helper_free` (otwiera wybór `rosary_pick`; brak członków → fallback), `add_years`; `unhang_and_burn`; `buy_hook` (50/100/150). Haki na życie – `start_life` reset.
4. **Naznaczony:** Wyrok → `YearsSystem.add_years(4, &"marked_kill")` + Klepsydra (tier ≥ 2); Próba przeżycie → `add_stream(1 rok co 30 s × 6)`; Próba śmierć → jak Wyrok (**ROBOCZE: +4 lata też z Próby-śmierci; Klepsydra tylko z Wyroku II+**); Pokuta → `marked_lost` (Ocalony normalnie wg szansy). Strumień przepada przy śmierci (`YearsSystem.reset`).
5. **Szczególni w Chórze:** `special_seat` (1); efekty tick; Kapłan `recruit_cost_mult 0`; Hazardzista +5 pkt; usunięcie z Chóru (Alembik? – nie da się przenieść; **ROBOCZE: Szczególny w Chórze zostaje do końca życia**).
6. **Tłum/Sito:** `buy_crowd` → `crowd_level += 1`, koszt z tabeli, `rings_count` rośnie (nowy pierścień pojawia się w ścianie), `wave_size/interval` z tabeli; `buy_sieve` → `sieve_level += 1`; `interval = max(crowd_interval, sieve_interval)`? – **mnożą się tylko wyceny; fala: ROBOCZE = tabela Tłumu nadpisuje interwał, Sito dodaje `+1 s × level`** – zgłosić.
7. **available_actions:** `trophy_hang/burn` per Trofeum na tacy, `trophy_unhang_burn` per powieszone, `buy_hook`, `buy_crowd`, `buy_sieve`, `rosary_pick` per (member × class) gdy aktywny; bot `krwawy`: Haki do pełna (powieś), potem pal; Tłum gdy ma pomocników; `duszny`: Sito; `hazardzista` (M8) pal wszystko dla czasu.

## 8. UI / ekrany

- Makiety: `ScreenHooks.html`, Piwnica v4 (ściana z `RING` cenami, tooltip Zsypu, rzadki Lichwiarz z poświatą, `+1 TROPHY`), `ScreenBackroom.html` (taca, haki stany), Zaplecze ROOMS tab.
- Komponenty: `TrophyPop`, `Damned` rzadki, Hakownia (belka, taca, piec), tooltip Zsypu z zakupami.
- Pokazać: rzadcy z poświatą i `alarm` ramką, Naznaczony z klepsydrą i `MARKED 9%` w tooltipie, `+1 TROPHY` i `!` dla specjalnych, Hakownia pełna, auto-spalenie toast, Haki kupowane, `+10% BLOOD` w HUD (obok Passy), `RING 40` zakup → nowy pierścień, Sito w tooltipie, `YEARS 4`.
- Zaślepki: `YEARS` bez Progu i paska (M9), Talia → `FREE ENVELOPE 1` licznik bez użycia (M8), dźwięk rzadkich (M12).

## 9. Grafika i animacje

- **W systemie designu:** rzadcy 24×36 + glow 36×52 (6 ofiar), `Backroom/hook, beam, trophy-tooth/mask/hair/clock/glass, furnace-*, map-tray, map-hooks-0..2, bg-hooks, nail`, makieta Hakowni.
- **Grafik dorabia:** decyzja rozmiaru rzadkich (O5 32×48 vs system 24×36 – propozycja: przerysować rzadkich do 32×48 ×2 = 64×96 jak w kanonie; zwykli 24×36 ×3 = 72×108 – **sprzeczność: rzadcy byliby mniejsi!** → albo zwykli 20×32 ×3 = 60×96 i rzadcy 32×48 ×2 = 64×96 (kanon O5 mówi zwykli 20×32); grafik rozstrzyga z autorem – do kolejki), ikona klepsydry Naznaczonego 16 px, ikona lat 32, Trofea 16 px → ×2, ekran Hakowni HD, toast auto-spalenia, ikony 5 zawodów na plakietce, przycisk Sita w tooltipie. System designu: Postacie (rzadcy w grze), Ekrany: Hakownia „w grze M7”, Piwnica (Tłum/Sito).
- **Animator:** `rare_glow` 2 kl. 2 fps, `furnace_burn` 4 kl., `trophy_pop` 4 kl., powieszone Trofeum `sway` 2 kl. 1 fps, Naznaczony `hourglass_badge` 2 kl.; `reduce_motion`: statyczne; `_reduced`: Trofea bez krwi (ząb/maska bez plam – `trophy-*-reduced`).

## 10. Samouczek

`FIRST_TROPHY`, `FIRST_TRAY_FULL` („Four is all the tray holds. The oldest went in the fire. You're welcome.”), `FIRST_SPECIAL_VICTIM`, `FIRST_INNOCENT` („Innocent. Worth a lot either way. That's the point.”), `FIRST_MARKED`, `FIRST_SPECIAL_TROPHY` („Keep that one. Or don't. Burn it and see.”), `FIRST_HOOK`, `FIRST_CROWD` („More of them, worth less. Can you keep up?”), `FIRST_SIEVE` („Fewer, better. Patience pays in souls.”), `FIRST_YEARS` („Years. The only thing I don't sell. Collect enough and we'll talk.”).

## 11. Zadania per agent

1. **Mechanik:** `VictimDef` rzadcy, `TrophySystem`, `YearsSystem` minimalny, zmiany Victim/Chute/Resolve/Survivor/Helper, model premii (ROBOCZE addytywny – test porównawczy), akcje/zdarzenia, dane, testy, `trofea_i_haki.md`, `rzadcy.md`, `API.md`. Kolejka ROBOCZE: podział rzadkich, Naznaczony w Próbie-śmierci, Klepsydra zamiast zwykłego, fala przy Tłum+Sito, Szczególny w Chórze na zawsze, model premii, rozmiary sprite'ów.
2. **Projektant perków:** `trophies.json` (teksty efektów), nazwy/opisy 5 Szczególnych i Trofeów EN/PL, `chute_upgrades.json` (z kanonu, może różnicować), `docs/perki/trofea_i_zsyp.md` (czy +5%/Hak vs +0:10 (D101; było +0:20) to realny wybór – hipoteza dla Analityka), propozycja wariantu „latowego” Szczególnych (L2) do Propozycji.
3. **Grafik:** rzadcy (rozstrzygnięcie rozmiaru), Hakownia, `TrophyPop`, plakietki, tooltip Zsypu, mocowania z cenami, ROOMS tab, `YEARS` w HUD, `docs/grafika/ekrany/hooks.md`, `assets.json`, system designu.
4. **Animator:** poświata, piec, pop, sway, klepsydra Naznaczonego, warianty `_reduced` Trofeów.
5. **Recenzent:** `Rng.stream(&"marked")` osobny; Trofea bez UI; `is_rare` pomijany przez pomocników (test); model premii udokumentowany; `blood_mode` Trofea; `docs/recenzje/M7.md`.
6. **Kustosz:** `STAN.md`, słownik (trophy kinds, tray, hook, furnace, crowd, sieve, marked, special ids), `KOLEJKA.md`, Propozycje (model premii, rozmiary), brief M8.
7. **Analityk:** metryki `trophies_total`, `trophy_choice_share` (hang/burn/auto), `hooks_bonus_avg`, `rare_victims_total`, `special_kill_vs_spare`, `innocent_kill_vs_spare`, `marked_total`, `marked_kill_vs_spare`, `years_from_marked`, `crowd_level_at_death`, `sieve_level_at_death`, `victims_per_min_by_crowd`, `value_mult_effective`; boty: parametry `hang_vs_burn`, `crowd_vs_sieve`, `rare_policy`; scenariusze: A/B `hook_bonus 0.05 vs 0.10`, sweep `crowd` poziomy (czy bot krwawy z 2 Katami nadąża za Tłumem 4 – `chute_full_s`), A/B Tłum vs Sito dla bota `pół na pół`, sweep `marked_base_pct ∈ {4,6,8}`; regresja `m7_trofea.yaml`. Katalog: „Trofea” (alarm: `hang` lub `burn` > 80% u każdego bota), „Szczególni” (zabić vs ocalić > 80% jedna strona), „Naznaczeni” (lata z Naznaczonych > 40% wszystkich lat – na razie 100%, bo brak innych źródeł – log), „Zsyp Tłum/Sito” (alarm: jedna ścieżka dominuje u bota `pół na pół`; Tłum 4 bez pomocników daje więcej łupu niż z – oznacza, że klik nadąża), „Pomocnicy” (nie biorą rzadkich – 0 zdarzeń `victim_placed by helper` z `is_rare`). **Progi:** `rare_victims_total` ≈ 5% ± 1 pp; `marked_total/victims` ≈ ~~7–9%~~ **8,5–9,5%** (z pity; D100); `trophy_auto_burnt > 50%` Trofeów (gracz/bot nie zagląda do Hakowni – UX alarm).

## 12. Testy

- `test_trophy_system.gd`: `test_add_to_tray`, `test_fifth_burns_oldest_auto_with_effect`, `test_hang_needs_free_hook`, `test_hang_bonus_5pct_each`, `test_burn_common_20s`, `test_burn_special_effects` (6), `test_marked_hourglass_cannot_hang`, `test_buy_hook_costs_and_max_5`, `test_unhang_burn`, `test_reset_per_life`, `test_rosary_fallback`.
- `test_rare_victims.gd`: `test_special_valuation_30_30`, `test_special_trial_minus_15`, `test_special_work_x2`, `test_innocent_x1_5`, `test_special_always_special_trophy`, `test_special_not_recruitable`, `test_helpers_skip_rare`, `test_choir_specials_effects` (5).
- `test_marked.gd`: `test_marked_kill_4_years`, `test_marked_spare_stream_6_over_3min`, `test_marked_penance_nothing`, `test_marked_hourglass_only_verdict_tier2`, `test_stream_lost_on_death`, `test_pity_increments_and_resets`.
- `test_chute_upgrades.gd`: `test_crowd_levels_rings_wave_value`, `test_sieve_levels_value_rare_light`, `test_mults_multiply`, `test_costs`, `test_innocent_x2_sieve4`.
- `test_resolve_bonus_model.gd`: `test_additive_percent_bonuses` (Passa +50%, Haki +10% (2 × 5%), Kat +15%, grzech +50% → ×2.25), `test_machine_and_garnet_multiply`.
- **Statystyczne:** `test_rare_distribution.gd` (10 000 → rzadcy 5 ± 1 pp; Sito 4 → 18 ± 1,5; Niewinny:Szczególni 60:40 ± 3), `test_marked_pity.gd` (10 000 → ok. ~~7,5–9%~~ **8,5–9,5%**; max susza wg rozkładu (limit testu 47, P < 0,001) – ~~< 40~~ D100), `test_trophy_chances.gd` (10 000 Prób tier I → 30 ± 1; z Katem 40 ± 1).
- `tests/sim/`: `test_bloody_bot_hangs_trophies`, `test_determinism_m7`.

## 13. Kryteria akceptacji

- [ ] Rzadcy pojawiają się ok. 5%: większy sprite, poświata, ramka `alarm`; Szczególny ma ikonę zawodu; pomocnik ich nie rusza; Próba −15 w popupie; cykl ×2.
- [ ] Zabity Szczególny → `+1 TROPHY !`; w Hakowni specjalne Trofeum z opisem; spalenie daje efekt (Zegar ~~+0:30~~ **+0:15 w limicie** (D101), Młot 15 Złomu, Sakiewka 100 Krwi, Talia `FREE ENVELOPE 1`, Różaniec → wybór członka Chóru → pomocnik za darmo).
- [ ] Zwykłe Trofeum: `HANG` → `+5% BLOOD` widoczne w łupie; `BURN` → **+0:10 w limicie C3** (~~+0:20~~, D101); piąte spala najstarsze z toastem; Haki 50/100/150 do 5.
- [ ] Naznaczony z klepsydrą: Wyrok +4 lat (`YEARS 4`), Wyrok II+ zostawia Klepsydrę (nie da się powiesić, spalenie +2 lata), Próba-przeżycie +1 rok co 30 s ×6 (przepada po śmierci), Pokuta nic; tooltip Zsypu `MARKED n%` rośnie bez trafień.
- [ ] Szczególny w Chórze: Zegarmistrz +0:05/min, Kowal Złom, Lichwiarz odsetki (max 25), Hazardzista +5 w popupach Prób, Kapłan `RECRUIT · FREE`.
- [ ] `RING 40` → piąty pierścień i fala 3/13 s, wyceny ×0,9; Sito 50 Dusz → wyceny ×1,2, rzadcy 8%; oba razem ×1,08.
- [ ] ROOMS: wszystkie pomieszczenia prawdziwe; `TRAY 3/4 !` znika po wejściu do Hakowni.
- [ ] 10 000: rzadcy, Naznaczeni (pity), Trofea w normie; testy, harness, regresja `m7_trofea` zielone; A/B Haki i Tłum/Sito zapisane; `STAN.md`, słownik, ROBOCZE.

## 14. Ryzyka i pułapki

- **Model premii** (addytywny vs multiplikatywny) zmienia liczby z M2–M6 – Analityk porównuje regresję przed/po i odnotowuje skok.
- **Rozmiary sprite'ów** – rozbieżność kanon/system; nie blokować kodem (rozmiar to dana w `VictimDef.sprite`).
- **Naznaczony + Szczególny** – wykluczone (ROBOCZE), inaczej eksplozja wartości.
- **Auto-spalenie specjalnych** – gracz może stracić Różaniec; `!` i samouczek ostrzegają; Analityk mierzy `trophy_auto_burnt`.
- **Lata przed M9** – `YEARS` rośnie bez Progu; nic się nie dzieje przy 100 – dopisać w dymku `FIRST_YEARS`, że „we'll talk” (M9).
- **Sito a Ciężary jednej waluty** – przesuwanie udziałów musi zachować sumę 1.0 (test).

## 15. Co zostawiamy na później

Lata z czasu, Próg, Kajdany, Scena, Danina/Krwawa Godzina (M9); Talia → Koperta i karty przyzwania (M8); wariant latowy Szczególnych – nie obowiązuje (D23); dźwięki rzadkich (M12); limit czekania rzadkich, Dyby (poza MVP); „Second Look” i perki na ofiary jednej waluty (poza MVP).
