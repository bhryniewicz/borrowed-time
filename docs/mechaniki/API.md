# API · Kontrakt logiki gry (EventBus, GameAPI, snapshot)

**Stan na:** 02.11.2026 · **Kamień:** M0–M2 (zaimplementowane: M0, M1, M2) · **Kanon:** `../DECYZJE.md` F11, F12, D45, D50, D51
**Właściciel:** Mechanik. Każde nowe zdarzenie, akcja, pole `snapshot()` albo metoda autoloadu trafia tutaj **w tym samym kroku** co kod.
**Czytają:** Grafik (UI tylko czyta stan i woła `GameAPI.decide()`), Analityk (boty, metryki z dziennika), samouczek, Recenzent.
Architektura i kolejność ticku: `ARCHITEKTURA.md`. Tryb headless i format dziennika: `symulacja.md`.

---

## 1. Autoloady (kolejność w `project.godot`)

| # | Autoload | Plik | Publiczne API (M0) |
| --- | --- | --- | --- |
| 1 | `Pal` | `scripts/autoload/pal.gd` (generowany, Grafik) | stałe 17 tokenów, `FAMILY_FRAME`, `RARITY_FRAME`, `CRYSTAL`, `BRANCH` |
| 2 | `Rng` | `rng.gd` | `STREAM_NAMES` (M2: + `loot` – Trofeum/Ocalony; `victims` – fale, `trials` – wynik Próby), `set_seed(seed)`, `master_seed()`, `random_seed()`, `stream(name)`, `roll(name, p) -> bool`, `randf(name)`, `randi_range(name, a, b)`, `pick_weighted(name, items, weights) -> Variant`, `shuffle(name, arr)`, `state() -> Dictionary`, `restore(d)` |
| 3 | `EventBus` | `event_bus.gd` | `emit(name, payload := {})`, `enable_log(path) -> bool`, `disable_log()`, `flush()`, `is_logging()`, `log_path()`, `verbose: bool`; sygnały z §3 |
| 4 | `DB` | `db.gd` | `balance: Balance`, `defs`, `stats: Array`, `effects: Array`, `tutorial: Array` (M1, `data/tutorial.json`), `reload()`, `reset_overrides()`, `scan(folder, category)`, `get_def(category, id)`, `all(category)`, `machine(id)`, `victim(id)` (M2), `sin_def(id)` (M2), `machines_by_family(f)`, `override_def("kategoria/id", field, value) -> bool`, `try_override_def(path, field, value) -> String` (M1, ścisłe: "" = OK, inaczej błąd – Q-019a), `def_overrides()`, `validate() -> Array[String]` (M1: + `stats.json` `default` = `balance.json` z pola `balance`, `tutorial.json`; M2: suma `weight_share` Ciężarów = 1, klucze `name_key`/`desc_key` Maszyn, Ciężarów i grzechów w `strings.csv`, `machines.start_machine` istnieje) |
| – | `Balance` (klasa, `DB.balance`) | `scripts/resources/balance.gd` | `get_value(path, default)`, `has_value(path)`, `override(path, value)`, `overrides: Dictionary`, `tick_seconds`, `s_to_ticks(s) -> int` (najbliższy, połówki w górę), `ticks_to_s(t)`, `ticks_per_second()`, `_validate()`, `static from_json(path)`, `static from_dict(d)`, `static parse_cli_value(text)` |
| 5 | `Settings` | `settings.gd` | pola: `blood_mode` (`full`/`reduced`, D51), `reduce_motion`, `screen_shake`, `volume_master/music/sfx`, `locale` (`en`), `fullscreen`, `scale_mode` (`fractional`/`integer`, D27), `debug_log`; `load_settings()`, `save_settings()`, `set_value(key, v) -> bool` (→ `settings_changed`), `apply()`, `to_dict()`, `reset()`, `persist: bool` |
| 6 | `Meta` | `meta.gd` | pola z §4.2; `to_dict()`, `load_from_dict(d)`, `load_from_file(path) -> bool`, `reset()`, `SCHEMA_VERSION = 1` |
| 7 | `Run` | `run.gd` | pola z §4.1; `start(opts)` (buduje systemy; `opts.demon_carry`), `start_floor()` (M2: `scrap = scrap_start`, `slots_total = slots_start`, Maszyna startowa `machines.start_machine` za darmo, ofiary startowe), `earn(currency, amount, source, machine := -1)` (M2: `blood`/`souls`/`scrap` → `currency_changed`; Krew i Dusze liczą się do `blood_total_earned`/`souls_total_earned` i Wagi), `spend(currency, amount, source) -> bool` (M2), `currency_value(c)`, `screen() -> StringName` (M2: szczyt `screens`), `tick()`, `seconds()`, `snapshot()`, `dispose_systems()`, `systems: Array`, `effects`, `demon`, `tutorial`, `life`; M2: `floor_sys: FloorSystem`, `victims: VictimSystem`, `chute: ChuteSystem`, `machines: MachineSystem`, `resolve: ResolveSystem`, `streak: StreakSystem`, `profile: RunProfile`, `survivors: SurvivorSystem` |
| 8 | `Hourglass` | `hourglass.gd` (M1) | `sand_ticks` (odczyt `Run.sand_ticks`), `alarm: bool`, `PAUSE_REASONS`, `SOURCE_CURSE`, `CURSE_SOURCES`; `reset()`, `start_life(ticks)`, `announce()`, `tick()`; pauza: `push_pause(reason)`, `pop_pause(reason)` (licznik per powód), `is_paused()`, `is_paused_by(reason)`, `pause_reasons()` (posortowane); tempo: `rate()`, `push_rate_mult(id, m)`, `pop_rate_mult(id)`; zatrzymanie: `stop_for_ticks(n)`, `stopped_ticks()`, `is_stopped()`, `years_flowing()` (D54, dla M9); piasek: `sand_s()`, `add_sand(ticks, source)`, `remove_sand(ticks, source, floor_ticks := 0) -> int`, `kill_bonus() -> float`, `kill_bonus_given_s()`, `is_out()`; `format_mmss(ticks)` (sekundy w górę), `static format_seconds(s)`, `snapshot()`. Reguły: `mechaniki/01` §5 |
| 9 | `Save` | `save.gd` | `enabled`, `path`, `save_meta() -> bool`, `load_meta() -> bool`, `static migrate(d, from_version)`, `has_save()`, `delete_save()`, `to_dict()`, `read_only`, `last_error`, `FORMAT_VERSION = 1` |
| 10 | `GameAPI` | `game_api.gd` | `start_life(opts)`, `end_life(reason)`, `advance(ticks)`, `available_actions()`, `decide(action)`, `snapshot()`, `max_ticks`, `sim_mode`, `last_summary` |

