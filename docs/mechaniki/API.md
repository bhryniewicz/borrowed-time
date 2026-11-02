# API · Kontrakt logiki gry (EventBus, GameAPI, snapshot)

**Stan na:** 31.10.2026 · **Kamień:** M0–M1 (zaimplementowane: M0, M1) · **Kanon:** `../DECYZJE.md` F11, F12, D45, D50, D51
**Właściciel:** Mechanik. Każde nowe zdarzenie, akcja, pole `snapshot()` albo metoda autoloadu trafia tutaj **w tym samym kroku** co kod.
**Czytają:** Grafik (UI tylko czyta stan i woła `GameAPI.decide()`), Analityk (boty, metryki z dziennika), samouczek, Recenzent.
Architektura i kolejność ticku: `ARCHITEKTURA.md`. Tryb headless i format dziennika: `symulacja.md`.

---

## 1. Autoloady (kolejność w `project.godot`)

| # | Autoload | Plik | Publiczne API (M0) |
| --- | --- | --- | --- |
| 1 | `Pal` | `scripts/autoload/pal.gd` (generowany, Grafik) | stałe 17 tokenów, `FAMILY_FRAME`, `RARITY_FRAME`, `CRYSTAL`, `BRANCH` |
| 2 | `Rng` | `rng.gd` | `STREAM_NAMES`, `set_seed(seed)`, `master_seed()`, `random_seed()`, `stream(name)`, `roll(name, p) -> bool`, `randf(name)`, `randi_range(name, a, b)`, `pick_weighted(name, items, weights) -> Variant`, `shuffle(name, arr)`, `state() -> Dictionary`, `restore(d)` |
| 3 | `EventBus` | `event_bus.gd` | `emit(name, payload := {})`, `enable_log(path) -> bool`, `disable_log()`, `flush()`, `is_logging()`, `log_path()`, `verbose: bool`; sygnały z §3 |
| 4 | `DB` | `db.gd` | `balance: Balance`, `defs`, `stats: Array`, `effects: Array`, `tutorial: Array` (M1, `data/tutorial.json`), `reload()`, `reset_overrides()`, `scan(folder, category)`, `get_def(category, id)`, `all(category)`, `machine(id)`, `machines_by_family(f)`, `override_def("kategoria/id", field, value) -> bool`, `try_override_def(path, field, value) -> String` (M1, ścisłe: "" = OK, inaczej błąd – Q-019a), `def_overrides()`, `validate() -> Array[String]` (M1: + `stats.json` `default` = `balance.json` z pola `balance`, `tutorial.json`) |
| – | `Balance` (klasa, `DB.balance`) | `scripts/resources/balance.gd` | `get_value(path, default)`, `has_value(path)`, `override(path, value)`, `overrides: Dictionary`, `tick_seconds`, `s_to_ticks(s) -> int` (najbliższy, połówki w górę), `ticks_to_s(t)`, `ticks_per_second()`, `_validate()`, `static from_json(path)`, `static from_dict(d)`, `static parse_cli_value(text)` |
| 5 | `Settings` | `settings.gd` | pola: `blood_mode` (`full`/`reduced`, D51), `reduce_motion`, `screen_shake`, `volume_master/music/sfx`, `locale` (`en`), `fullscreen`, `scale_mode` (`fractional`/`integer`, D27), `debug_log`; `load_settings()`, `save_settings()`, `set_value(key, v) -> bool` (→ `settings_changed`), `apply()`, `to_dict()`, `reset()`, `persist: bool` |
| 6 | `Meta` | `meta.gd` | pola z §4.2; `to_dict()`, `load_from_dict(d)`, `load_from_file(path) -> bool`, `reset()`, `SCHEMA_VERSION = 1` |
| 7 | `Run` | `run.gd` | pola z §4.1; `start(opts)` (buduje systemy; `opts.demon_carry`), `tick()`, `seconds()`, `snapshot()`, `dispose_systems()`, `systems: Array`, `effects: EffectSystem`, `demon: DemonSystem`, `tutorial: TutorialSystem`, `life: LifeSystem` |
| 8 | `Hourglass` | `hourglass.gd` (M1) | `sand_ticks` (odczyt `Run.sand_ticks`), `alarm: bool`, `PAUSE_REASONS`, `SOURCE_CURSE`, `CURSE_SOURCES`; `reset()`, `start_life(ticks)`, `announce()`, `tick()`; pauza: `push_pause(reason)`, `pop_pause(reason)` (licznik per powód), `is_paused()`, `is_paused_by(reason)`, `pause_reasons()` (posortowane); tempo: `rate()`, `push_rate_mult(id, m)`, `pop_rate_mult(id)`; zatrzymanie: `stop_for_ticks(n)`, `stopped_ticks()`, `is_stopped()`, `years_flowing()` (D54, dla M9); piasek: `sand_s()`, `add_sand(ticks, source)`, `remove_sand(ticks, source, floor_ticks := 0) -> int`, `kill_bonus() -> float`, `kill_bonus_given_s()`, `is_out()`; `format_mmss(ticks)` (sekundy w górę), `static format_seconds(s)`, `snapshot()`. Reguły: `mechaniki/01` §5 |
| 9 | `Save` | `save.gd` | `enabled`, `path`, `save_meta() -> bool`, `load_meta() -> bool`, `static migrate(d, from_version)`, `has_save()`, `delete_save()`, `to_dict()`, `read_only`, `last_error`, `FORMAT_VERSION = 1` |
| 10 | `GameAPI` | `game_api.gd` | `start_life(opts)`, `end_life(reason)`, `advance(ticks)`, `available_actions()`, `decide(action)`, `snapshot()`, `max_ticks`, `sim_mode`, `last_summary` |

