# M2 – Posadzka, Maszyny, Zsyp

**Szacunek:** 3 dni · **Gałąź:** `m02-posadzka` · **Zależy od:** M1 · **Test z autorem:** **#1 (15 min)**

---

## 1. Cel

Pierwsza grywalna pętla w Piwnicy: ofiary spadają falami przez Zsyp i stają przy 4 pierścieniach; gracz buduje Maszyny tier I (Skrzynia Kluczy – Próba, Klatka z Piaskiem – Wyrok, Szklana Ścieżka – Pokuta) za sam piasek (tier I bez Złomu – D14) na ekranie Budowy (pauza); klika ofiarę, potem Maszynę; Maszyna pracuje (cykl w tickach), rozstrzyga (Wyrok → Krew, Pokuta → Dusze, Próba → los ×2), łup wpada do liczników, zabójstwo daje +1 s, Passa rośnie, krew plami posadzkę (z trybem ograniczonym). Zakładka MACHINES działa. Bez zakładów w Próbie; pomocnika jeszcze nie ma, więc ±10 pkt (D16) jest tylko w danych (pole `helper_points`) i w rozstrzyganiu jako zaślepka równa 0.

## 2. Zakres

**Wchodzi:**
- `FloorSystem`: 15 miejsc (siatka 5×3, kolumny co 160 px, rzędy co 180 px pod ścianą), Gniazda jako licznik (`slots_total` 4, `slots_used`), zajmowanie 1/2/4 miejsc (Maszyna 2 Gniazda zajmuje 2 sąsiednie miejsca w rzędzie, 4 Gniazda – kwadrat 2×2; w M2 tylko 1).
- `MachineDef` + 3 dane tier I; `MachineSystem`: budowa, stany, cykl, przerwa 1 s, `PULL!` gdy czeka, pulsowanie po 15 s bezczynności (sygnał dla UI), rozbiórka zwraca 50% Złomu (zaokrąglone w dół).
- `ChuteSystem`: start 2 ofiary, fala 2 co 15 s, rynna (bufor), 4 pierścienie, pełna posadzka = czekanie bez kary, pasek fali.
- `VictimDef` + dane 6 Ciężarów (Skruszony, Lekki, Średni, Ciężki, Zatwardziały, Niewinny) z udziałami 10/20/32/25/10/3; grzechy 7; `VictimSystem` losuje Ciężar i grzech, wycenia (Krew/Dusze), mnożnik postępu życia ×1,25 co 5 min. Niewinny w M2 tylko jako Ciężar z wyceną 60/60 i mnożnikiem czasu ×1,5 (sprite HD i poświata – M7; w M2 zwykły sprite z ramką `bone`).
- `ResolveSystem`: Wyrok (zawsze śmierć, 100% Krwi), Pokuta (przeżycie, 100% Dusz), Próba (`p_survive` = baza + grzech(+20) + pomocnik(0) + kryształ(0) + Łaski(0), clamp 5–95; przeżycie → Dusze ×2, śmierć → Krew ×2), dopasowanie grzechu (+50% łupu w Wyroku/Pokucie, +20 pkt w Próbie), ofiary jednej waluty w złej Maszynie → nic (zero, bez Trofeum/Ocalonego, +1 s zostaje), Passa (+5%/stopień, max +100%, 4 s), +1 s za zabójstwo, liczniki `kills/spared`, profil runu (liczniki ofiar per rodzina – dla Wagi/Kajdan). Trofeum i Ocalony: **losowanie jest** (szanse z danych: Próba 30% tier I; Wyrok/Pokuta tier I = 0), ale wynik tylko emituje zdarzenie `trophy_dropped` / `survivor_appeared` i pokazuje dymek `+1 TROPHY` / `SURVIVOR` bez dalszej logiki (M6, M7). **ROBOCZE: w M2 Ocalony idzie od razu „do Chóru” jako licznik `Run.choir_count` dający +5 Dusz/20 s** – żeby pętla Dusz miała sens już teraz; Trofeum zwiększa licznik `Run.trophies_pending`.
- Gra ręczna: klik ofiary → podświetlenie wolnych Maszyn (+ `SIN MATCH +50%` / `+20`), klik Maszyny → ofiara idzie (ok. 1 s animacji, logicznie od razu `occupied`), anulowanie (klik w posadzkę, PPM, Esc). Przeciąganie równolegle (ten sam `decide`).
- Ekran Budowy (pauza): lista Maszyn z `MachineDef` (3), koszt tylko piasek (tier I bez części – D14), `BUILD` albo `NO SLOTS`, podgląd. Złom w M2 istnieje jako licznik (`Run.scrap`, perk Scrap Stash → `scrap_start`), ale żadna Maszyna tier I go nie kosztuje; bez zaślepki startowego Złomu (`first_life_free_scrap` / `debug_start_scrap` niepotrzebne). Źródła Złomu: Złomowisko (M4), Koperty (M8); zużycie: tier II–III (M5).
- Maszyna startowa: Skrzynia Kluczy stoi na posadzce od startu życia (H2 Skazaniec).
- Zakładka MACHINES w prawym panelu: lista Maszyn z przyciskiem `BUILD` → otwiera ekran Budowy z tą Maszyną; klik Maszyny na posadzce → dymek (rodzina, cykl, ostatni łup) + `DISMANTLE`.
- Plamy krwi (`BloodStain`) przy zabójstwie, warstwa `Decals`, ukrywane przy `blood_mode == reduced`; animacje śmierci `_reduced`.
- Kafle walut w HUD aktualizują się; Passa `STREAK ×1.35`; pasek `KILLS n`; `SLOTS 1/4`; Waga: profil runu z liczników (krwawy ≥65% / 50-50 / duszny) jako napis.
- Zdarzenia i akcje (§7), bot krwawy/duszny/losowy (Analityk), testy 10 000 rzutów.

**NIE wchodzi:** tier II/III (M5), kryształy (M4), Tłum/Sito i ceny pierścieni = poziomy Tłumu 40/80/160/320 (D28; M7 – w M2 mocowania są narysowane, ceny `disabled`), pomocnicy (M6), karta Ocalonego z 3 przyciskami (M6), taca Trofeów (M7), Szczególni i Naznaczeni (M7), Seria i Grzech jako tagi Maszyn (M5; dopasowanie grzechu ofiary do **rodziny** nie istnieje – tag Grzech ma Maszyna tier II; w M2 żadna Maszyna nie ma tagu, więc `SIN MATCH` nigdy się nie pokazuje – ale kod jest), przesuwanie Maszyn (poza MVP).

## 3. Zależności