### Systemy (`scripts/systems/`, `RefCounted`, instancje w `Run` na jedno życie)

Każdy system: `tick(ticks := 1)`, `runs_in_pause() -> bool`, `dispose()` (odłączenie od `EventBus`).

| Klasa | Instancja | API | W pauzie |
| --- | --- | --- | --- |
| `StatLayer` | `Run.effects.layer` | `defs`, `mods`, `base_overrides`, `base(id)` (nadpisanie > `balance.json` z pola `balance` > `default`), `value(id)` = `clamp((base + Σ add) × (1 + Σ (mult − 1)) × Π layer, min, max)` (D43), `OPS = [add, mult, layer]` | – |
| `EffectSystem` | `Run.effects` | `stat(id) -> float`, `has_stat(id)`, `static base_value(id)`, `add_mod(stat, op, value, source, duration_ticks := 0) -> bool` (to samo źródło + stat + op odświeża – E6), `remove_source(source) -> int`, `remove_all(prefix) -> int`, `apply_effect(effect, source) -> bool` (typy `implemented` z katalogu; inne – jedno ostrzeżenie na typ), `apply_life_start()` (M3), `mods_json()`. Zegar efektów na czas: `Run.life_time_ticks` (stoi w pauzie, płynie przy zatrzymaniu) | nie |
| `DemonSystem` | `Run.demon` | `say(kind, key, ttl_s := -1, args := {}, action := {})`, `dismiss() -> bool`, `current`, `queue`, `current_json()`, `mood()` (M2: z `RunProfile` – `hungry`/`intrigued`/`neutral`), `carry_over()`, `hand_over()` (M2, Q-034b: kończy bieżący dymek `reason: carried` i zwraca wpisy z `carried: true`), `clear()`; `KIND_DIALOG/TUTORIAL/OFFER` | tak (oferta stoi) |
| `TutorialSystem` | `Run.tutorial` | `trigger(flag) -> bool`, `is_seen(flag)`, `skip_all()`, `pending` | tak |
| `LifeSystem` | `Run.life` | `on_life_start()`, `after_life_started()`, `before_death() -> bool` (hak M3/M9), `tick()` → `GameAPI.end_life(&"sand_out")` | nie |

