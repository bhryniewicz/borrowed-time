# API · Kontrakt logiki gry (EventBus, GameAPI, snapshot)

**Stan na:** 31.10.2026 · **Kamień:** M0 (zaimplementowane: M0) · **Kanon:** `../DECYZJE.md` F11, F12, D45, D50, D51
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
| 4 | `DB` | `db.gd` | `balance: Balance`, `defs`, `stats: Array`, `effects: Array`, `reload()`, `reset_overrides()`, `scan(folder, category)`, `get_def(category, id)`, `all(category)`, `machine(id)`, `machines_by_family(f)`, `override_def("kategoria/id", field, value) -> bool`, `def_overrides()`, `validate() -> Array[String]` |
| – | `Balance` (klasa, `DB.balance`) | `scripts/resources/balance.gd` | `get_value(path, default)`, `has_value(path)`, `override(path, value)`, `overrides: Dictionary`, `tick_seconds`, `s_to_ticks(s) -> int` (najbliższy, połówki w górę), `ticks_to_s(t)`, `ticks_per_second()`, `_validate()`, `static from_json(path)`, `static from_dict(d)`, `static parse_cli_value(text)` |
| 5 | `Settings` | `settings.gd` | pola: `blood_mode` (`full`/`reduced`, D51), `reduce_motion`, `screen_shake`, `volume_master/music/sfx`, `locale` (`en`), `fullscreen`, `scale_mode` (`fractional`/`integer`, D27), `debug_log`; `load_settings()`, `save_settings()`, `set_value(key, v) -> bool` (→ `settings_changed`), `apply()`, `to_dict()`, `reset()`, `persist: bool` |
| 6 | `Meta` | `meta.gd` | pola z §4.2; `to_dict()`, `load_from_dict(d)`, `load_from_file(path) -> bool`, `reset()`, `SCHEMA_VERSION = 1` |
| 7 | `Run` | `run.gd` | pola z §4.1; `start(opts)`, `tick()`, `seconds()`, `snapshot()`, `systems: Array` |
| 8 | `Hourglass` | `hourglass.gd` (stub M0) | `push_pause(reason)`, `pop_pause(reason)`, `is_paused()`, `pause_reasons()`, `reset()`, `tick()`, `sand_s()` (M0: 0) |
| 9 | `Save` | `save.gd` | `enabled`, `path`, `save_meta() -> bool`, `load_meta() -> bool`, `static migrate(d, from_version)`, `has_save()`, `delete_save()`, `to_dict()`, `read_only`, `last_error`, `FORMAT_VERSION = 1` |
| 10 | `GameAPI` | `game_api.gd` | `start_life(opts)`, `end_life(reason)`, `advance(ticks)`, `available_actions()`, `decide(action)`, `snapshot()`, `max_ticks`, `sim_mode`, `last_summary` |

Węzły sceny (nie autoloady): `GameLoop` (`scripts/main/game_loop.gd`), `ScreenRouter` (`scripts/main/screen_router.gd`: `register(id, path)`, `show(id, args) -> Node`, `back() -> bool`, `current()`, `depth()`, `PAUSING_SCREENS`, `static instances_created`).

### GameAPI – sygnatury

| Metoda | Działanie |
| --- | --- |
| `start_life(opts := {}) -> Dictionary` | `opts`: `seed` (brak = z zegara), `character` (`condemned`), `circle` (1), `overrides` {ścieżka: wartość}. Trwające życie kończy powodem `restarted`. `Rng.set_seed(seed)` → `Hourglass.reset()` → `Run.start()` → `life_started`. Zwraca `{ok, life, seed}`. |
| `end_life(reason := &"sand_out") -> Dictionary` | `Run.is_alive = false` → `life_ended` → rozliczenie (`Meta.lives_played += 1`, `totals`, `Save.save_meta()`) → `life_settled(summary)`. Zwraca summary (pusty słownik, gdy nie było życia). |
| `advance(ticks: int)` | Tylko build debug albo `sim_mode`. `Run.tick()` ×n, przerywa po końcu życia; `max_ticks > 0` → koniec powodem `max_ticks`. |
| `available_actions() -> Array[Dictionary]` | wszystkie akcje (także wyłączone) w pełnym kształcie (§2). |
| `decide(action: Dictionary) -> Dictionary` | `action = {id, params}` → `{ok: bool, reason: String, result: Dictionary}` (D45). Akcja spoza listy albo `enabled = false` → `{ok: false, reason: "not_available", result: {why_disabled}}`. |
| `snapshot() -> Dictionary` | `{run, meta, actions}` – tylko typy JSON (§4). |

