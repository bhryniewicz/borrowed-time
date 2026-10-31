# M9 – Lata, Kajdany, finał, Kręgi

**Szacunek:** 3 dni · **Gałąź:** `m09-lata` · **Zależy od:** M8 · **Test z autorem:** nie (formalny #4 po M12; kustosz organizuje krótki test finału 20 min z kontem `--meta=konto-pozne`)

---

## 1. Cel

Mechanika kończąca grę. `YearsSystem` pełny: lata z czasu (1 / 1,5 / 2 na minutę w kolejnych 10-minutówkach; pauza zatrzymuje), wszystkie źródła (Naznaczeni ✓ M7; Szczególni wariant latowy **nie obowiązuje** – D23 (Zegarmistrz w Chórze daje piasek); Ruletka o lata – **poza MVP**, D9; Pakty/Karty ✓ M8; Pokój Ofiary +2–3 lata – **ROBOCZE: każda część ciała daje dodatkowo +2 lata**; Danina; Krwawa Godzina; Klepsydra Naznaczonego ✓; Klucz gdy wszystko otwarte ✓), wydatki na Ladzie (Ostatnia Szansa 12 raz na życie + One More Chance, Pieczęć **5** – przy progu z 2 Kajdanami blokuje jedne z dwóch, gracz wybiera (D24), Zerwanie Kajdan 12, reroll oferty schematów 3 rosnące), **Niepokój Demona** (25/50/75/90% → 1/1/2/2 Kajdany; progi trwałe, raz na życie; Krąg II niżej), **profil runu** (tagi kill/spare/gamble/automation/time/economy – liczniki od M2 `RunProfile`, teraz pełne: zakupy, Koperty, pomocnicy), **wybór Kajdan** (3 karty: 2 ze stylu ≥ 10%, 1 ogólna; pauza; Krąg V: 2 karty), 11 Kajdan (D31) + 6 Ostatnich jako dane `ShackleDef`, **Scena Demona** (pierwszy Próg: −10%, Ostatnie Kajdany bez wyboru wg najwyższego tagu, gra dalej; przy 0 piasku: najpierw Ostatnia Szansa, jeśli jej nie ma – Scena, potem śmierć – D25), **koniec gry** (drugi Próg: krótka scenka – demon zdenerwowany, 2 kwestie – → ekran `NEW CIRCLE UNLOCKED` → menu; D11), **7 Kręgów** (Próg 100…250, zasady dodatkowe), pasek lat w HUD z kreskami progów, ikony Kajdan, ceny w latach w osobnym kolorze. Danina, Krwawa Godzina, Ruletka o lata – ROBOCZE.

## 2. Zakres

**Wchodzi:**
- `ShackleDef` ×17 (11 Kajdan – D31 usuwa „Zatwardziałe Serca”; Lata §5.5 z poprawkami kanonu: `Zimne Cele` → Chór (−1 miejsce / dochód −30%); `Krzywy Bęben` → Próby: Trofeum/Ocalony −10 pkt (Ruletki nie ma – D9; ROBOCZE: `mechaniki/11` i `perki/03` podają różne wersje, do ujednolicenia); `Głuchy Kat / Ślepy Spowiednik` jako 2 wpisy; + 6 Ostatnich: Pęknięta Klepsydra, Zamknięta Rzeźnia, Głusi Grzesznicy, Demon nie gra, Bunt, Wyschnięte Źródło) – efekty z katalogu.
- `YearsSystem` pełny: `years`, `years_peak`, `threshold` (Krąg), `stage` (0–4: Spokój/Czujność/Niepokój/Gniew/Furia), `stages_done`, `scene_done`, `shackles: Array[StringName]`, `final_shackle`, `sealed_next` (Pieczęć), `tick()`: lata z czasu (akumulator ułamków; 1/1,5/2 na min wg `life_time`; pauza = brak ticku), strumienie (M7), Zegarmistrz w Chórze, Krwawa Godzina (Passa na max ≥ 30 s → +1, raz na 3 min), `add_years(n, source)` → `years += n; years_peak = max`; `spend_years(n, what)`; sprawdzanie progów po każdej zmianie: `for stage in 1..4: if not done and years_peak ≥ pct[stage] × threshold: done; if sealed_next: sealed_next=false; emit stage_sealed; else: pending_picks += count[stage]`; `pending_picks > 0` → `ShacklePick` (pauza): `offer_shackles()` → 3 karty (2 z tagów stylu ≥ 10% udziału – najwyższe; 1 z `time`/`economy`; Krąg V: 2 karty); `pick_shackle(id)` → `shackles.append`, efekt; `years_peak ≥ threshold` i `not scene_done` → **Scena Demona**: pauza, `years -= 10% threshold` (Krąg IV: 15%), `final_shackle = pick_final(top_tag)` (Krąg VII: 2), `scene_done`, kwestie; `years ≥ threshold` i `scene_done` → **koniec gry**: `GameAPI.state = &"game_won"`, `Meta.circle_unlocked = max(circle+1, …)`, `Meta.wins += 1`, scena końcowa, napisy, powrót do menu/nowe życie na nowym Kręgu.
- Profil runu (`RunProfile` pełny): `kill` (ofiary w Wyrokach + Próby-śmierć), `spare` (Pokuty + Próby-przeżycie), `gamble` (Próby + Koperty Czarne/Drobny Druk podpisane), `automation` (ofiary położone przez pomocników + najem), `time` (Upusty, Okupy, Czarne), `economy` (zakupy schematów/Maszyn/Haków) – wagi w `balance.json`; `share(tag)`; `top_tag()`; `mood()` z profilu (W3).
- Lada: `tribute` (Danina: 20% Krwi min 150, +10 pp, max 5, +2 lata), `seal` (5 lat – D24: blokuje najbliższe Kajdany; przy progu z 2 Kajdanami gracz na ekranie Kajdan wskazuje, które Pieczęć zdejmuje; nie Ostatnie), `break_shackle` (12 lat: zdejmuje wybrane; nie Ostatnie), `last_chance` (12 lat; raz na życie + `last_chance_per_life` z perku; działa automatycznie przy 0:00 – kupuje się **z góry** jako „zapas” albo przy alarmie przyciskiem `LAST CHANCE · 12 YEARS` → **ROBOCZE: przycisk przy alarmie kupuje i aktywuje od razu: piasek do 1:00; `LifeSystem.before_death` używa wykupionego zapasu**), `reroll_offer` (3 lata +1 za użycie – w `SchematicSystem`). Ceny w latach `Pal.SCAB`? – kanon L6: osobny kolor → **`bone-shade` z ikoną lat** (grafik decyduje).
- Kaplica: każda część +2 lata (ROBOCZE).
- Kręgi: `data/circles.json` (7 wpisów: threshold, stage_pcts, scene_pct, shackle_choices, drafting_no_pause, marked_mult, years_price_mult, final_shackles_count); `Run.circle` z `Meta.circle_unlocked` (wybór Kręgu w menu M12; do tego czasu najwyższy odblokowany).
- Kajdany – efekty (`EffectSystem` ✓): `sand_rate_mult 1.2`; `alarm_threshold_s 60` + `last_chance_sand_mult 0.5`; `price_mult_all 1.25`; `years_drain {2 every 120 s}`; `verdict_blood_mult 0.75`; `verdict_speed_mult 0.7` (30% dłużej); `trial_points_add −10`; `choir_slots_add −1` + `choir_income_mult 0.7`; `extra_bad_per_envelope 1`; `trial_loot_mult 0.8` (Krzywy Bęben → Próby); `random_machine_stall {30 s every 180 s}`; `helper_speed_mult_executioner 0.7` / `_confessor 0.7`; Ostatnie: `sand_rate_mult 1.5`; `verdict_disabled` (Wyroki nie dają Krwi ani lat – `loot 0`); `trial_points_cap 40`; `envelopes_disabled` + `wager_disabled`; `helpers_disabled` (stoją `WAITING`); `marked_disabled`.
- HUD: `YEARS 47 / 100` obok Klepsydry, pasek `MeterYears` z kreskami 25/50/75/90% (zaliczone przekreślone), rząd ikon Kajdan (tooltip z liczbami), Ostatnie większa ikona; ceny w latach kolorem.
- Ekrany: **Wybór Kajdan** (`shackle_pick.tscn`: pauza, 3 karty w stylu Kart Losu ramka `blood`, tag, efekt liczbami, `TAKE THIS ONE`; demon mówi, co zabiera), **Scena Demona** (okno dialogowe demona – MVP wersja: dymek większy na środku, 3 kwestie klikane, animacja piasku z licznika lat do demona, ikona Ostatnich Kajdan; pełnoekranowa później), **Koniec gry** (`game_end.tscn`, D11: krótka scenka – demon zdenerwowany, 2 kwestie → ekran `NEW CIRCLE UNLOCKED` z napisami (prosta lista) → `CONTINUE` → podsumowanie → menu), Lada – dział Lata aktywny, `WAGER YEARS` (ROBOCZE), przycisk Ostatniej Szansy działa.
- Podsumowanie życia: wiersz `YEARS 47 × 0.5` (Blizny za lata – wzór roboczy, Analityk po M3, D6), `Meta.best_years`.
- Postacie – odblokowanie Zegarmistrza (25 Lat) będzie w M11 (zdarzenia są).
- Drobny Druk: `seals3_unrest_pp × stage` (M8 hook) działa.
- Akcje: `pick_shackle {shackle}`, `continue_scene`, `continue_end`, `buy_counter tribute/seal/break_shackle {shackle}/last_chance`, `seal_pick {shackle}` (D24: które z dwóch Kajdan blokuje Pieczęć), `reroll_offer`, `use_last_chance` (przycisk przy alarmie).

**NIE wchodzi:** wybór Kręgu w menu (M12 – do tego czasu gra na najwyższym odblokowanym; debug F10 zmienia), pełnoekranowa Scena (później, `POZA_MVP.md` P20), zakończenia narracyjne/imię demona (po MVP – D11: robocze zostają), Lichwiarz/Pokutnik latowe plusy postaci (Q12 nie), Legendarne ofiary w latach, strefy Wagi.

## 3. Zależności

M8 (karty Lat, Koperty do wyłączenia, demon na pasku). Grafika: `Resources/years` 16 px, karty Kajdan (nowe; wzorzec Kart Losu), ikony Kajdan 17 (nowe), pasek `Meter kind: years` (nowy wariant).

## 4. Mechaniki

- `../DECYZJE.md`: F7, L1–L6, Z7, C5, D7, D9, D11, D23, D24, D25, D31, 2.9, sekcja 3 „Ostatnia Szansa”, „Lata między życiami”, „Hazard”.
- `../mechaniki/11_lata_kajdany_final.md` – istnieje, mechanik uzupełnia (z `Lata.md` §2–7, §9 + Krew i Dusze §5 + kanon).

## 5. Pliki do utworzenia / zmiany

| Ścieżka | Zawartość |
| --- | --- |
| `scripts/resources/shackle_def.gd` | `class_name ShackleDef`: `id`, `name_key`, `desc_key`, `tag` (kill/spare/gamble/automation/time/economy), `is_final: bool`, `effects: Array[Dictionary]`, `icon`, `targets_profile: StringName` (Ostatnie: który top tag), `note` |
| `data/shackles/*.tres` (12 + 6) | §6 |
| `data/circles.json` | 7 Kręgów (§6) |
| `scripts/systems/years_system.gd` (pełny) | jak §2; `time_rate_per_min(life_min) -> float` (1/1,5/2 z `balance.years.time_rates`); `blood_hour` logika (Passa `level == max` nieprzerwanie 30 s → +1, cooldown 180 s); `offer_shackles() -> Array[StringName]`: `styles = tags with share ≥ 0.10 sorted desc`; pick 2 z `shackles where tag in styles[0..1]` (różne; `Rng.stream(&"shackles")`; jeśli tylko 1 styl ≥ 10% → 2 z tego tagu), 1 z `time/economy`; wyklucz już założone; Krąg V: 2 karty (1 styl + 1 ogólna); `pick_final(top_tag)` → Ostatnie z `targets_profile == top_tag` (fallback Pęknięta Klepsydra); zdarzenia: `years_changed`, `years_spent {n, what}`, `unrest_stage {stage}`, `shackle_offer {ids}`, `shackle_picked {id}`, `stage_sealed`, `shackle_broken {id}`, `demon_scene_started`, `demon_scene_step {n}`, `demon_scene_ended {final_shackle, years}`, `game_won {circle, time_s, life}`, `blood_hour {years}`, `wager_result {stake, won}` |
| `scripts/systems/run_profile.gd` (zmiana) | pełne tagi z wagami (`balance.profile.weights`), hooki na zdarzenia zakupów/Kopert/pomocników; `shares()`; `top_tag()`; `mood()` |
| `scripts/systems/counter_system.gd` (zmiana) | pozycje za Lata aktywne; `tribute`; `last_chance` (zapas `Run.last_chance_stock`); `years_price_mult` (Krąg VI) |
| `scripts/systems/life_system.gd` (zmiana) | `before_death()`: kolejność hooków – Borrowed Minute → Ostatnia Szansa (zapas > 0 → `Hourglass.add_sand(60 s × last_chance_sand_mult)`, `stock −1`, emit `last_chance_used`); `settle`: `scars_years = floor(years × 0.5)`, `Meta.best_years`; `years_peak` do statystyk; **śmierć po Scenie**: zwykła (lata przepadają) |
| `scripts/systems/schematic_system.gd` (zmiana) | `reroll_offer()` za `3 + used` lat (Krąg VI ×1,25); Krąg III: `drafting_no_pause` → `ScreenRouter` nie pauzuje Stołu |
| `scripts/systems/effect_system.gd` (zmiana) | ✓ typy Kajdan (§2); `verdict_disabled`, `trial_points_cap`, `envelopes_disabled`, `helpers_disabled`, `marked_disabled`, `years_drain`, `random_machine_stall`, `choir_income_mult`, `trial_loot_mult`, `helper_speed_mult_<class>`, `last_chance_sand_mult`, `wager_disabled` |
| `scripts/systems/backroom_system.gd` (zmiana) | Kaplica: `sacrifice` → `+2 lata` (ROBOCZE) |
| `scripts/systems/survivor_system.gd` | bez zmian – wariant latowy Szczególnych nie obowiązuje (D23); Zegarmistrz w Chórze daje piasek (M6/M7) |
| `scripts/autoload/run.gd`, `game_api.gd`, `meta.gd` (zmiana) | `years`, `years_peak`, `unrest_stage`, `shackles`, `final_shackle`, `last_chance_stock`, `circle`; `Meta.circle_unlocked`, `wins`, `best_years`; stan `&"game_won"`; akcje §2; `available_actions`: `pick_shackle` ×3 gdy oferta (**blokuje wszystkie inne akcje** – pauza decyzyjna obowiązkowa), `continue_scene`, `continue_end`, `buy_counter years_*`, `use_last_chance` (alarm, stock = 0, lata ≥ 12 → kupuje+aktywuje; stock > 0 → nic, bo zadziała samo – **ROBOCZE: przycisk pokazuje `ARMED`**) |
| `scenes/screens/shackles/shackle_pick.tscn` + `.gd` | pauza `&"shackles"`; tło paski; nagłówek `THE DEMON GROWS WARY · 47 / 100`; 3 (2) karty `shackle_card.tscn` 240×344 ramka `blood`, tag `Tag`, efekt liczbami (`SAND ×1.2`, `VERDICT BLOOD −25%`), `TAKE THIS ONE`; demon na dole: `SHACKLE_SAY_<stage>`; drugi wybór (Gniew/Furia) od razu po pierwszym; `SEALED` wariant: krótki ekran `SEAL HOLDS · NO SHACKLE` (albo tylko toast) |
| `scenes/screens/demon_scene/demon_scene.tscn` + `.gd` | pauza `&"demon_scene"`; przyciemnienie Piwnicy ditherem; demon ×4 na środku, 3 kwestie (`DEMON_SCENE_1..3` z liczbami Kręgu), klik → następna; krok 2: animacja piasku z licznika lat do demona (ziarna `flesh` lecą 1 s, licznik 100 → 90 skokowo), krok 3: ikona Ostatnich Kajdan wjeżdża do HUD; `CONTINUE` |
| `scenes/screens/game_end/game_end.tscn` + `.gd` | D11: krótka scenka – demon **zdenerwowany** (nowy wariant awatara/klatki `angry`), 2 kwestie (`11` 2.9), `A DEAL IS A DEAL` → ekran `NEW CIRCLE UNLOCKED` (`CIRCLE {n} UNLOCKED` + zasada nowego Kręgu, statystyki życia, napisy) → `CONTINUE` → podsumowanie życia (Blizny) → **menu** (M12) |
| `scenes/ui/hud/years_bar.tscn` + `.gd` | `YEARS 47 / 100`, `MeterYears` (wypełnienie `bone-shade`, kreski progów `flesh-dark`, zaliczone przekreślone `scab`), rząd `shackle_icon.tscn` (tooltip: nazwa, efekt liczbami, `BREAK · 12 YEARS`), Ostatnie 48 px |
| `scenes/screens/counter/counter_screen.gd` (zmiana) | dział Lata: ceny kolorem lat (Pieczęć 5, Zerwanie 12, Ostatnia Szansa 12), `BREAK SHACKLE` → wybór Kajdan, `LAST CHANCE` → `ARMED`/kup |
| `scenes/ui/hud/last_chance_button.tscn` (zmiana) | aktywny: `LAST CHANCE · 12 YEARS` → `use_last_chance`; `ARMED` gdy zapas; disabled z powodem (`NO YEARS`, `USED`) |
| `scenes/screens/life_summary/*.gd` (zmiana) | wiersz lat |
| `scripts/ui/debug_keys.gd` (zmiana) | F10 +25 lat, F11 (zajęte – fullscreen) → Shift+F10 zmiana Kręgu |
| `assets/sprites/ui/icon_years_32.png` (M7), `shackle_icons_32.png` atlas 17, `shackle_card_frame.png`, `meter_years.png`, `final_shackle_48.png` ×6, `years_price_tag.png`, `demon_scene_demon_x4.png` | grafik |
| `assets/anim/years/sand_to_demon.tres` (ziarna 8 kl.), `shackle_lock.tres` (ikona zatrzaskuje się 3 kl.), `demon_scene_talk.tres` | animator |
| `data/balance.json` (zmiana) | `years: {time_rates: [[0,1.0],[600,1.5],[1200,2.0]], stage_pcts: [0.25,0.5,0.75,0.9], stage_counts: [1,1,2,2], shackle_choices: 3, style_min_share: 0.10, scene_pct: 0.10, tribute_years: 2, blood_hour_years: 1, blood_hour_hold_s: 30, blood_hour_cooldown_s: 180, chapel_years_each: 2, scars_per_year: 0.5, drain_every_s: 120, drain_years: 2, random_stall_s: 30, random_stall_every_s: 180}`; `counter` dopisane: `tribute_*`, `seal_years: 5` (D24), `break_years: 12`, `last_chance_years: 12`, `last_chance_sand_s: 60`, `reroll_offer_years: 3, reroll_offer_growth: 1`; `profile: {weights: {kill_victim: 1, spare_victim: 1, trial: 1 (gamble), black_envelope: 2, fine_print_signed: 1, helper_placed: 1, hire: 2, discount: 1, ransom: 1, schematic: 1, machine: 1, hook: 1}}` |
| `data/circles.json` | `[{"id":1,"threshold":100},{"id":2,"threshold":125,"stage_pcts":[0.2,0.45,0.7,0.85]},{"id":3,"threshold":150,"drafting_no_pause":true},{"id":4,"threshold":175,"scene_pct":0.15},{"id":5,"threshold":200,"shackle_choices":2,"one_active_pact":true},{"id":6,"threshold":225,"marked_mult":0.75,"years_price_mult":1.25},{"id":7,"threshold":250,"final_shackles":2}]` (każdy dziedziczy poprzednie) |
| `data/stats.json` (zmiana) | staty Kajdan z §2, `years_time_mult` (1.0), `last_chance_per_life` (M3), `last_chance_sand_mult` |
| `data/effects_catalog.json` (zmiana) | ✓ Kajdany (18 wpisów użycia + typy) |
| `data/tutorial.json` (zmiana) | `FIRST_YEARS_BAR` (gdy pasek się pojawia – od startu: „Those are my years. One hundred and we talk.”), `FIRST_UNREST` („Twenty-five already? I'll have to slow you down. Pick your chain.”), `FIRST_SHACKLE_PICKED`, `FIRST_SEAL`, `FIRST_BREAK`, `FIRST_TRIBUTE`, `FIRST_BLOOD_HOUR`, `FIRST_LAST_CHANCE`, `FIRST_WAGER`; Scena i koniec gry mają własne kwestie (nie samouczek, zawsze) |
| `locale/strings.csv` (zmiana) | `SHACKLE_<id>_NAME/DESC` ×17, `SHACKLE_SAY_1..4`, `DEMON_SCENE_1..3` (z `{threshold}`, `{pct}`), `DEMON_END_1..2`, `UI_YEARS_FMT,YEARS {n} / {max}`, `UI_TAKE_THIS_ONE`, `UI_SEAL_HOLDS`, `UI_SEAL_ONE`, `UI_ARMED`, `UI_NEW_CIRCLE_UNLOCKED`, `UI_CIRCLE_UNLOCKED_FMT`, `UI_A_DEAL`, `CIRCLE_<n>_RULE`, `TUT_*` |
| `tests/unit/test_years_system.gd`, `test_shackles.gd`, `test_run_profile_full.gd`, `test_demon_scene.gd`, `test_circles.gd`, `test_years_counter_items.gd`; `tests/stats/test_shackle_offer.gd`; `tests/sim/test_campaign_to_win.gd` | §12 |
| `docs/mechaniki/11_lata_kajdany_final.md`, `API.md`; `docs/perki/03_laski_pakty_i_modyfikatory.md` (projektant) | spec |

## 6. Dane

**Kajdany** (11 – D31; ROBOCZE z Lata §5.5 + kanon): heavy_sand (time: sand ×1.2), short_fuse (time: alarm 60 s, Ostatnia Szansa ×0.5), usury_shackle (economy: ceny +25%), year_thief (economy: −2 lata/2 min), dry_veins (kill: Wyroki Krew −25%), dull_blades (kill: Wyroki +30% czasu), cold_choir (spare: Chór −1 miejsce, dochód −30%), false_envelopes (gamble: +1 zła karta w każdej Kopercie), crooked_jar (gamble: Próby Trofeum/Ocalony −10 pkt – ROBOCZE, patrz `11` 2.7), rusty_gears (automation: losowa Maszyna stoi 30 s co 3 min), deaf_executioner / blind_confessor (automation: klasa −30% szybciej – 2 wpisy, losowany jeden).

**Ostatnie** (6): cracked_hourglass (default: ×1.5), closed_slaughterhouse (kill: Wyroki 0 Krwi i lat), deaf_sinners (spare: Próby max 40%), demon_wont_play (gamble: Koperty off), mutiny (automation: pomocnicy stoją), dried_well (Naznaczeni off → tag `time`? – **ROBOCZE: targets `time`**, bo run „na czas” żyje z Naznaczonych; albo osobny tag `marked` liczony z lat z Naznaczonych > 40% → zgłosić).

**Kręgi** – `circles.json`. **Profil** – wagi. **Lata z czasu** – 1/1,5/2.

## 7. Logika krok po kroku

1. **Tick:** `YearsSystem.tick()` (po Hourglass, przed Chute): `acc += rate(life_min)/1200` (na tick przy 20 Hz: `rate/60/20`); `while acc ≥ 1: add_years(1, &"time")`; strumienie; Zegarmistrz w Chórze (po 10. min); Krwawa Godzina: `if streak.level == max: hold += 1 else hold = 0; if hold ≥ 30 s and cooldown ≤ 0: add_years(1, &"blood_hour"); cooldown = 180 s`; `years_drain` (Złodziej Lat) `years −= 2` co 2 min (nie poniżej 0; **nie obniża peak**); `random_machine_stall`.
2. **add_years:** `years += n`, `years_peak = max(years_peak, years)` (karty −3 obniżają `years`, nie peak), emit; `check_stages()`: dla każdego niezaliczonego etapu z `peak ≥ pct × threshold` → zaliczony; `sealed_next` → zużyj, `stage_sealed`; inaczej `pending_picks += count`; `unrest_stage` emit (Drobny Druk czyta `stage`); nastrój/tablica: `WARY`/`ANGRY`? – **W3: tablica pokazuje nastrój z profilu; Niepokój osobno – ROBOCZE: tablica `FURIOUS · 90%` przy etapie ≥ 3** – zgłosić.
3. **Wybór Kajdan:** `pending_picks > 0` i brak otwartego wyboru → `offer = offer_shackles()`; `GameAPI.state_overlay = &"shackle_pick"` (pauza przez router; `available_actions` = tylko `pick_shackle`); `pick_shackle(id)` → apply, `pending −= 1`; kolejny wybór od razu, jeśli `pending > 0` (nowa trójka, bez już założonych).
4. **Scena:** po `check_stages`, jeśli `peak ≥ threshold and not scene_done` → `demon_scene_started`; krok 1 kwestia; krok 2 `years = years − floor(scene_pct × threshold)` (peak bez zmian – progi już zaliczone, więc nic nie wraca); krok 3 `final_shackle = pick_final(profile.top_tag())` (Krąg VII: top 2); apply (nie do zdjęcia, nie do zapieczętowania); `scene_done = true`; `wager_disabled`; `continue_scene` → gra dalej.
5. **Koniec gry:** `years ≥ threshold and scene_done` → `game_won` → `GameAPI.state = &"game_won"`, `Run.is_alive = false` (Hourglass stop), `Meta.circle_unlocked = max(…, circle + 1)` (≤ 7), `Meta.wins += 1`, `Meta.totals`; ekran końca → `continue_end` → `settle()` jak przy śmierci (Blizny za lata!) → podsumowanie → menu (M12) / `begin_life` na nowym Kręgu (`Run.circle = Meta.circle_unlocked` – **ROBOCZE: automatycznie najwyższy; wybór w M12**).
6. **Lada:** `tribute` (Krew → +2 lata, 20% min 150, +10 pp, max 5; tag `economy`? – **profil: Danina → `kill`** ROBOCZE, bo to krwawe źródło); `seal` (5 lat → `sealed_next = true`; na progu z 2 Kajdanami ekran Kajdan pokazuje `SEAL ONE` – gracz wybiera, które Kajdany Pieczęć zdejmuje, drugie wybiera normalnie – D24; disabled gdy już `sealed_next` lub wszystkie etapy zaliczone); `break_shackle {id}` (12 lat; nie Ostatnie; `remove_source(shackle:id)`); `last_chance` (12; `stock < per_life − used`); ceny × `years_price_mult` (Krąg VI).
7. **Ostatnia Szansa:** `before_death`: Borrowed Minute (perk) → jeśli nie użyta → ratuje; inaczej `last_chance_stock > 0` → `add_sand(60 × mult)`, `stock −1`, `used += 1`, emit; przycisk przy alarmie: `use_last_chance` → jeśli `stock == 0 and years ≥ 12 and used < per_life` → kup + `stock = 1` (zadziała przy 0:00) – **ROBOCZE**: kupno = uzbrojenie, nie natychmiastowy piasek (inaczej gracz kupowałby przy 0:29 i miał 1:29). Zgłosić.
8. **Kręgi:** `Run.circle` → `DB.circle(circle)` scala dziedziczone pola; `threshold`, `stage_pcts`, `scene_pct`, `shackle_choices`, `drafting_no_pause` (router), `marked_mult` (VictimSystem), `years_price_mult`, `final_shackles`, `one_active_pact` (M11: ekran `ScreenPactChoice` na początku gry – `../mechaniki/16_wybor_paktu.md`, D13b; `ScarTreeSystem.active_pacts()` już respektuje; do M11 na Kręgu V działa `Meta.active_pact = &""` = brak Paktu).
9. **Profil:** hooki zdarzeń z wagami; `shares()` normalizowane; `top_tag()`; tagi < 10% nie wypadają w ofercie.
10. **available_actions:** w `shackle_pick` tylko wybór; w Scenie tylko `continue_scene`; `game_won` tylko `continue_end`; Lada: `buy_counter` lat z `enabled/why` (`no_years`, `after_scene`, `cooldown`, `sealed_already`, `is_final`). Boty: `chciwy` (nowy: wydaje lata na Pieczęcie i reroll ofert, odkłada nic), `ostrożny` (Pieczęć zawsze, Ostatnia Szansa zawsze gdy stać), pozostałe: Pieczęć przy 75%, Zerwanie najgorszych (parametr `break_if_tag_in`).

## 8. UI / ekrany

- Makiety: brak dedykowanych HD (Lata §9 opisuje HUD; karty Kajdan „w stylu Kart Losu, ramka `blood`”; Scena „zwykłe okno dialogowe demona” w MVP). Grafik robi makiety 3 ekranów (`/design`) przed implementacją – krótka pętla z autorem przez kustosza (**to jedyny kamień bez gotowych makiet poza menu**).
- Komponenty: `YearsBar`, `ShackleIcon`, `ShackleCard` (wariant `FateCard`), `Meter kind: years`, dział Lat na Ladzie, przycisk Ostatniej Szansy.
- Pokazać: pasek lat z kreskami, przekreślone progi, wybór Kajdan z liczbami, ikony Kajdan w HUD z tooltipem i `BREAK`, Scena z animacją piasku, Ostatnie Kajdany duża ikona, koniec gry: zdenerwowany demon → `NEW CIRCLE UNLOCKED` (`CIRCLE II`), Lada dział Lata, `ARMED`, Danina, Krwawa Godzina toast `+1 YEAR · BLOOD HOUR`.
- Zaślepki: wybór Kręgu (M12), pełnoekranowa Scena (później), zakończenia narracyjne (po MVP – D11), ekran wyboru Paktu `ScreenPactChoice` (M11, D13/D13b – `mechaniki/16`).

## 9. Grafika i animacje

- **W systemie designu:** `Resources/years`, wzorzec Kart Losu, demon (×3/×4), `Meter`.
- **Grafik dorabia:** makiety 3 ekranów → system designu (nowe: „Kajdany”, „Scena Demona (MVP)”, „Koniec gry”), 17 ikon Kajdan 32 px (11 + 6 Ostatnich – D31; łańcuchy z symbolem tagu), klatka `angry` demona do końca gry (D11), 6 ikon Ostatnich 48 px, karta Kajdan, pasek lat z kreskami, tag ceny w latach (kolor – propozycja `bone-shade` + ikona), demon ×4 do Sceny, tło napisów. Synchronizuje system designu.
- **Animator:** `sand_to_demon` (ziarna lecą do demona 8 kl. 12 fps, licznik skokowo), `shackle_lock` 3 kl. (ikona zatrzaskuje się), `demon_scene_talk` (usta 2 kl.), `years_tick` (+1 pop), Krwawa Godzina toast; `reduce_motion`: statyczne.

## 10. Samouczek

`FIRST_YEARS_BAR`, `FIRST_UNREST`, `FIRST_SHACKLE_PICKED` („Wear it well.”), `FIRST_SEAL`, `FIRST_BREAK`, `FIRST_TRIBUTE` („Blood for years. A fair trade. For me.”), `FIRST_BLOOD_HOUR`, `FIRST_LAST_CHANCE` („Twelve years for one more minute. Desperate. I like desperate.”), `FIRST_WAGER`. Scena i koniec: `DEMON_SCENE_1..3`, `DEMON_END_1..2` (Lata §6 teksty robocze) – zawsze, nie flagi.

## 11. Zadania per agent

1. **Mechanik:** `ShackleDef`, `YearsSystem` pełny, `RunProfile` pełny, Lada dział Lat, Ostatnia Szansa, Kręgi, efekty Kajdan ✓, Scena/koniec gry logika i stany `GameAPI`, akcje/zdarzenia, dane, testy (w tym kampania do wygranej), `lata_i_kajdany.md`, `API.md`. Kolejka ROBOCZE: Kaplica +2, Ostatnia Szansa „uzbrojenie”, Danina tag, Wyschnięte Źródło tag, tablica Niepokoju, Krzywy Bęben (ujednolicić `11`/`perki/03`), automatyczny Krąg.
2. **Projektant perków:** 18 `ShackleDef` (teksty EN/PL, liczby z Lata §5.5–6, tagi), `circles.json` teksty zasad, kwestie Sceny/końca/Kajdan, `docs/perki/03_laski_pakty_i_modyfikatory.md` (czy każda Kajdana „boli, ale nie blokuje”; propozycja dodatkowych 6 Kajdan do puli, żeby wybór 2 z tego samego tagu zawsze był możliwy – do Propozycji), tabela Ostatnich vs profile.
3. **Grafik:** makiety 3 ekranów (najpierw), `YearsBar`, ikony, karty Kajdan, Scena, koniec gry, Lada Lat, przycisk Ostatniej Szansy, `docs/grafika/ekrany/shackles.md`, `demon_scene.md`, `game_end.md`, `assets.json`, system designu.
4. **Animator:** piasek do demona, zatrzask, usta, pop lat, toast.
5. **Recenzent:** progi trwałe i raz na życie (test); `Rng.stream(&"shackles")`; wybór Kajdan blokuje wszystkie akcje; Ostatnie nie do zdjęcia; `years_peak` vs `years`; liczby w danych; `docs/recenzje/M9.md`.
6. **Kustosz:** `STAN.md`, słownik (years, peak, unrest stages, shackle ids, final, circle, tribute, blood hour, seal pick), `KOLEJKA.md`, Propozycje, krótki test finału z autorem (konto późne, 20 min: czy Kajdany bolą, czy Scena zaskakuje, czy koniec satysfakcjonuje), brief M10/M11.
7. **Analityk:** **kampanie**: `kampania` nowe konto → do wygranej (max 40 żyć) × 3 boty × 3 seedy (szacunek czasu przed startem!), konto późne → wygrana w ilu życiach; metryki `years_at_death`, `years_peak`, `years_sources_share` (time/marked/tribute/blood_hour/cards/chapel/key), `stage_reached`, `shackles_picked_by_tag`, `shackle_tag_vs_profile` (czy kara trafia w styl), `seals_bought`, `breaks_bought`, `last_chance_used`, `scene_reached_rate`, `win_rate`, `lives_to_win`, `time_to_win_s`, `final_shackle_dist`, `tribute_total`, `profile_shares`; scenariusze: sweep `years.time_rates` ×{0.8,1,1.2}, A/B `scene_pct 0.10 vs 0.15`, macierz Kręgi I–VII × bot `optymalizator`-stub (najlepszy stały bot), stres „same Daniny + Krwawa Godzina” (czy krwawy run dochodzi do 100 w 35–45 min – cel Krew i Dusze 5.3); regresja `m9_lata.yaml` (konto późne, 1 życie, sprawdza `stage_reached ≥ 1`). Katalog: „Lata i finał” aktywny (cele D7, zatwierdzone na teraz: udane życie 40–50 min po 15–25 życiach; alarm: `win_rate` 0 u wszystkich botów na koncie późnym; `lives_to_win < 8` – za łatwo; jedno źródło > 10% Progu naraz (`years_changed.delta > 0.1 × threshold`); styl `time` daje > 60% lat u każdego bota), „Kajdany” (alarm: Kajdana bez wpływu na metryki ±2% – martwa; Kajdana obniżająca długość życia > 40% – blokuje), „Ostatnie Kajdany” (po Scenie `win_rate` spada do 0 = blokuje; nie spada wcale = bez znaczenia), „Poziomy trudności” (Krąg n+1 nie trudniejszy = alarm), „Hazard o lata – karty z Czarnej” (hazard kończy > 30% runów `hazardzisty`/`chciwego`). `LOG.md` z pierwszą krzywą kampanii.

## 12. Testy

- `test_years_system.gd`: `test_time_rate_1_1_5_2`, `test_paused_no_years`, `test_peak_vs_current`, `test_stage_once_per_life_and_permanent`, `test_stage_counts_1_1_2_2`, `test_seal_consumes_next_stage`, `test_offer_two_style_one_general`, `test_offer_excludes_under_10pct`, `test_offer_excludes_owned`, `test_scene_minus_10pct_and_final_by_top_tag`, `test_scene_once`, `test_second_threshold_wins`, `test_blood_hour_30s_cooldown_180`, `test_year_thief_not_below_0_keeps_peak`, `test_clockmaker_choir_after_10min`, `test_streams_lost_on_death`.
- `test_shackles.gd`: 18 testów efektów (po jednym), `test_final_not_breakable_not_sealable`, `test_break_removes_source`.
- `test_run_profile_full.gd`: `test_weights_and_shares`, `test_top_tag`, `test_mood_from_profile`.
- `test_demon_scene.gd`: `test_only_continue_action`, `test_steps_order`.
- `test_circles.gd`: `test_inherit`, `test_circle2_pcts`, `test_circle5_two_choices`, `test_circle7_two_finals`, `test_unlock_next_on_win`.
- `test_years_counter_items.gd`: `test_tribute_formula_max5`, `test_seal_5`, `test_seal_picks_one_of_two`, `test_break_12_choice`, `test_last_chance_arm_and_fire`, `test_last_chance_per_life_perk`, `test_sand_out_last_chance_then_scene_then_death` (D25), `test_reroll_offer_growth`, `test_years_price_mult_circle6`.
- **Statystyczne:** `test_shackle_offer.gd` (10 000 ofert dla profilu kill 70/spare 20/gamble 10 → nigdy tag < 10%; 2 karty stylu).
- `tests/sim/test_campaign_to_win.gd`: konto późne + bot krwawy, `--override years.time_rates ×3` (przyspieszenie testu) → osiąga Scenę i wygraną w 1 życiu; `test_determinism_m9`.

## 13. Kryteria akceptacji

- [ ] HUD: `YEARS 0 / 100` z paskiem i kreskami od startu; lata rosną 1/min (po 10 min 1,5); pauza zatrzymuje.
- [ ] Naznaczony +4 → pasek; 25 lat → pauza, 3 karty Kajdan (2 w mój styl, 1 ogólna), liczby na kartach; wybór → ikona w HUD, efekt działa (np. piasek ×1,2 widoczny w tempie); 50% kolejna; 75% dwie trójki; 90% dwie; progów nie da się powtórzyć po spadku lat.
- [ ] Pieczęć 5 lat blokuje najbliższe Kajdany (toast `SEAL HOLDS`); na progu Gniewu (2 Kajdany) gracz wybiera, które blokuje (D24); Zerwanie 12 zdejmuje wybrane; Ostatnie nie.
- [ ] 100 lat → Scena: 3 kwestie, piasek do demona, 100 → 90, Ostatnie Kajdany wg stylu (krwawy: Zamknięta Rzeźnia – Wyroki 0 Krwi), gra dalej; ponowne 100 → koniec gry: scenka z zdenerwowanym demonem (2 kwestie) → `NEW CIRCLE UNLOCKED` (`CIRCLE II`) → podsumowanie → menu (D11); nowe życie na Kręgu II ma Próg 125 i progi 20/45/70/85.
- [ ] Ostatnia Szansa: przy alarmie `LAST CHANCE · 12 YEARS` → `ARMED` → przy 0:00 wraca 1:00; raz na życie (2 z One More Chance); Krótszy Lont → 0:30.
- [ ] Danina: 20% Krwi (min 150) → +2 lata, drożeje, max 5; Krwawa Godzina: Passa max 30 s → `+1 YEAR` raz na 3 min; Kaplica +2 lata; Klucz użyty jako `+1 YEAR` w oknie wyboru (opcja `year` z M4/M8 aktywna od M9 – D1) +1.
- [ ] Drobny Druk częściej 3 pieczęcie przy Furii; podsumowanie życia pokazuje Blizny za lata.
- [ ] 10 000 ofert Kajdan w normie; kampania testowa wygrywa; testy, harness, regresja `m9_lata`; kampanie Analityka zapisane z szacunkiem czasu; `STAN.md`, słownik, Propozycje, makiety 3 ekranów w systemie designu.

## 14. Ryzyka i pułapki

- **Lata z czasu w pauzie** – muszą stać (L2 „nie da się nabić w menu”); Zatrzymana Klepsydra (M8) – ROBOCZE: też stoją (zgłoszone w M1).
- **`years_peak` vs `years`** – progi po peak, Scena po peak, wygrana po `years` (po Scenie trzeba odrobić 10%); karty −3 nie cofają progów.
- **Wybór Kajdan w trakcie oferty Drobnego Druku** – Kajdany mają priorytet (pauza), oferta czeka (ttl stoi w pauzie).
- **Kampanie są długie** – Analityk szacuje czas; `--override years.time_rates` do testów GUT.
- **Ostatnie Kajdany „Demon nie gra”** wyłącza Koperty – `available_actions` musi to odzwierciedlać (`why: disabled_by_shackle`), UI szare.
- **Krąg automatyczny** po wygranej – gracz może chcieć zostać na I; wybór w M12.
- **0 piasku a Scena w tej samej sekundzie (D25):** `LifeSystem.on_sand_out` → Borrowed Minute → Ostatnia Szansa (zapas) → jeśli należna Scena (`peak ≥ threshold and not scene_done`) → Scena, po niej `end_life`.

## 15. Co zostawiamy na później

Wybór Kręgu i zapis ustawień (M12), pełnoekranowa Scena i zakończenia narracyjne (po MVP – D11, P20), plusy postaci z latami (Q12), Legendarne ofiary w latach, Ruletka o lata (poza MVP – D9, P2), dodatkowe Kajdany (Propozycja), osiągnięcia za Kręgi (M14).