| `FloorSystem` (M2) | `Run.floor_sys` | `cells: Array[int]` (15, `FREE = -1` albo id Maszyny), `cols`, `rows`, `find_place(slot_size) -> Array[int]` (1 → pierwsze wolne rząd po rzędzie; 2 → dwa sąsiednie w rzędzie; 4 → 2×2), `occupy(idx, id)`, `release(id) -> Array[int]`, `free_count()`, `cell_to_px(i) -> Vector2` (lewy górny róg z `balance.json → floor.*`), `to_json()` | – (nie tickuje) |
| `VictimSystem` (M2) | `Run.victims` | `class VictimInst` (`id`, `weight_id`, `sin_id`, `look`, `blood`, `souls`, `only`, `is_rare`, `special_id`, `marked`, `work_time_mult`, `trial_points_add`, `arrived_tick`, `source`, `to_json()`), `roll_victim(source)` (strumień `victims`: Ciężar wg `weight_share`, grzech wg `weight`, wygląd wg `victims.look_weights`), `make_victim(weight, sin, look)` (bez losowania – testy, przyzwania M8), `progress_mult()`, `revalue(v)`, `update_progress() -> bool`, `progress_step` | – (woła go `ChuteSystem`) |
| `ChuteSystem` (M2) | `Run.chute` | `rings: Array` (`VictimInst` albo `null`), `gutter: Array`, `wave_left_ticks`, `waves`, `start_life()`, `spawn_wave()`, `take(victim_id) -> VictimInst` (zdejmuje i zsuwa następną z rynny), `ring_of(id)`, `victim_at_ring(id)`, `waiting()`, `free_rings()`, `is_full()`, `next_wave_s()`, `interval_ticks()`, `wave_size()`, `drain()`, `return_all_to_gutter()` (Shuffle – M8), `to_json()` | nie |
| `MachineSystem` (M2) | `Run.machines` | `IDLE/OCCUPIED/ACTIVE/COOLDOWN`, `class MachineInst` (`id`, `def_id`, `family`, `tier`, `cells`, `state`, `victims`, `work_total_ticks`, `work_left_ticks`, `cooldown_left_ticks`, `idle_ticks`, `idle_long`, `crystal`, `placed_by`, `cycles`, `last_loot {blood, souls}`, `is_free`, `to_json()`), `instances`, `build_cost(def) -> {sand_s, blood?, souls?, scrap?, crystal_any?}`, `can_build(def_id) -> {ok, why}`, `is_unlocked(def)` (M2: tier I), `build(def_id, free_build := false)`, `can_dismantle(id)`, `dismantle_refund(def) -> int`, `dismantle(id) -> int`, `get_inst(id)`, `idle_machines()`, `work_ticks(m, v)`, `place_victim(m, v, placed_by := &"player")`, `built_count`, `to_json()` (+ `pull`, `p_survive`) | nie |
| `ResolveSystem` (M2) | `Run.resolve` | `static round_currency(x) -> int` (jedyne zaokrąglenie walut: `resolve.round_to` 5, `round_mode` `nearest`/`up`/`down`), `static sin_match(def, v)`, `trial_chance(m, v | null) -> float` (0–1, clamp `[trial_survive_min, trial_survive_cap]`), `preview(m, v) -> {family, blood?, souls?, nothing, sin_match, p_survive?}`, `resolve(m) -> Array` (wyniki = payload `victim_died`/`victim_spared`) | – (woła go `MachineSystem`) |
| `StreakSystem` (M2) | `Run.streak` | `level`, `last_kill_tick`, `max_reached`, `freeze_until_tick` (M8), `on_kill()` (tylko zabójstwo z Krwią – zła waluta nie woła), `reset()` (M8), `bonus()` (= `level × streak.step`), `mult()` (1 + bonus), `window_ticks()`, `left_s()`, `to_json()` | nie (zegar stoi) |
| `RunProfile` (M2) | `Run.profile` | `counts {kill, spare, gamble, automation, time, economy}`, `add(tag, n)`, `share(tag)`, `blood_share()`, `scales_state()` (`bloody`/`soulful`/`even`, próg `profile.scales_threshold`), `mood()` (`hungry`/`intrigued`/`neutral`), `refresh()` (→ `scales_changed`), `to_json()` | – |
| `SurvivorSystem` (M2, zaślepka Chóru) | `Run.survivors` | `on_survivor(m, v)` (do Chóru, gdy `choir_count < survivors.choir_slots_start`), `choir_slots()`, `next_payment_s()`, `survivors_total`, `to_json()`; co `survivors.choir_every_s` → `Run.earn(&"souls", choir_income × choir_count, &"choir")` | nie |

Kolejność ticku (M2): `Hourglass` → `effects` → `chute` (postęp wyceny → fala) → `machines` (cykle; koniec cyklu → `resolve`) → `survivors` (Chór) → `streak` (wygaszanie) → `demon` → `tutorial` → `life`. Start życia: `start_life` → … → `life_started` → `Hourglass.announce()` → `Run.start_floor()` (Maszyna startowa `machine_built {free: true}`, `wave_fell {start: true}`, `victim_arrived` ×2) → `life.after_life_started()`.

Węzły sceny (nie autoloady): `Main` (`scripts/main/main.gd`: po `life_settled` startuje nowe życie – M1; F1–F4 = akcje `debug_*` przez `decide`, tylko build debug), `GameLoop` (`scripts/main/game_loop.gd`), `ScreenRouter` (`scripts/main/screen_router.gd`: `register(id, path)`, `show(id, args) -> Node`, `back() -> bool`, `current()`, `depth()`, `PAUSING_SCREENS`, `static instances_created`).

### GameAPI – sygnatury

| Metoda | Działanie |
| --- | --- |
| `start_life(opts := {}) -> Dictionary` | `opts`: `seed` (brak = z zegara), `character` (`condemned`), `circle` (1), `overrides` {ścieżka: wartość}. Trwające życie kończy powodem `restarted`. `Rng.set_seed(seed)` → `Hourglass.reset()` → `Run.start()` (dymki demona przechodzą tylko po `sand_out`) → `effects.apply_life_start()` → `life.on_life_start()` → `life_started` → `Hourglass.announce()` → `life.after_life_started()`. Zwraca `{ok, life, seed}`. |
| `end_life(reason := &"sand_out") -> Dictionary` | `Run.is_alive = false` → `life_ended` → rozliczenie (`Meta.lives_played += 1`, `totals`, `Save.save_meta()`) → `life_settled(summary)`. Zwraca summary (pusty słownik, gdy nie było życia). |
| `advance(ticks: int)` | Tylko build debug albo `sim_mode`. `Run.tick()` ×n, przerywa po końcu życia; `max_ticks > 0` → koniec powodem `max_ticks`. |
| `available_actions() -> Array[Dictionary]` | wszystkie akcje (także wyłączone) w pełnym kształcie (§2). |
| `decide(action: Dictionary) -> Dictionary` | `action = {id, params}` → `{ok: bool, reason: String, result: Dictionary}` (D45). Akcja spoza listy albo `enabled = false` → `{ok: false, reason: "not_available", result: {why_disabled}}`. |
| `snapshot() -> Dictionary` | `{run, meta, actions}` – tylko typy JSON (§4). |