Powody końca życia (`reason`): `sand_out` (M1), `end_life_action` (akcja debug), `max_ticks` (strażnik symulacji), `restarted` (nowe życie przy trwającym), `test`.

---

## 2. Akcje `GameAPI.decide`

Kształt każdej akcji z `available_actions()` (stały od M0):

```
{id: StringName, kind: StringName, params: Dictionary, cost: Dictionary, enabled: bool, why_disabled: StringName, label_key: String}
```

`decide` szuka na liście akcji o tym samym `id`, której **każdy klucz `params`** z listy zgadza się z podanym; nadmiarowe klucze są ignorowane. Każda próba → zdarzenie `action` (także odrzucona, z `ok: false`).

| id | kind | params | koszt | enabled / `why_disabled` | Zdarzenia | Kamień |
| --- | --- | --- | --- | --- | --- | --- |
| `noop` | `debug` | – | – | życie trwa / `no_life` | `action` | M0 |
| `end_life` | `debug` | – | – | życie trwa / `no_life` | `action`, `life_ended`, `life_settled` | M0 |

Klucze `label_key`: `ACTION_NOOP`, `ACTION_END_LIFE` (`locale/strings.csv`). Docelowe nazwy akcji: `SLOWNIK.md` §10.

---

## 3. Zdarzenia `EventBus`

Każdy sygnał ma **jeden argument** `payload: Dictionary` (tylko typy JSON). Emisja wyłącznie `EventBus.emit(&"nazwa", {...})`; słuchacz: `EventBus.nazwa.connect(func(p: Dictionary): …)`. Zdarzenie bez zadeklarowanego sygnału: jedno `push_warning` na nazwę, linia w dzienniku i tak powstaje.

| Zdarzenie | Payload | Kiedy | Kto słucha | Kamień |
| --- | --- | --- | --- | --- |
| `life_started` | `life: int`, `seed: int`, `character: String`, `circle: int`, `tick_seconds: float` | `GameAPI.start_life` po `Run.start` | UI (Piwnica), Analityk | M0 |
| `life_ended` | `life: int`, `reason: String`, `ticks: int` | `GameAPI.end_life`, przed rozliczeniem | UI, Analityk | M0 |
| `life_settled` | summary: `life`, `seed`, `character`, `circle`, `ticks`, `seconds: float`, `reason`, `scars_gained: int` (M0: 0) | po rozliczeniu i zapisie Meta | UI (podsumowanie życia, M3), runner, Analityk | M0 |
| `tick_1s` | `t: int` (tick) | co `ticks_per_second()` ticków, tylko gdy `EventBus.verbose` (runner `--verbose`) | Analityk | M0 |
| `settings_changed` | `key: String`, `value` | `Settings.set_value` | UI (tryb krwi, ruch) | M0 |
| `action` | `id: String`, `params: Dictionary`, `ok: bool`, `reason: String` (tylko przy `ok: false`: `why_disabled` albo `unlisted`) | każda próba `GameAPI.decide`, przed wykonaniem | Analityk | M0 |

Linia dziennika (JSONL): `{"t": tick, "sand": sand_ticks, "life": n, "seed": s, "e": nazwa, "p": payload}` – klucze sortowane, jedna linia na zdarzenie. Szczegóły: `symulacja.md` §3.

---

## 4. Snapshot (`GameAPI.snapshot()`)

### 4.1 `run` (`Run.snapshot()`)

| Pole | Typ | Opis |
| --- | --- | --- |
| `tick` | int | ticki od startu życia |
| `seconds` | float | `tick × tick_seconds` |
| `sand_ticks` | int | piasek w tickach (M0: 0; M1 Klepsydra) |
| `seed` | int | seed życia (`Rng.master_seed()`) |
| `life` | int | numer życia (`Meta.lives_played + 1` przy starcie) |
| `is_alive` | bool | |
| `character` | String | `condemned` (M11 postacie) |
| `circle` | int | Krąg (M9) |
| `end_reason` | String | pusty, gdy życie trwa |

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
| 31.10.2026 | M0 | Pierwsza wersja: autoloady, akcje `noop`/`end_life`, zdarzenia `life_started`, `life_ended`, `life_settled`, `tick_1s`, `settings_changed`, `action`, snapshot `run`/`meta`/`actions`, format zapisu 1. |