M1 (Hourglass, HUD, Tutorial/Demon). Grafika: 3 Maszyny seria B z systemu designu (`Animations/machines_hd_b/keyBox, sandCage, glassPath`), ofiary `victim-light/medium/heavy` 24×36, plamy `Gore/stain-1..3`.

## 4. Mechaniki

- `../DECYZJE.md`: M1–M5, M11–M13, O1, O3, O4, O7, O8, K1, K2, K4, K6, W1, D14, D16, D28.
- `../mechaniki/03_maszyny.md`, `../mechaniki/05_ofiary_i_zsyp.md`, `../mechaniki/02_krew_i_dusze.md` – istnieją, mechanik uzupełnia (treść z `02_maszyny_v3` §3–8, `04_kolejka` §1–4, `Krew_i_Dusze` §2–3).

## 5. Pliki do utworzenia / zmiany

| Ścieżka | Zawartość |
| --- | --- |
| `scripts/resources/machine_def.gd` | `class_name MachineDef extends Resource`: `@export var id: StringName`, `name_key: String`, `family: StringName` (verdict/penance/trial), `tier: int`, `slot_size: int`, `cost_sand_s: float`, `cost_blood: int`, `cost_souls: int`, `cost_scrap: int`, `cost_crystal_any: int`, `work_time_s: float`, `cooldown_s: float = 1.0`, `crystal_slots: int`, `tags: Array[StringName]`, `series_size: int = 1`, `sin: StringName`, `trial_base_survive: int` (pkt, 0–100), `trophy_chance: int` (pkt), `survivor_chance: int` (pkt), `loot_mult: float = 1.0`, `special_rule: StringName`, `sprite_frames: SpriteFrames`, `icon: Texture2D`, `note: String`; `func validate() -> Array[String]` (tier I ⇒ crystal_slots 0; slot_size ∈ {1,2,4}; family znana) |
| `scripts/resources/victim_def.gd` | `class_name VictimDef`: `id` (contrite/light/medium/heavy/hardened/innocent), `name_key`, `weight_share: float`, `blood: int`, `souls: int`, `only: StringName` (&"", &"blood", &"souls"), `is_rare: bool`, `work_time_mult: float`, `trial_points_add: int`, `sprite_variants: Array[Texture2D]` (plain/mask/sack), `glow: bool`, `special_id: StringName` |
| `scripts/resources/sin_def.gd` | `class_name SinDef`: `id`, `name_key`, `icon`, `weight: float = 1.0` |
| `data/machines/key_box.tres`, `sand_cage.tres`, `glass_path.tres` | §6 |
| `data/victims/contrite.tres … innocent.tres` (6) | §6 |
| `data/sins/greed.tres … lust.tres` (7) | `id`, `name_key SIN_GREED…`, ikona |
| `scripts/systems/floor_system.gd` | `class_name FloorSystem`: `const COLS=5, ROWS=3`; `cells: Array[StringName]` (15; `&""` wolne, inaczej machine instance id); `slots_total()` = `stat("slots_total")`; `slots_used`; `find_place(slot_size) -> Array[int]` (indeksy komórek: 1 → pierwsza wolna w kolejności rząd po rzędzie; 2 → dwie sąsiednie w rzędzie; 4 → 2×2); `occupy(cells, inst_id)`, `release(inst_id)`; `cell_to_px(i) -> Vector2` (dla UI, z `balance.json → floor.grid`) |
| `scripts/systems/machine_system.gd` | `class_name MachineSystem`; `class MachineInst: id (int), def_id, cells, state (IDLE/OCCUPIED/ACTIVE/COOLDOWN), victims: Array[VictimInst], work_left_ticks, cooldown_left_ticks, idle_ticks, crystal: StringName, last_loot: Dictionary, boosts: Dictionary`; `can_build(def_id) -> Dictionary {ok, why}` (piasek, Złom, Gniazda, miejsce, schemat – M5); `build(def_id) -> inst`; `dismantle(inst_id)` (zwrot `floor(cost_scrap × dismantle_refund)`, kryształ niszczony – M4); `place_victim(inst_id, victim_id)` → `OCCUPIED` → od razu `ACTIVE` z `work_left = work_time × victim.work_time_mult × boosts` (Seria w M5: czeka na komplet); `tick()`: ACTIVE → odlicza (nie w pauzie); 0 → `ResolveSystem.resolve(inst)` → `COOLDOWN` (1 s) → `IDLE`; `idle_ticks` rośnie, przy 15 s emituje `machine_idle_long`; `instances()`; emituje `machine_built`, `machine_dismantled`, `machine_state_changed`, `machine_cycle_started`, `machine_cycle_finished` |
| `scripts/systems/chute_system.gd` | `class_name ChuteSystem`; `rings: Array[VictimInst|null]` (4), `gutter: Array[VictimInst]` (bufor), `wave_left_ticks`, `wave_size`, `wave_interval_ticks`, `rings_count`; `start_life()`: spawn `start_count` od razu; `tick()`: odlicza; przy 0 → `spawn_wave()`: `for i in wave_size: v = VictimSystem.roll_victim(); gutter.append(v)`; potem `drain()`: dopóki jest wolny pierścień i ofiara w rynnie → przenieś (emit `victim_arrived(ring, victim)`); reset licznika; `take(victim_id) -> VictimInst` (zdejmuje z pierścienia, `drain()`); `is_full()`; `next_wave_s()`; `return_all_to_gutter()` (Shuffle – M8) |
| `scripts/systems/victim_system.gd` | `class_name VictimSystem`; `class VictimInst: id, weight_id, sin, blood, souls, only, is_rare, special_id, marked (M7), arrived_tick, source (chute/card)`; `roll_victim() -> VictimInst`: Ciężar `Rng.pick_weighted(&"victims", ids, shares)`, grzech `pick_weighted(&"victims", sins, weights)`; wycena = `def.blood/souls × progress_mult()` zaokrąglone do 5 (`round_to_5`); `progress_mult()` = `1.25 ^ floor(life_time_s / 300)`; `next_id` licznik |
| `scripts/systems/resolve_system.gd` | `class_name ResolveSystem`; `resolve(inst: MachineInst)`: dla każdej ofiary (M2: jedna) `_resolve_one(inst, def, v)`: `match def.family`: verdict → `_kill(...)`; penance → `_spare(...)`; trial → `p = clamp(def.trial_base_survive + sin_bonus_pts(def, v) + helper_pts(inst) + crystal_pts(inst) + blessing_pts() + v.trial_points_add, 5, 95)`; `survive = Rng.roll(&"trials", p/100.0)`; emituje `trial_resolved(inst, v, p, survive)`; `_kill`: jeśli `v.only == &"souls"` → `_nothing(reason=&"wrong_currency")` ale `Hourglass.kill_bonus()` i `kills += 1`; inaczej `blood = v.blood × fam_mult(×2 w Próbie) × (1 + sin_match 0.5) × def.loot_mult × (1 + streak) × (1 + hooks M7) × (1 + helper M6) × crystal (M4)`, zaokrąglone do 5 min 5; `Run.blood += blood`; `streak.on_kill()`; `Hourglass.kill_bonus()`; `Run.kills += 1`; `profile.add(&"kill")`; `trophy` roll (`Rng.roll(&"trials", trophy_chance/100)` – strumień `&"loot"` osobny); emit `victim_died {inst, victim, blood, trophy}`; `_spare`: analogicznie dla Dusz (bez Passy), `survivor` roll; emit `victim_spared {inst, victim, souls, survivor}`; `profile.add(&"spare")` (Próba: `&"gamble"` dodatkowo) |
| `scripts/systems/streak_system.gd` | `class_name StreakSystem`; `level: int`, `last_kill_tick`; `on_kill()`: jeśli `tick - last_kill_tick <= window_ticks` → `level = min(level+1, max_level)` else `level = 1`?? **Zasada K2:** zabójstwo w ciągu 4 s od poprzedniego +1 stopień; 4 s bez zabójstwa → zero. Implementacja: `tick()`: jeśli `level > 0 and tick - last_kill_tick > window` → `level = 0`, emit `streak_changed`; `on_kill()`: jeśli `last_kill_tick >= 0 and tick - last_kill_tick <= window` → `level += 1` (max 20); `last_kill_tick = tick`; `mult() -> float` = `level × step` (0.05) → bonus; `freeze_until_tick` (Gorąca Passa M8), `decay_window_override` (Ucho M4) |
| `scripts/systems/run_profile.gd` | `class_name RunProfile`; liczniki `counts: {kill, spare, gamble, automation, time, economy}`; `add(tag, n=1)`; `share(tag) -> float`; `scales_state() -> StringName` (`&"bloody"` jeśli Krew ≥ 65% łupu łącznie, `&"soulful"` jeśli Dusze ≥ 65%, inaczej `&"even"`) – liczone z `Run.blood_total_earned / souls_total_earned`; `mood()` → HUNGRY (bloody) / INTRIGUED (soulful) / THE DEMON (even) – W3 |
| `scripts/systems/blood_system.gd`? | **Nie** – Krew/Dusze to pola `Run` + `earn_blood(n, source)`/`earn_souls(n, source)` w `Run` emitujące `currency_changed`. Choir stub: `Run.choir_count`, `ChoirStub.tick()` co 20 s `+5 × choir_count` (w `SurvivorSystem` zalążku `scripts/systems/survivor_system.gd` – tylko licznik; M6 rozbuduje) |
| `scripts/autoload/run.gd` (zmiana) | nowe pola z §2; `blood_total_earned`, `souls_total_earned`; `systems = [life, chute, machines, resolve_queue?, survivors(stub), streak, profile, tutorial, demon]`; zapis kolejności w `ARCHITEKTURA.md` |
| `scripts/autoload/game_api.gd` (zmiana) | akcje §7; `available_actions()` buduje listę z `MachineSystem.can_build` dla każdej def, `place_victim` dla każdej pary (ofiara przy pierścieniu × Maszyna IDLE), `dismantle` dla każdej instancji, `open_build`, `close_screen`; `selected_victim` NIE jest stanem gry – zaznaczenie to stan UI; `decide({id:"place_victim", victim: 12, machine: 3})` |
| `scripts/ui/cellar.gd` (zmiana) | zaznaczenie ofiary (`_selected_victim`), podświetlenia, anulowanie, przeciąganie (`_drag_from`), wywołania `GameAPI.decide`; klik Maszyny bez zaznaczenia → `machine_popup.tscn`; klik Zsypu → tooltip; klik mocowania pierścienia → tooltip `RING · LATER` |
| `scenes/cellar/floor.tscn` + `floor_view.gd` | warstwy: `Tiles` (TextureRect posadzki 1512×~800 ×3), `Decals` (plamy), `Machines` (kontener `machine_view` instancji), `Victims` (ofiary idące), `Overlay` (ramki podświetleń, `SIN MATCH`); słucha `machine_built/dismantled/state_changed`, `victim_*` |
| `scenes/cellar/wall.tscn` + `wall_view.gd` | ściana 1512×180 ×3: cegły `panel`/`wall-seam`, Zsyp po lewej (`chute.tscn`: okap, otwór, zjeżdżalnia, blacha; pasek fali `NEXT WAVE 0:06` / `FALLING +2`; nogi w rynnie gdy `gutter` niepuste), 4 pierścienie co 140 px (`ring.tscn`: pierścień, ofiara `damned.tscn` pod nim, plakietka wyceny, `FREE`), 2 mocowania `RING 40`/`RING 80` (ceny Tłumu, D28) disabled |
| `scenes/ui/components/damned.tscn` + `damned.gd` | ofiara 24×36 ×3 (wariant plain/mask/sack wg hash id), plakietka: `blood`/`souls` z ikonami; jedna waluta: `20 ⊘` z przekreśleniem `flesh-dark`; ramka wyceny: zwykła `panel`, Niewinny `bone` (M7: rzadcy `alarm`); plakietka grzechu (Tag) – **widoczna zawsze** (D17: Sin Revealed usunięty, grzech i tak widać); `selected` → strzałka + rozjaśnienie; `walk_to(pos)` – przesunięcie skokowe 3 kl. (UI) |
| `scenes/ui/components/machine_view.tscn` + `machine_view.gd` | `AnimatedSprite2D` 48×48 ×2 (`idle` 1 kl., `work` z taśmy), nad nią: `CycleBar` (Meter sand, widoczny w ACTIVE), `LootPop` (Label `+10` z ikoną, 1 s, skok 3 px), `PullBubble` (`PULL!` gdy IDLE i są ofiary przy pierścieniach), `Highlight` (ramka `bone` gdy wolna i ofiara zaznaczona; `SIN MATCH +50%` Tag `alarm` gdy pasuje), `IdlePulse` (2 kl. gdy `idle_long`); ofiara w środku – własny sprite nad płytą z obrysem; po śmierci `BloodStain` pod Maszyną (`Decals`) i rozbryzg `CPUParticles2D` kwadratów `blood` (tylko `full`) |
| `scenes/ui/components/blood_stain.tscn` | `Sprite2D` z `stain-1..3` ×3, obrót 0/90/180/270 (`Rng`? **nie** – losowość wizualna z osobnego `RandomNumberGenerator` UI seedowanego z `victim.id`, żeby nie zaburzać strumieni gry), `visible = Settings.blood_mode == full`, słucha `settings_changed` |
| `scenes/ui/components/machine_popup.tscn` | dymek przy Maszynie: nazwa, rodzina (ramka `Pal.FAMILY_FRAME`), `CYCLE 6s`, `LAST +10 BLOOD`, `DISMANTLE · +1 SCRAP` (Button secondary) → `decide({id:"dismantle", machine})`; Esc/klik poza zamyka |
| `scenes/screens/build/build_screen.tscn` + `build_screen.gd` | nakładka z pauzą (`push_pause(&"build")` przez ScreenRouter): tło paski `pause-stripe`, `PausedBadge`, lewa kolumna lista `machine_row.tscn` (ikona, nazwa, rodzina, tier, `1 SLOT`), środek podgląd (sprite ×4, opis `MACHINE_<id>_DESC`, rodzina, cykl, `TRIAL 50%` dla Próby), prawa: koszt (`0:15` z ikoną klepsydry, `2 SCRAP` – brak → `alarm`), `SLOTS 1/4`, przycisk `BUILD` / `MISSING 1 SCRAP` / `NO SLOTS` / `NO SAND`; `BUILD` → `decide({id:"build_machine", machine})` → zamyka ekran; M5: zakładka schematów |
| `scenes/ui/hud/tabs/machines_tab.tscn` | lista `MachineDef` dostępnych (M2: 3; M5: odblokowane schematy) z `BUILT n` i przyciskiem `BUILD` → `ScreenRouter.show(&"build", {machine})` |
| `scenes/ui/hud/right_panel.gd` (zmiana) | Passa `STREAK ×1.35` (level×5%), `CHOIR +5/20s ×n`, `KILLS n`, `SLOTS used/total`, Waga: `THE SCALES · BLOODY 71%` z `RunProfile`; tablica (plaque) nastrój z `RunProfile.mood()` |
| `data/balance.json` (zmiana) | `floor: {cols:5, rows:3, cell_w_px:160, cell_h_px:180, origin_px:[80, 300], dismantle_refund: 0.5}`; `machines: {cooldown_s: 1.0, idle_pulse_after_s: 15, place_walk_s: 1.0}`; `chute: {start_count: 2, wave_size: 2, wave_interval_s: 15, rings: 4, gutter_cap: 99}`; `victims: {progress_mult: 1.25, progress_every_s: 300, round_to: 5}`; `resolve: {trial_mult: 2.0, sin_match_loot: 0.5, sin_match_trial_pts: 20, trial_clamp: [5, 95], min_loot: 5}`; `streak: {window_s: 4, step: 0.05, max_level: 20}`; `survivors: {choir_income: 5, choir_every_s: 20}` |
| `data/stats.json` (zmiana) | `slots_total` (4), `scrap_start` (0; perk 6), `wave_interval_mult` (1.0), `rings_bonus` (0), `machine_speed_mult` (1.0), `verdict_speed_mult`, `blood_mult` (1.0), `souls_mult` (1.0), `penance_souls_mult`, `trial_points_add` (0), `survivor_chance_add` (0), `trophy_chance_add` (0), `build_cost_sand_mult` (1.0), `build_cost_mult_verdict/penance/trial` (1.0), `dismantle_refund` (0.5), `streak_window_s` (4), `loot_mult_masked` (1.0 – Richer Damned) |
| `data/effects_catalog.json` (zmiana) | `implemented`: `stat_mod`; `planned`: `machine_speed_timed`, `verdict_speed_timed`, `next_n_loot_mult`, `next_n_verdict_kills_blood_mult`, `next_trial_points`, `streak_freeze_timed`, `streak_reset`, `machine_stall_timed`, `summon_next_victim {weight}`, `shuffle_rings` |
| `data/tutorial.json` (zmiana) | `FIRST_WAVE` (pierwsze `victim_arrived`), `FIRST_SELECT` (pierwsze zaznaczenie – zdarzenie UI → `decide({id:"ui_hint", hint:"select"})`? **nie** – samouczek reaguje tylko na zdarzenia gry: `FIRST_PLACE` (pierwsze `machine_cycle_started`), `FIRST_LOOT` (pierwsze `currency_changed` z łupu), `FIRST_BUILD` (pierwsze `machine_built` po startowej), `FIRST_TRIAL_RESULT`, `FIRST_STREAK` (level ≥ 3), `FULL_FLOOR` (pierwsze `chute_full`) |
| `locale/strings.csv` (zmiana) | `MACHINE_KEY_BOX_NAME,KEY BOX,SKRZYNIA KLUCZY`, `_DESC` ×3, `SIN_*` ×7, `WEIGHT_*` ×6, `UI_BUILD`, `UI_DISMANTLE`, `UI_MISSING_FMT,MISSING {n} {part}`, `UI_NO_SLOTS`, `UI_NEXT_WAVE,NEXT WAVE {t}`, `UI_FALLING,FALLING +{n}`, `UI_FREE,FREE`, `UI_PULL,PULL!`, `UI_SIN_MATCH_LOOT,SIN MATCH +50%`, `UI_SIN_MATCH_TRIAL,SIN MATCH +20`, `HUD_STREAK_FMT,STREAK ×{m}`, `HUD_SCALES_*`, `TUT_FIRST_WAVE,"Fresh ones. Pick one, then pick where it goes."`, `TUT_FIRST_PLACE,"Now the machine does the rest. You just watch."`, `TUT_FIRST_LOOT,"Blood buys now. Souls buy later. You'll need both."`, `TUT_FIRST_BUILD,"More machines, more mouths. Mind your sand."`, `TUT_FIRST_TRIAL_RESULT,"Fifty-fifty. I never lie in numbers."`, `TUT_FULL_FLOOR,"They'll wait. They have nowhere else to go."` |
| `tests/unit/test_floor_system.gd`, `test_machine_system.gd`, `test_chute_system.gd`, `test_victim_system.gd`, `test_resolve_system.gd`, `test_streak_system.gd`, `test_run_profile.gd`; `tests/stats/test_trial_odds.gd`, `test_victim_distribution.gd` | §12 |
| `docs/mechaniki/03_maszyny.md`, `zsyp_i_ofiary.md`, `krew_i_dusze.md`, `API.md` | spec |

## 6. Dane

**Maszyny tier I** (`data/machines/*.tres`, ROBOCZE wg Maszyny v3 §7 i Krew i Dusze 4.1):

| id | name | family | tier | slot | cost_sand_s | cost_scrap | work_time_s | trial_base_survive | trophy_chance | survivor_chance | note |
| --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- | --- |
| `key_box` | KEY BOX | trial | 1 | 1 | 20 | 0 | 5 | 50 | 30 | 30 | Maszyna startowa; „pasuje jeden klucz” |
| `sand_cage` | SAND CAGE | verdict | 1 | 1 | 15 | 0 | 6 | – | 0 | – | Krew |
| `glass_path` | GLASS PATH | penance | 1 | 1 | 20 | 0 | 7 | – | – | 0 | Dusze |

**Ofiary – Ciężary** (`data/victims/*.tres`, O3):

| id | share | blood | souls | only | work_mult | trial_pts | rare |
| --- | --- | --- | --- | --- | --- | --- | --- |
| contrite | 0.10 | 0 | 20 | souls | 1.0 | 0 | no |
| light | 0.20 | 5 | 15 | – | 1.0 | 0 | no |
| medium | 0.32 | 10 | 10 | – | 1.0 | 0 | no |
| heavy | 0.25 | 15 | 5 | – | 1.0 | 0 | no |
| hardened | 0.10 | 20 | 0 | blood | 1.0 | 0 | no |
| innocent | 0.03 | 60 | 60 | – | 1.5 | 0 | yes |

Suma udziałów = 1.00 (walidator). Grzechy 7 z równymi wagami.

`balance.json` sekcje jak w tabeli plików. Bez `debug_start_scrap` – tier I nie kosztuje Złomu (D14).

## 7. Logika krok po kroku

**Start życia:** `LifeSystem.on_life_start()` → Hourglass; `Run.scrap = stat("scrap_start")`; `Run.slots_total = stat("slots_total")`; `FloorSystem.reset()`; `MachineSystem.build_free(start_machine)` (Skrzynia Kluczy, bez kosztu, emit `machine_built {free:true}`); `ChuteSystem.start_life()` (2 ofiary od razu → `victim_arrived` ×2, licznik fali 15 s).

**Tick (kolejność w `Run.tick()`, poza pauzą):** Hourglass → Chute (`wave_left -= 1`; 0 → `spawn_wave` + `drain`) → Machines (ACTIVE odliczanie; 0 → `Resolve.resolve(inst)`; COOLDOWN) → Survivors stub (Chór co 20 s) → Streak (wygaszanie) → Tutorial → Demon → Life (sprawdza `sand_out`).

**Akcje `GameAPI.decide`:**

| id | params | warunki (`enabled`) | efekt | zdarzenia |
| --- | --- | --- | --- | --- |
| `build_machine` | `{machine: StringName}` | `MachineSystem.can_build` (piasek ≥ koszt, Złom ≥ koszt – w M2 zawsze 0, `slots_used + slot_size ≤ slots_total`, `FloorSystem.find_place` niepuste, schemat odblokowany – M5) | pobiera koszt (`Hourglass.remove_sand(cost, &"build")`, `Run.scrap -=`), tworzy instancję IDLE | `machine_built {inst, def, cells, free}` |
| `dismantle` | `{machine: int}` | instancja istnieje i stan ≠ ACTIVE (ROBOCZE: nie rozbieramy w trakcie pracy) | `Run.scrap += floor(cost_scrap × dismantle_refund)`, zwalnia miejsca i Gniazda | `machine_dismantled {inst, refund}` |
| `place_victim` | `{victim: int, machine: int}` | ofiara przy pierścieniu, Maszyna IDLE, `inst.victims.size() < series_size` | `ChuteSystem.take(victim)` → `MachineSystem.place_victim` → ACTIVE | `victim_placed {victim, machine}`, `machine_cycle_started {machine, work_s, victims}` |
| `open_build` | `{machine?: StringName}` | zawsze w Piwnicy | UI: `ScreenRouter.show(&"build")`; logicznie: `Hourglass.push_pause(&"build")` | `screen_opened {id}` |
| `close_screen` | `{}` | gdy ekran otwarty | `pop_pause` | `screen_closed` |
| `dismiss_speech` | – | M1 | | |

Boty w headless nie otwierają ekranu Budowy – `build_machine` jest dostępne bezpośrednio (ekran to tylko UI nad tą samą akcją; pauza nie ma znaczenia bez czasu rzeczywistego). `available_actions()` zwraca `build_machine` dla każdej def z `enabled` i `why_disabled` (`no_sand`/`no_scrap`/`no_slots`/`no_place`/`locked`), `place_victim` dla każdej legalnej pary (max 8 ofiar × 15 Maszyn = 120 wpisów – OK), `dismantle` per instancja, `open_build`, `close_screen`, `dismiss_speech`.

**Rozstrzyganie (`ResolveSystem`):**
1. `def = DB.machine(inst.def_id)`; `v = inst.victims[0]`.
2. `sin_match = def.tags.has(&"sin") and def.sin == v.sin` (M2 zawsze false).
3. Wyrok: `_kill(inst, def, v, mult = 1.0)`. Pokuta: `_spare(inst, def, v, 1.0)`. Próba: `p = clamp(base + (20 if sin_match) + helper_pts + crystal_pts + blessing_pts + v.trial_points_add + stat("trial_points_add"), 5, 95)`; `survive = Rng.roll(&"trials", p / 100.0)`; `emit trial_resolved {machine, victim, p_survive: p, survived}`; `survive ? _spare(…, 2.0) : _kill(…, 2.0)`.
4. `_kill`: `Run.kills += 1`; `Hourglass.kill_bonus()`; `profile.add(&"kill")` (+`&"gamble"` jeśli Próba); jeśli `v.only == &"souls"` → `emit victim_died {blood: 0, reason: &"wrong_currency"}`; return. Inaczej: `blood = v.blood × mult × (1 + (0.5 if sin_match)) × def.loot_mult × (1 + streak.bonus()) × stat("blood_mult") × (1 + hooks_bonus()) × helper_mult × crystal_mult`; `blood = max(round_to_5(blood), min_loot)`; `streak.on_kill()` (**po** policzeniu – zabójstwo, które podnosi Passę, korzysta ze stopnia sprzed? **ROBOCZE: Passa liczona przed podniesieniem** – pierwsze zabójstwo serii bez bonusu); `Run.earn_blood(blood, &"machine")`; `trophy = Rng.roll(&"loot", (def.trophy_chance + stat("trophy_chance_add") + helper_trophy_pts) / 100.0)`; `emit victim_died {machine, victim, blood, trophy, streak_level, sin_match}`; jeśli `trophy` → `emit trophy_dropped {machine, victim, kind: &"common"}` (M7 obsłuży; M2 `Run.trophies_pending += 1`).
5. `_spare`: `Run.spared += 1`; `profile.add(&"spare")`; `only == &"blood"` → nic; `souls = v.souls × mult × (1 + 0.5 sin) × def.loot_mult × stat("souls_mult") × …`; `earn_souls`; `survivor = Rng.roll(&"loot", (def.survivor_chance + stat("survivor_chance_add")) / 100.0)`; `emit victim_spared {...}`; jeśli `survivor` → `emit survivor_appeared {machine, victim}` (M2: `Run.choir_count += 1` jako zaślepka, dymek `SURVIVOR → CHOIR`).
6. `inst.last_loot = {...}`; `inst.victims.clear()`; `state = COOLDOWN`.

**Zsyp:** `spawn_wave()`: `n = wave_size` (M7: Tłum/Sito); `for i in n: gutter.append(VictimSystem.roll_victim())`; `emit wave_fell {n}`; `drain()`: `while gutter and free_ring(): ring[k] = gutter.pop_front(); emit victim_arrived {ring:k, victim}`; jeśli `gutter` niepuste → `emit chute_full` (raz na stan). Pasek fali w UI: `wave_left_ticks`; gdy `is_full()` licznik **stoi** (Piwnica v4 §3: „pasek fali stoi”) – `tick()` nie odlicza, gdy rynna niepusta. **ROBOCZE** – zgłosić (alternatywa: odlicza, ale rynna rośnie).

**Gra ręczna (UI `cellar.gd`):** `_on_victim_clicked(id)` → `_selected = id`, `floor_view.highlight_targets(GameAPI.available_actions().filter(place_victim && victim==id))` (ramka `bone` + Tag `SIN MATCH` jeśli `action.params.sin_match`); `_on_machine_clicked(m)`: jeśli `_selected` → `GameAPI.decide({id: place_victim, victim, machine})` → `_selected = null`; inaczej popup. Anulowanie: klik w `Tiles`, PPM, Esc → `_selected = null`, `clear_highlights`. Przeciąganie: `_on_victim_drag_start` → to samo zaznaczenie; `drop` na Maszynie → ta sama akcja. UI pokazuje ofiarę idącą 1 s (`place_walk_s`) – **logicznie** Maszyna już pracuje (cykl liczy się od `decide`).

**Krew ograniczona:** `BloodStain.visible`, `machine_view` wybiera `work_reduced` jeśli istnieje, cząsteczki wyłączone; HUD bez zmian.

**Profil runu / Waga / nastrój:** `RunProfile` liczy ofiary per tag; `scales_state()` z proporcji zarobionych walut; `Plaque` pokazuje `HUNGRY · BLOOD` / `INTRIGUED · SOULS` / `THE DEMON`. Bez bonusów (K3, W3).

## 8. UI / ekrany

- **Makiety:** Piwnica v4 (`ScreenCellar.html` – ściana §3, posadzka §4, prawy panel §7), Budowa (`ScreenBuildTrap.html` – pomocnicza, przerobić pod Maszyny HD: zamiast części lista `SCRAP ×2`).
- **Komponenty → sceny:** `Damned`, `Nest`→`machine_view` (bez ramki Gniazda – Maszyny stoją swobodnie; ramka rodziny tylko w podglądzie i popupie), `BloodStain`, `Tag`, `Meter`, `ShopItem`→`machine_row`, `PausedBadge`.
- **Pokazać:** ściana z Zsypem i 4 pierścieniami, ofiary z wyceną i grzechem, pasek fali, nogi w rynnie przy pełnej posadzce, Maszyna startowa, budowa 2 kolejnych, cykl (pasek), łup `+10` nad Maszyną, Passa, plamy, `PULL!`, pulsowanie bezczynnej, popup Maszyny z `DISMANTLE`, zakładka MACHINES, ekran Budowy z pauzą.
- **Zaślepki:** mocowania `RING 40/80` (ceny Tłumu, D28; disabled, tooltip `LATER`), `+1 TROPHY` (dymek, licznik w HUD `TRAY n` disabled), `SURVIVOR → CHOIR` (dymek), kafel Dusz `CHOIR ×n`, Waga tekstowa, zakładki CRYSTALS/HELPERS/ENVELOPES/ROOMS/DEMON disabled.

## 9. Grafika i animacje

- **W systemie designu:** `Animations/machines_hd_b/keyBox|sandCage|glassPath` (`_idle.png` 144×144 = 48×3? – uwaga: GIF ×3, taśma `_strip.png` 48 px 7–13 klatek) → w grze 48×48 **×2**; ofiary `Characters/victim-light/medium/heavy.png` 24×36 (×3), `victim-innocent` 24×36 + `glow` 36×52; `Gore/stain-1..3`; makieta ściany/Zsypu/posadzki (zrzut w `ScreenCellar.html`).
- **Grafik dorabia:** kafle posadzki 3/4 z rynnami (tile 32×32 ×3), cegły ściany + listwa, Zsyp (okap, otwór, zjeżdżalnia, blacha ze śladem krwi + wariant `_reduced` bez krwi), pierścień + mocowanie puste, plakietki wyceny/grzechu, ikony 7 grzechów 16 px, ramki podświetleń, pasek fali, ikony 3 Maszyn 20 px do listy, wariant `sack`/`mask`/`plain` ofiar (system ma po jednym – grafik robi 3 warianty dla light/medium/heavy = 9), `Nest` wycofane. Aktualizuje system designu (Pułapki → „Maszyny”: stany w grze; Postacie: warianty ofiar; Ekrany: Piwnica „w grze M2”, Budowa HD).
- **Animator:** `assets/anim/machines/key_box.tres`, `sand_cage.tres`, `glass_path.tres` (`idle` 1 kl., `work` z taśmy seria B, fps 4–8 wg `../grafika/05_animacje.md`, `hit_frame` = klatka wyniku, `work_reduced` dla Klatki z Piaskiem bez krwi – piasek zasypuje, bez rozbryzgu), ofiara `walk` 2 kl. 4 fps, `fall` 3 kl. (spadanie z Zsypu), `idle` 2 kl. 2 fps; `idle_pulse` płyty Maszyny 2 kl.; `loot_pop` to UI (Label). Wstrząs 1 px na `hit_frame` przy zabójstwie (`Camera2D.offset` całe piksele; off przy `reduce_motion`), hit-stop 0,08 s **tylko wizualny** (UI zamraża animację, logika nie).
- Placeholdery dopuszczalne: posadzka `void-2`, ściana `panel` z liniami `wall-seam`, Zsyp prostokąt `ash-light` z napisem `CHUTE`.

## 10. Samouczek

Kwestie: `FIRST_WAVE`, `FIRST_PLACE`, `FIRST_LOOT`, `FIRST_BUILD`, `FIRST_TRIAL_RESULT`, `FIRST_STREAK` (level ≥ 3: „Keep them coming. Blood likes a rhythm.”), `FULL_FLOOR`. Każda raz na grę, nie blokuje. Pierwsze życie ma być ~3 min i nauczyć: fala → Maszyna → łup → śmierć (T2) – start 3:00 piasku daje 2 budowy tier I (0:15–0:20 każda, bez Złomu – D14) i ok. 10–15 ofiar; Analityk mierzy.

## 11. Zadania per agent

1. **Mechanik:** `MachineDef/VictimDef/SinDef`, dane, `FloorSystem`, `MachineSystem`, `ChuteSystem`, `VictimSystem`, `ResolveSystem`, `StreakSystem`, `RunProfile`, Chór-stub, `Run` pola, akcje/zdarzenia w `GameAPI`/`EventBus`/`API.md`, `balance.json`, `stats.json`, `effects_catalog.json` (planned), `tutorial.json`, testy jednostkowe i statystyczne, 3 pliki `mechaniki/`. Zgłasza do kolejki: pytania ROBOCZE (Passa przed/po, pasek fali przy pełnej posadzce, grzech zawsze widoczny, rozbiórka w trakcie pracy).
2. **Projektant perków:** przegląda `stats.json` pod gałęzie Maszyny i Ofiary Drzewa Blizn (Fifth Slot → `slots_total`, Scrap Stash → `scrap_start`, Careful Hands → `dismantle_refund`, Longer Queue → `rings_bonus`, Open Door → `wave_interval_mult`, Richer Damned → `loot_mult_masked`; Sin Revealed usunięty – D17) – dopisuje brakujące staty jako prośbę do mechanika; przygotowuje `docs/perki/maszyny_i_ofiary.md`; sprawdza, czy 3 teksty opisów Maszyn (`MACHINE_*_DESC`) są w jego stylu (teksty Maszyn pisze projektant perków – EN + PL).
3. **Grafik:** wszystko z §9, sceny `floor.tscn`, `wall.tscn`, `chute.tscn`, `ring.tscn`, `damned.tscn`, `machine_view.tscn`, `blood_stain.tscn`, `machine_popup.tscn`, `build_screen.tscn`, `machines_tab.tscn`, `machine_row.tscn`, `cellar.gd` (UI), `docs/grafika/ekrany/cellar.md` (pozycje px: ściana y=0–180×3?, pierścienie co 140, siatka 160×180 od (80,300)), `build.md`; `assets.json`; system designu.
4. **Animator:** 3 Maszyny `.tres` z `hit_frame`, warianty `_reduced`, ofiary `walk/fall/idle`, `idle_pulse`; `docs/grafika/05_animacje.md` tabela; system designu Animacje.
5. **Recenzent:** 8 wymagań (szczególnie: `ResolveSystem` używa tylko `Rng.roll(&"trials"/&"loot")`; UI nie liczy niczego – `SIN MATCH` bierze z `available_actions`); liczby w danych; `blood_mode` w każdym nowym elemencie; test 10 000 rzutów; `docs/recenzje/M2.md`.
6. **Kustosz:** `STAN.md`, słownik (chute, ring, gutter, wave, weight ids, streak, cell, profile), `KOLEJKA.md` (pytania ROBOCZE do autora, prośby grafika), przygotowanie **testu z autorem #1**: scenariusz 15 min (zbuduj 3 Maszyny, przeżyj 2 życia, oceń klik-klik vs przeciąganie, rytm fal 15 s, czytelność wyceny), formularz wrażeń → po teście wpisy do `DECYZJE.md` Propozycje.
7. **Analityk:** boty `krwawy` (buduje Wyroki, kładzie Ciężkich/Średnich/Zatwardziałych do Wyroku, Skruszonych/Lekkich do Pokuty jeśli jest, resztę do Próby), `duszny` (odwrotnie), `losowy` (już jest) – w `scripts/sim/bots/` (**pliki botów pisze Analityk**, bo to `tools/sim`-podobne; ale muszą być GDScript w projekcie → folder `scripts/sim/bots/` należy do analityka – wpis w `00_przeglad.md` §2 własność: dopisać); parametry botów (próg piasku, przy którym buduje; preferencja rodziny) w `sim/boty/<profil>.json`. Metryki: `life_length_s`, `blood_total`, `souls_total`, `victims_processed`, `victims_per_min`, `blood_per_min`, `souls_per_min`, `streak_max`, `trial_survive_rate` (vs `p_survive` średnie), `machines_built`, `wrong_currency_count`, `chute_full_s` (czas z pełną posadzką), `sand_net_rate_60s`. Scenariusze: `regresja/m2_posadzka.yaml` (3 boty × 5 seedów), `sweep` `chute.wave_interval_s ∈ {9,12,15,18}`, A/B `machines.sand_cage.work_time_s 6 vs 5`. Katalog: wpisy „Każda Maszyna” (3), „Rodziny” (udział w łupie bota zestrojonego – strojenie dopiero M13, na razie 3 boty stałe), „Próba” (szansa UI = kod: `trial_resolved.p_survive` vs częstość `survived` na 10 000 → < 1 pp), „Zsyp” (czas pełnej posadzki > 25% życia = alarm), „Krew/Dusze” (bot krwawy ma ≥ 65% Krwi, duszny ≥ 65% Dusz – inaczej boty źle grają). **Progi alarmu:** życie bota krwawego < 180 s (budowa nic nie daje – Krew nie kupuje czasu do M4, więc życie = 180 s + kill bonus ≤ 15 s/min → ok. 220–240 s: alarm, jeśli < 185 lub > 260); `wrong_currency_count` u bota krwawego > 10% ofiar; `trial_survive_rate` − średnie `p` > 1 pp; `events_total` = 0.

## 12. Testy

- `test_floor_system.gd`: `test_find_place_size1_row_major`, `test_find_place_size2_adjacent`, `test_find_place_size4_square`, `test_release_frees_cells`, `test_15_max`.
- `test_machine_system.gd`: `test_build_costs_sand_and_scrap`, `test_build_fails_no_slots`, `test_build_fails_no_scrap_reason`, `test_free_start_machine`, `test_state_cycle_idle_active_cooldown_idle` (ticki: 6 s = 120, cooldown 20), `test_cycle_frozen_in_pause`, `test_dismantle_refund_floor` (2 → 1), `test_dismantle_blocked_when_active`, `test_idle_long_signal_after_15s`, `test_work_time_mult_innocent_1_5`.
| `test_chute_system.gd`: `test_start_two_victims`, `test_wave_every_15s_size_2`, `test_full_floor_buffers_in_gutter_no_loss`, `test_drain_on_take`, `test_wave_timer_stops_when_full` (ROBOCZE), `test_victim_arrived_events`.
- `test_victim_system.gd`: `test_valuation_from_def`, `test_progress_mult_every_5min` (10 min → ×1.5625 zaokrąglone do 5), `test_round_to_5`, `test_only_currency_flags`.
- `test_resolve_system.gd`: `test_verdict_always_kills`, `test_penance_always_spares`, `test_trial_uses_trials_stream`, `test_trial_clamp_5_95`, `test_trial_x2_loot`, `test_wrong_currency_gives_nothing_but_kill_bonus`, `test_sin_match_loot_50` (fixture Maszyna z tagiem), `test_sin_match_trial_20pts`, `test_streak_applied_before_increment`, `test_min_loot_5`, `test_trophy_roll_on_loot_stream`, `test_survivor_increments_choir_stub`, `test_profile_counts`.
- `test_streak_system.gd`: `test_increment_within_4s`, `test_reset_after_4s`, `test_max_20`, `test_bonus_mult`.
- `test_run_profile.gd`: `test_scales_bloody_at_65`, `test_mood_mapping`.
- **Statystyczne (10 000):** `tests/stats/test_trial_odds.gd`: dla p ∈ {5, 30, 50, 70, 95} 10 000 rozstrzygnięć → częstość w ±1 pp; `test_victim_distribution.gd`: 10 000 ofiar → udziały Ciężarów ±1 pp, grzechów ±1,5 pp.
- `tests/sim/`: `test_bloody_bot_life` (seed 3, życie kończy się, `blood_total > 0`, `kills > 0`), `test_determinism_with_machines` (dwa przebiegi identyczne).

## 13. Kryteria akceptacji

- [ ] Start życia: Skrzynia Kluczy na posadzce, 2 ofiary przy pierścieniach, `NEXT WAVE 0:15`, `SLOTS 1/4`, `SCRAP 6`.
- [ ] Klik ofiary → wolne Maszyny z ramką; klik Maszyny → ofiara idzie, Maszyna pracuje z paskiem; po cyklu `+N` nad Maszyną i liczniki w HUD rosną; Esc/PPM/klik w posadzkę anuluje; przeciąganie działa tak samo.
- [ ] Ekran Budowy zatrzymuje piasek (`TIME PAUSED`), pokazuje 3 Maszyny z kosztami w piasku, `BUILD` odejmuje piasek, Maszyna pojawia się na wolnym miejscu siatki; `NO SLOTS` gdy brak.
- [ ] Rozbiórka tier I zwraca 0 Złomu (brak części – D14) i zwalnia Gniazdo; test `dismantle_refund` na fixture z `cost_scrap: 2` → 1.
- [ ] Wyrok: zawsze Krew i +1 s (timer widocznie rośnie); Pokuta: zawsze Dusze; Próba: `50%` w popupie, wynik raz tak, raz nie, łup ×2.
- [ ] Zatwardziały w Pokucie i Skruszony w Wyroku dają `+0` z przekreśloną ikoną; plakietka pokazuje `20 ⊘`.
- [ ] Passa: 3 zabójstwa w 4 s → `STREAK ×1.10` (po 2 stopniach), po 4 s bez → `×1.00`.
- [ ] Pełna posadzka: fala czeka (`nogi` w rynnie), nic nie przepada; zabranie ofiary → następna spada.
- [ ] Plamy zostają do końca życia; `Settings.blood_mode = reduced` ukrywa plamy i rozbryzgi natychmiast, Klatka z Piaskiem gra `work_reduced`.
- [ ] 15 s bezczynności → Maszyna pulsuje; `PULL!` gdy stoi, a ofiary czekają.
- [ ] Waga/tablica: po 10 Wyrokach `HUNGRY`; po 10 Pokutach `INTRIGUED`.
- [ ] 10 000 Prób: częstość = p ± 1 pp; udziały Ciężarów ± 1 pp.
- [ ] Headless: boty krwawy/duszny/losowy kończą życia; determinizm; regresja Analityka `m2_posadzka` zielona; sweep fal zapisany.
- [ ] Test z autorem #1 przeprowadzony, wrażenia w `DECYZJE.md` Propozycje; decyzja klik vs przeciąganie zapisana (albo „oba zostają do M5”).

## 14. Ryzyka i pułapki

- **`available_actions` z parami ofiara×Maszyna** może być duże przy 8 pierścieniach i 15 Maszynach (120) – akceptowalne; boty filtrują. Nie generować par dla Maszyn ACTIVE.
- **Passa a Seria (M5)**: Wielki Kołowrót zabija 3 naraz – każde zabójstwo osobno podnosi Passę (`on_kill` ×3 w tym samym ticku → +3 stopnie). Zapisać w `krew_i_dusze.md` jako ROBOCZE.
- **Zaokrąglanie do 5** przy małych wartościach (5 Krwi × 1,05 = 5,25 → 5) sprawia, że Passa nie działa na Lekkich do stopnia 10 – to cecha systemu „wielokrotności 5”; Analityk ma to zmierzyć, zgłosić, jeśli Passa jest martwa.
- **Strumienie Rng:** `trials` (wynik Próby), `loot` (Trofeum/Ocalony), `victims` (fale). Nie mieszać – test deterministyczny wykrywa.
- **UI `place_walk_s` 1 s** – logika już pracuje; gracz może zobaczyć „pusta Maszyna z paskiem” przez 1 s; animator synchronizuje wejście ofiary z pierwszą klatką `work`.
- **Złom w życiu 1:** nie jest problemem – tier I nie kosztuje Złomu (D14); Złomowisko (M4) i Koperty (M8) zasilają tier II+.
- **Pasek fali stoi przy pełnej posadzce** – ROBOCZE; alternatywa „rynna rośnie bez limitu” zmienia balans Tłumu (M7).

## 15. Co zostawiamy na później

Tier II/III, Seria, Grzech jako tag (M5); kryształy, rozbiórka niszcząca kryształ, Złomowisko (M4); Tłum/Sito, ceny pierścieni = Tłum 40/80/160/320 (D28), rzadcy ze sprite'ami i poświatą, Naznaczeni, Trofea na tacy (M7); karta Ocalonego, Chór prawdziwy, pomocnicy ±10 pkt (M6); karty przyzwania i Shuffle (M8); Kajdany wpływające na Maszyny (M9); Dyby i przesuwanie Maszyn (poza MVP).