Powody końca życia (`reason`): `sand_out` (M1, `LifeSystem`), `end_life_action` (akcja `debug_end_life`), `max_ticks` (strażnik symulacji), `restarted` (nowe życie przy trwającym), `test`.

---

### Liczby tylko dla UI – `balance.json → ui` (M2, Q-035)

Logika ich nie czyta; UI (Grafik/Animator) bierze je przez `DB.balance.get_value("ui.<klucz>")`, żeby w skryptach UI nie było liczb: `ui.hourglass_shake_s` (0,5 – drganie HUD w alarmie, było `SHAKE_S` w `hourglass_hud.gd`), `ui.hit_shake_px` (1 – wstrząs `Camera2D` na `hit_frame`), `ui.hit_stop_s` (0,08 – hit-stop tylko wizualny), `ui.loot_pop_s` (1 – `LootPop`). Pozostałe liczby UI z M2 w sekcjach systemów: `machines.place_walk_s` (1 – ofiara idzie do Maszyny), `machines.idle_pulse_after_s` (15), `floor.*` (siatka px), `chute.rings` (4), `chute.ring_prices` [40, 80, 160, 320] (ceny mocowań `RING n` = poziomy Tłumu, D28; logika ich nie używa do M7). Wszystkie ROBOCZE.

---

## 2. Akcje `GameAPI.decide`

Kształt każdej akcji z `available_actions()` (stały od M0):

```
{id: StringName, kind: StringName, params: Dictionary, cost: Dictionary, enabled: bool, why_disabled: StringName, label_key: String}
```

`decide` szuka na liście akcji o tym samym `id`, której **każdy klucz `params`** z listy zgadza się z podanym; nadmiarowe klucze są ignorowane. Każda próba → zdarzenie `action` (także odrzucona, z `ok: false`).

| id | kind | params | koszt | enabled / `why_disabled` | Zdarzenia | Kamień |
| --- | --- | --- | --- | --- | --- | --- |
| `noop` | `wait` (M0: `debug`) | – | – | życie trwa / `no_life` | `action` | M0 |
| `dismiss_speech` | `ui` | – | – | jest dymek demona / `no_speech`, `no_life` | `action`, `demon_speech_ended {reason: dismissed}`, `demon_speech` (następny) | M1 |
| `debug_add_sand` | `debug` | `s` = `balance.json → debug.sand_step_s` (60) | – | życie trwa i (build debug albo `sim_mode`) / `no_life`, `debug_only` | `action`, `sand_added {source: debug}`, `sand_changed` | M1 |
| `debug_remove_sand` | `debug` | `s` (jw.) | – | jw. | `action`, `sand_removed {source: debug}` (floor 0), ew. `sand_out` | M1 |
| `debug_pause` | `debug` | – | – | jw. | `action`, `pause_changed` (przełącza powód `debug`) | M1 |
| `debug_end_life` (M0: `end_life`) | `debug` | – | – | jw. | `action`, `life_ended {reason: end_life_action}`, `life_settled` | M1 |

| `open_build` | `screen` | `machine?: String` (podgląd – opcjonalny, nie jest na liście) | – | brak otwartego ekranu / `screen_open` | `action`, `screen_opened {id: build, machine}`, `pause_changed` (powód `build`) | M2 |
| `close_screen` | `screen` | – | – | jest otwarty ekran / `no_screen` | `action`, `screen_closed {id}`, `pause_changed` | M2 |
| `build_machine` | `build` | `machine: String` (id `MachineDef`; jedna akcja na każdą odblokowaną definicję – M2: tier I) | `{sand_s, blood?, souls?, scrap?, crystal_any?}` (po statach `build_sand_mult`, `build_cost_mult_<rodzina>`) | `locked`, `no_slots`, `no_place`, `no_scrap`, `no_blood`, `no_souls`, `no_sand` (w tej kolejności) | `action`, `sand_removed {source: build}`, `currency_changed` (gdy waluty/Złom), `machine_built` | M2 |
| `dismantle` | `build` | `machine: int` (id instancji) | – | instancja nie pracuje / `busy` (stan `occupied`/`active`) | `action`, `machine_dismantled`, `currency_changed {source: dismantle}` (gdy zwrot > 0) | M2 |
| `place_victim` | `place` | `victim: int`, `machine: int` | – | **tylko pary legalne** (ofiara przy pierścieniu × Maszyna `idle` z miejscem) – zawsze `enabled` | `action`, `victim_placed`, `victim_arrived` (z rynny, gdy była pełna), `machine_state_changed` (occupied, active), `machine_cycle_started` | M2 |

**Pole `preview` (M2, opcjonalne – nie jest częścią dopasowania `decide`):** UI i boty nie liczą łupu same. `build_machine.preview = {family, tier, slot_size, work_time_s}`; `dismantle.preview = {refund_scrap}`; `place_victim.preview = {family, blood?, souls?, nothing: bool, sin_match: bool, p_survive?: float}` – `blood`/`souls` to łup tej ofiary w tej Maszynie **teraz** (z bieżącą Passą, Grzechem, ×2 Próby; Wyrok tylko `blood`, Pokuta tylko `souls`), `nothing = true` = ofiara jednej waluty w złej Maszynie (`NOTHING HERE`, `+0 ⊘`), `sin_match` → `SIN MATCH +50%` / `+20`, `p_survive` = szansa przeżycia w Próbie 0–1 (ta sama liczba co w rzucie – F9).