### Systemy (`scripts/systems/`, `RefCounted`, instancje w `Run` na jedno życie)

Każdy system: `tick(ticks := 1)`, `runs_in_pause() -> bool`, `dispose()` (odłączenie od `EventBus`).

| Klasa | Instancja | API | W pauzie |
| --- | --- | --- | --- |
| `StatLayer` | `Run.effects.layer` | `defs`, `mods`, `base_overrides`, `base(id)` (nadpisanie > `balance.json` z pola `balance` > `default`), `value(id)` = `clamp((base + Σ add) × (1 + Σ (mult − 1)) × Π layer, min, max)` (D43), `OPS = [add, mult, layer]` | – |
| `EffectSystem` | `Run.effects` | `stat(id) -> float`, `has_stat(id)`, `static base_value(id)`, `add_mod(stat, op, value, source, duration_ticks := 0) -> bool` (to samo źródło + stat + op odświeża – E6), `remove_source(source) -> int`, `remove_all(prefix) -> int`, `apply_effect(effect, source) -> bool` (typy `implemented` z katalogu; inne – jedno ostrzeżenie na typ), `apply_life_start()` (M3), `mods_json()`. Zegar efektów na czas: `Run.life_time_ticks` (stoi w pauzie, płynie przy zatrzymaniu) | nie |
| `DemonSystem` | `Run.demon` | `say(kind, key, ttl_s := -1, args := {}, action := {})`, `dismiss() -> bool`, `current`, `queue`, `current_json()`, `mood()`, `carry_over()`, `clear()`; `KIND_DIALOG/TUTORIAL/OFFER` | tak (oferta stoi) |
| `TutorialSystem` | `Run.tutorial` | `trigger(flag) -> bool`, `is_seen(flag)`, `skip_all()`, `pending` | tak |
| `LifeSystem` | `Run.life` | `on_life_start()`, `after_life_started()`, `before_death() -> bool` (hak M3/M9), `tick()` → `GameAPI.end_life(&"sand_out")` | nie |

Kolejność ticku (M1): `Hourglass` → `effects` → `demon` → `tutorial` → `life`.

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

`kind`: `wait`, `ui`, `debug` (+ docelowo rodzaje decyzji). **Akcje `kind: debug` są pomijane przez `BotBase.legal()`** (Q-019b); runner `--allow-debug` je odsłania. Klucze `label_key`: `ACTION_NOOP`, `ACTION_DISMISS_SPEECH`, `ACTION_DEBUG_ADD_SAND`, `ACTION_DEBUG_REMOVE_SAND`, `ACTION_DEBUG_PAUSE`, `ACTION_DEBUG_END_LIFE` (`locale/strings.csv`). Docelowe nazwy akcji: `SLOWNIK.md` §10.

---

## 3. Zdarzenia `EventBus`

Każdy sygnał ma **jeden argument** `payload: Dictionary` (tylko typy JSON). Emisja wyłącznie `EventBus.emit(&"nazwa", {...})`; słuchacz: `EventBus.nazwa.connect(func(p: Dictionary): …)`. Zdarzenie bez zadeklarowanego sygnału: jedno `push_warning` na nazwę, linia w dzienniku i tak powstaje.

| Zdarzenie | Payload | Kiedy | Kto słucha | Kamień |
| --- | --- | --- | --- | --- |
| `life_started` | `life: int`, `seed: int`, `character: String`, `circle: int`, `tick_seconds: float`, `start_sand_s: float` (M1) | `GameAPI.start_life` po ustawieniu piasku startowego | UI (Piwnica), `TutorialSystem` (`FIRST_SAND`), Analityk | M0 |
| `life_ended` | `life: int`, `reason: String`, `ticks: int`, `life_time_s: float` (M1, bez pauz) | `GameAPI.end_life`, przed rozliczeniem | UI, `TutorialSystem` (`FIRST_DEATH` przy `sand_out`), Analityk | M0 |
| `life_settled` | summary: `life`, `seed`, `character`, `circle`, `ticks`, `seconds: float`, `reason`, `life_time_s: float` (M1), `scars_gained: int` (M0: 0) | po rozliczeniu i zapisie Meta | UI (M1: `Main` startuje nowe życie; M3 podsumowanie), runner, Analityk | M0 |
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
| `demon_speech` | `kind` (`tutorial`/`dialog`/`offer`), `key` (`tr(key).format(args)`), `args: Dictionary`, `ttl_s`, `queued: int` | dymek pojawia się na dolnym pasku | UI (`DemonSpeech`), Animator (wsunięcie awatara) | M1 |
| `demon_speech_ended` | `kind`, `key`, `reason` (`expired`/`dismissed`/`preempted`) | dymek znika | UI | M1 |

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
| `blood`, `souls`, `scrap`, `slots_total`, `slots_used`, `keys`, `kills`, `spared` | int | zasoby (M1: 0) |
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
| 31.10.2026 | M1 | `Hourglass` pełny, systemy `EffectSystem`/`StatLayer`, `DemonSystem`, `TutorialSystem`, `LifeSystem`; akcje `dismiss_speech`, `debug_add_sand`, `debug_remove_sand`, `debug_pause`, `debug_end_life` (zastępuje `end_life`), `noop` → `kind: wait`; 16 zdarzeń (§3); snapshot `run` + pola Klepsydry, zasobów, `speech`, `effects`; `DB.tutorial`, `DB.try_override_def`; `life_*` z `life_time_s`; boty pomijają `kind: debug`. |
| 31.10.2026 | M0 | Pierwsza wersja: autoloady, akcje `noop`/`end_life`, zdarzenia `life_started`, `life_ended`, `life_settled`, `tick_1s`, `settings_changed`, `action`, snapshot `run`/`meta`/`actions`, format zapisu 1. |