**Ekran Budowy (M2):** pauzę robi akcja (`open_build` → `Hourglass.push_pause(&"build")`, `close_screen` → `pop_pause`), więc `ScreenRouter.PAUSING_SCREENS` **nie** może zawierać `build` (podwójna pauza). UI: przycisk/zakładka → `decide(open_build)`, słucha `screen_opened` → `ScreenRouter.show(&"build", {machine})`; `BUILD` → `decide(build_machine)` → `decide(close_screen)`; Esc → `decide(close_screen)`. Boty `build_machine` wołają bez ekranu (`BotBase.legal()` pomija `kind: screen`, chyba że `allow_screens`).

`kind`: `wait`, `ui`, `debug`, `screen`, `build`, `place` (M2). **Akcje `kind: debug` są pomijane przez `BotBase.legal()`** (Q-019b); runner `--allow-debug` je odsłania. Klucze `label_key`: `ACTION_NOOP`, `ACTION_DISMISS_SPEECH`, `ACTION_DEBUG_ADD_SAND`, `ACTION_DEBUG_REMOVE_SAND`, `ACTION_DEBUG_PAUSE`, `ACTION_DEBUG_END_LIFE`; M2: `ACTION_OPEN_BUILD`, `ACTION_CLOSE_SCREEN`, `ACTION_BUILD_MACHINE`, `ACTION_DISMANTLE`, `ACTION_PLACE_VICTIM` (`locale/strings.csv`). Teksty powodów `why_disabled` (M2): `WHY_NO_SAND`, `WHY_NO_SCRAP`, `WHY_NO_BLOOD`, `WHY_NO_SOULS`, `WHY_NO_SLOTS`, `WHY_NO_PLACE`, `WHY_LOCKED`, `WHY_BUSY` (= `"WHY_" + why_disabled.to_upper()`). Docelowe nazwy akcji: `SLOWNIK.md` §10.

---

## 3. Zdarzenia `EventBus`

Każdy sygnał ma **jeden argument** `payload: Dictionary` (tylko typy JSON). Emisja wyłącznie `EventBus.emit(&"nazwa", {...})`; słuchacz: `EventBus.nazwa.connect(func(p: Dictionary): …)`. Zdarzenie bez zadeklarowanego sygnału: jedno `push_warning` na nazwę, linia w dzienniku i tak powstaje.

| Zdarzenie | Payload | Kiedy | Kto słucha | Kamień |
| --- | --- | --- | --- | --- |
| `life_started` | `life: int`, `seed: int`, `character: String`, `circle: int`, `tick_seconds: float`, `start_sand_s: float` (M1) | `GameAPI.start_life` po ustawieniu piasku startowego | UI (Piwnica), `TutorialSystem` (`FIRST_SAND`), Analityk | M0 |
| `life_ended` | `life: int`, `reason: String`, `ticks: int`, `life_time_s: float` (M1, bez pauz) | `GameAPI.end_life`, przed rozliczeniem | UI, `TutorialSystem` (`FIRST_DEATH` przy `sand_out`), Analityk | M0 |
| `life_settled` | summary: `life`, `seed`, `character`, `circle`, `ticks`, `seconds: float`, `reason`, `life_time_s: float` (M1), `scars_gained: int` (M0: 0); M2: `kills`, `spared`, `blood_total`, `souls_total`, `machines_built` (bez startowej), `streak_max`, `survivors`, `trophies`, `scales` | po rozliczeniu i zapisie Meta | UI (M1: `Main` startuje nowe życie; M3 podsumowanie), runner, Analityk | M0 |
| `tick_1s` | `t: int` (tick) | co `ticks_per_second()` ticków, tylko gdy `EventBus.verbose` (runner `--verbose`) | Analityk | M0 |
| `settings_changed` | `key: String`, `value` | `Settings.set_value` | UI (tryb krwi, ruch) | M0 |
| `action` | `id: String`, `params: Dictionary`, `ok: bool`, `reason: String` (tylko przy `ok: false`: `why_disabled` albo `unlisted`) | każda próba `GameAPI.decide`, przed wykonaniem | Analityk | M0 |
| `sand_changed` | `sand_s: float`, `sand_ticks: int`, `reason: String` (`flow` – co `1/tick_display_hz` = 0,25 s płynącego piasku i przy 0; `life_start`; albo źródło `add/remove_sand`) | Klepsydra | HUD (timer `m:ss` = `Hourglass.format_mmss`), Analityk | M1 |
| `sand_rate_changed` | `rate: float` | start życia, zmiana mnożnika lub statu `sand_rate_mult` | HUD (`1.0 S/S`) | M1 |
| `sand_added` | `ticks: int`, `amount_s: float`, `source: String`, `sand_s: float` | `Hourglass.add_sand` (źródła: `kill`, `debug`, `card:<id>`…) | HUD (`+1`), Analityk (`sand_added_by_source`) | M1 |
| `sand_removed` | `ticks: int` (faktycznie zabrane), `amount_s`, `requested_s`, `source`, `sand_s` | `Hourglass.remove_sand` | HUD, Analityk | M1 |
| `sand_out` | `life_time_s: float` | piasek doszedł do 0 (raz; ponownie po dodaniu) | `LifeSystem` (koniec życia w tym ticku, po pauzie), Analityk | M1 |
| `sand_stopped` | `ticks: int`, `remaining_s: float`, `fresh: bool` | `Hourglass.stop_for_ticks` (Zatrzymana Klepsydra – nie pauza) | HUD (żeton, M8) | M1 |
| `sand_resumed` | `sand_s: float` | koniec zatrzymania | HUD | M1 |
| `pause_changed` | `paused: bool`, `reason: String` (powód, który zmienił stan; `reset` przy starcie życia), `reasons: [String]` | pauza włączona/wyłączona (nie przy każdym push) | HUD (`TIME PAUSED`), Analityk (`pause_total_s`) | M1 |
| `alarm_started` | `sand_s`, `threshold_s` | piasek < `alarm_threshold_s` | HUD (rama, żarówki, `LAST GRAINS`, `LAST CHANCE`), `TutorialSystem` (`FIRST_ALARM`), Analityk | M1 |
| `alarm_ended` | `sand_s`, `threshold_s` | piasek > próg + `alarm_hysteresis_s` | HUD | M1 |
| `kill_bonus_capped` | `given_s`, `cap_s` | `Hourglass.kill_bonus()` przy wyczerpanym limicie 15 s / 60 s | HUD (`+0 · CAP`), Analityk | M1 (używane od M2) |
| `effect_added` | `source`, `stat`, `op` (`add`/`mult`/`layer`), `value`, `duration_s` (0 = do końca życia), `stat_value` | `EffectSystem.add_mod` / `apply_effect` | HUD (`EffectChip`, M8), Analityk | M1 |
| `effect_removed` | `source`, `stat`, `op`, `reason` (`expired`/`removed`), `stat_value` | wygaśnięcie albo `remove_source` | HUD, Analityk | M1 |
| `tutorial_shown` | `flag: String`, `key: String` | `TutorialSystem.trigger` (raz na grę) | Analityk | M1 |
| `demon_speech` | `kind` (`tutorial`/`dialog`/`offer`), `key` (`tr(key).format(args)`), `args: Dictionary`, `ttl_s`, `queued: int`, `carried: bool` (M2, Q-034b: `true` = dymek przeniesiony z poprzedniego życia, już raz pokazany – metryki dymków liczą tylko `false`) | dymek pojawia się na dolnym pasku | UI (`DemonSpeech`), Animator (wsunięcie awatara) | M1 |
| `demon_speech_ended` | `kind`, `key`, `reason` (`expired`/`dismissed`/`preempted`/`carried` – M2: koniec życia `sand_out`, dymek przechodzi na następne) | dymek znika | UI | M1 |
| `machine_built` | `machine: int` (id instancji), `def`, `family`, `tier`, `cells: [int]`, `free: bool` (Maszyna startowa), `cost: {sand_s, …}` (pusty przy `free`), `slots_used`, `slots_total` | budowa (`build_machine`, start życia) | UI (posadzka, `SLOTS`), `TutorialSystem` (`FIRST_BUILD` przy `free: false`), Analityk (`machines_built`, `machine_buy_share`) | M2 |
| `machine_dismantled` | `machine`, `def`, `refund_scrap`, `cells`, `crystal_lost` (M4), `slots_used`, `slots_total` | `dismantle` | UI, Analityk | M2 |
| `machine_state_changed` | `machine`, `def`, `state` (`idle`/`occupied`/`active`/`cooldown`), `prev` | każda zmiana stanu | UI (`machine_view`: animacja `work`, pasek), Analityk (`idle_share`) | M2 |
| `machine_cycle_started` | `machine`, `def`, `family`, `victims: [int]`, `work_s`, `placed_by` (`player`; M6 `helper`) | ofiara weszła, licznik ruszył | UI (pasek cyklu `work_s`), `TutorialSystem` (`FIRST_PLACE`), Animator (start `work`) | M2 |
| `machine_cycle_finished` | `machine`, `def`, `family`, `outcomes: [payload victim_died/victim_spared]` | koniec cyklu (po `resolve`), przed przerwą | UI (`+N` nad Maszyną – `LootPop`), Animator (**klatka wyniku = `hit_frame`**, wstrząs przy `died`) | M2 |
| `machine_idle_long` | `machine`, `def`, `idle_s` | Maszyna `idle` ≥ `machines.idle_pulse_after_s` (15 s), raz na okres bezczynności | UI (`IdlePulse`), Analityk | M2 |
| `victim_arrived` | `victim: int`, `ring: int`, `id`, `weight`, `sin`, `look`, `blood`, `souls`, `only` (`""`/`blood`/`souls`), `rare`, `special`, `marked`, `source` | ofiara stanęła przy pierścieniu (z fali albo z rynny) | UI (`damned`, plakietka `20 ⊘`), `TutorialSystem` (`FIRST_WAVE`), Analityk (`weight_distribution`) | M2 |
| `victim_placed` | `victim`, `machine`, `def`, `family`, `ring`, `weight`, `sin`, `blood`, `souls` (wycena przy wejściu), `waited_s`, `sin_match`, `placed_by` | `place_victim` | UI (ofiara idzie `machines.place_walk_s` – tylko wizualnie), Analityk (`victims_processed`, `rare_idle_s`) | M2 |
| `victim_died` | `victim`, `machine`, `def`, `family`, `tier`, `weight`, `sin`, `look`, `outcome: died`, `blood` (wypłacone), `value_blood` (wycena), `trophy: bool`, `streak_level` (przed podniesieniem), `sin_match`, `trial: bool`, `kill_bonus_s` (dodany piasek; 0 = limit), `reason` (`""` / `wrong_currency`) | zabójstwo (Wyrok, przegrana Próba) | UI (`BloodStain`, rozbryzg, `+N`/`+0 ⊘`), Analityk (`blood_per_min`, `wrong_currency_count`, rodzina) | M2 |
| `victim_spared` | `victim`, `machine`, `def`, `family`, `tier`, `weight`, `sin`, `look`, `outcome: spared`, `souls`, `value_souls`, `survivor: bool`, `sin_match`, `trial`, `reason` | ocalenie (Pokuta, wygrana Próba) | UI (`+N`), Analityk | M2 |
| `trial_resolved` | `machine`, `def`, `victim`, `weight`, `sin`, `p_survive` (0–1, = `preview.p_survive`), `survived`, `sin_match` | rzut Próby (`Rng` `trials`), przed `victim_died`/`victim_spared` | UI, `TutorialSystem` (`FIRST_TRIAL_RESULT`), Analityk (`trial_survive_rate` vs średnie `p_survive`) | M2 |
| `trophy_dropped` | `machine`, `victim`, `kind` (`common`), `pending` | Trofeum z zabójstwa (M2: tylko licznik `Run.trophies_pending`; taca – M7) | UI (`+1 TROPHY`) | M2 |
| `survivor_appeared` | `machine`, `def`, `victim`, `weight`, `to` (`choir` / `none` – Chór pełny), `choir_count`, `choir_slots` | Ocalony (M2: zaślepka – od razu do Chóru) | UI (`SURVIVOR → CHOIR`), Analityk | M2 |
| `wave_fell` | `n`, `victims: [int]`, `start: bool` (ofiary startowe), `rings_free` | fala spadła do rynny (przed `victim_arrived`) | UI (`FALLING +2`), Analityk | M2 |
| `chute_full` | `gutter`, `rings` | po fali/zsunięciu rynna niepusta (raz na stan) | UI (`CHUTE FULL`, nogi w rynnie), `TutorialSystem` (`FULL_FLOOR`) | M2 |
| `chute_drained` | `waited_s` (czas z pełną posadzką) | rynna opróżniona | UI, Analityk (`chute_full_s` = Σ `waited_s`) | M2 |
| `victims_revalued` | `progress_mult`, `step` | krok postępu życia (×1,25 co 5 min) – wyceny przy pierścieniach i w rynnie przeliczone | UI (plakietki, `VALUE ×1.25`) | M2 |
| `streak_changed` | `level`, `prev`, `mult` (1 + 0,05 × level), `reason` (`kill`/`expired`/`reset`) | zmiana stopnia Passy (zabójstwo ze złą walutą, `reason: wrong_currency` w `victim_died`, Passy nie rusza – brak zdarzenia; decyzja autora 02.11.2026) | HUD (`STREAK ×1.10`), `TutorialSystem` (`FIRST_STREAK` przy `level` 3), Analityk (`streak_max`) | M2 |
| `currency_changed` | `currency` (`blood`/`souls`/`scrap`), `delta` (+/−), `total`, `source` (`machine`, `choir`, `build`, `dismantle`…), `machine?` | każdy przychód (`Run.earn`) i wydatek (`Run.spend`) | HUD (kafle walut), `TutorialSystem` (`FIRST_LOOT` przy `source: machine`), Analityk | M2 |
| `scales_changed` | `scales` (`bloody`/`soulful`/`even`), `prev`, `mood` (`hungry`/`intrigued`/`neutral`), `blood_share` | zmiana stanu Wagi po zarobku | HUD (Waga, tablica – nastrój) | M2 |
| `screen_opened` | `id` (`build`), `machine` (podgląd albo `""`) | `open_build` | UI (`ScreenRouter.show`) | M2 |
| `screen_closed` | `id` | `close_screen` | UI (`ScreenRouter.back`) | M2 |

Linia dziennika (JSONL): `{"t": tick, "sand": sand_ticks, "life": n, "seed": s, "e": nazwa, "p": payload}` – klucze sortowane, jedna linia na zdarzenie. Szczegóły: `symulacja.md` §3.

---

## 4. Snapshot (`GameAPI.snapshot()`)

### 4.1 `run` (`Run.snapshot()`)

| Pole | Typ | Opis |
| --- | --- | --- |
| `tick` | int | ticki od startu życia |
| `seconds` | float | `tick × tick_seconds` |
| `sand_ticks` | int | piasek w tickach |
| `seed` | int | seed życia (`Rng.master_seed()`) |
| `life` | int | numer życia (`Meta.lives_played + 1` przy starcie) |
| `is_alive` | bool | |
| `character` | String | `condemned` (M11 postacie) |
| `circle` | int | Krąg (M9) |
| `end_reason` | String | pusty, gdy życie trwa |
| `life_time_s` | float | czas życia bez pauz (M1) |
| `sand_s` | float | piasek w sekundach (M1) |
| `rate` | float | tempo s/s (M1) |
| `alarm` | bool | alarm (< 30 s) (M1) |
| `paused` | bool | stos pauz niepusty (M1) |
| `pause_reasons` | [String] | posortowane (M1) |
| `stopped_s` | float | pozostałe zatrzymanie piasku (M1) |
| `kill_bonus_given_s` | float | dodatek z zabójstw w bieżącym oknie 60 s (M1) |
| `blood`, `souls`, `scrap`, `slots_total`, `slots_used`, `keys`, `kills`, `spared` | int | zasoby (M2: `scrap` start = stat `scrap_start` 0, `slots_total` = stat `slots_start` 4) |
| `blood_total`, `souls_total` | int | zarobione w życiu (M2; Waga) |
| `choir_count`, `trophies_pending` | int | zaślepki M2 (Chór M6, taca M7) |
| `screen` | String | otwarty ekran decyzji (`build`) albo `""` (M2) |
| `floor` | `{cols, rows, free, cells: [{index, x, y, machine}]}` | siatka 15 miejsc: px lewego górnego rogu (`floor.origin_px` [400, 340] + kolumna × 160, rząd × 180), `machine` = id instancji albo −1 (M2) |
| `machines` | `[{id, def, family, tier, cells, state, victims: [victim], work_total_s, work_left_s, progress (0–1), cooldown_left_s, idle_s, idle_long, pull, crystal, cycles, last_loot {blood, souls}, free, p_survive? (Próba)}]` | Maszyny na posadzce (M2): `pull` = `idle` i ofiary czekają (`PULL!`), `idle_long` = puls po 15 s |
| `chute` | `{rings: [victim | null], gutter: [victim], gutter_count, full, wave_left_s, wave_interval_s, wave_size, waves, progress_mult}` | Zsyp (M2): pierścienie od lewej, rynna, licznik fali (`NEXT WAVE 0:15`; stoi przy `full`) |
| victim (w `rings`, `gutter`, `machines.victims`) | `{id, weight, sin, look, blood, souls, only, rare, special, marked, source}` | ofiara: Ciężar, grzech (zawsze widoczny – D17), wygląd `plain/mask/sack`, wycena bieżąca; `only` ≠ `""` → plakietka `20 ⊘` |
| `streak` | `{level, mult, bonus, left_s, max}` | Passa (M2) – `STREAK ×{mult}` |
| `profile` | `{counts {kill, spare, gamble, …}, blood_share, scales, mood}` | Waga i nastrój (M2) |
| `choir` | `{choir_count, choir_slots, next_payment_s, income, survivors_total}` | Chór-zaślepka (M2) – `CHOIR +5/20s ×n` |
| `crystals` | {id: int} | (M1: pusty) |
| `speech` | {kind, key, args, left_s} | bieżący dymek demona albo `{}` (M1) |
| `effects` | [{stat, op, value, source, remaining_s}] | aktywne modyfikatory (M1) |

### 4.2 `meta` (`Meta.to_dict()`)

`schema` (1), `scars`, `lives_played`, `perks_owned: [String]`, `perks_paid: {id: int}`, `characters_unlocked: [String]` (start `["condemned"]`), `character_goals: {}`, `machines_known: [String]`, `tutorial_flags: {id: bool}`, `circle_unlocked` (1), `totals: {kills, spared, survivors, lives, time_s}`. `load_from_dict(to_dict())` daje identyczny słownik (także przez JSON).

### 4.3 `actions`

`available_actions()` z `id`, `kind`, `why_disabled` jako `String`.

---

## 5. Zapis (`user://save.json`, format 1)

`{"version": 1, "meta": Meta.to_dict(), "rng": Rng.state(), "settings_hash": int}`. Migracja: v0 (sama Meta bez `version`) → owinięta w `meta`. Plik z nowszej wersji: nie wczytywany i nie nadpisywany (`read_only`). Uszkodzony: kopia `save.json.bad`, świeża Meta. Zapis: po `life_settled` i przy zamknięciu okna; `Save.enabled = false` w symulacji i testach. Życie w toku – M12 (D29). Ustawienia osobno: `user://settings.cfg`, sekcja `[settings]`.

---

## 6. Dziennik zmian

| Data | Kamień | Zmiana |
| --- | --- | --- |
| 02.11.2026 | M2 | Systemy `FloorSystem`, `VictimSystem`, `ChuteSystem`, `MachineSystem`, `ResolveSystem`, `StreakSystem`, `RunProfile`, `SurvivorSystem` (zaślepka Chóru); `Run.start_floor/earn/spend/screen`; akcje `open_build`, `close_screen`, `build_machine`, `dismantle`, `place_victim` (+ pole `preview`); 22 zdarzenia (§3); snapshot: `floor`, `machines`, `chute`, `streak`, `profile`, `choir`, `screen`, sumy zarobku; strumień `Rng` `loot`; `demon_speech.carried` + `demon_speech_ended.reason: carried` (Q-034b); summary życia + `kills`, `spared`, `blood_total`, `souls_total`, `machines_built`, `streak_max`, `survivors`, `trophies`, `scales`; runner `clamped` (Q-034a); `BotBase.allow_screens`, `legal_of`, `state()`; `balance.json → ui` (Q-035). |
| 31.10.2026 | M1 | `Hourglass` pełny, systemy `EffectSystem`/`StatLayer`, `DemonSystem`, `TutorialSystem`, `LifeSystem`; akcje `dismiss_speech`, `debug_add_sand`, `debug_remove_sand`, `debug_pause`, `debug_end_life` (zastępuje `end_life`), `noop` → `kind: wait`; 16 zdarzeń (§3); snapshot `run` + pola Klepsydry, zasobów, `speech`, `effects`; `DB.tutorial`, `DB.try_override_def`; `life_*` z `life_time_s`; boty pomijają `kind: debug`. |
| 31.10.2026 | M0 | Pierwsza wersja: autoloady, akcje `noop`/`end_life`, zdarzenia `life_started`, `life_ended`, `life_settled`, `tick_1s`, `settings_changed`, `action`, snapshot `run`/`meta`/`actions`, format zapisu 1. |
