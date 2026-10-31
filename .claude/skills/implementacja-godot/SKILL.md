---
name: implementacja-godot
description: "Architektura i konwencje kodu GDScript „Borrowed Time” w Godocie 4 – autoloady (Pal, Rng, EventBus, DB, Settings, Meta, Run, Hourglass, Save, GameAPI), systemy RefCounted w stałym ticku, GameAPI.decide/available_actions/snapshot/advance, EventBus.emit + dziennik JSONL, Rng ze strumieniami, DB + Balance z balance.json i nadpisaniami, klasy Resource z _validate(), Meta.to_dict/load_from_dict, headless runner, zakazane wywołania, testy GUT, pułapki składni Godota 3. Używaj przy każdym pisaniu lub poprawianiu kodu logiki gry."
---

# Implementacja w Godocie 4

Źródło: `docs/kamienie_milowe/00_przeglad.md` §3–5 (architektura, 8 wymagań, konwencje) i plik bieżącego kamienia (`M0_szkielet_projektu.md` ma sygnatury wszystkich autoloadów). Ten skill to skrót. Kanon mechanik: `docs/DECYZJE.md`.

## Struktura (Twoje foldery)

```
scripts/autoload/  rng.gd event_bus.gd db.gd settings.gd meta.gd run.gd hourglass.gd save.gd game_api.gd
                   (pal.gd – generowany tools/sync_palette.py, nie edytujesz)
scripts/resources/ *_def.gd (klasy Resource), balance.gd
scripts/systems/   *_system.gd (class_name XSystem extends RefCounted, bez węzłów)
scripts/sim/       headless_runner.gd, bot_base.gd, bot_random.gd, event_log.gd
scenes/game/       minimalne sceny testowe bez grafiki
data/              balance.json, stats.json, effects_catalog.json, machines/ crystals/ parts/ sins/ victims/ helpers/ rooms/ characters/ (.tres)
tests/             run.gd, unit/, stats/ (10 000 rzutów), sim/ (headless), fixtures/
locale/strings.csv key,en,pl
```

Kolejność autoloadów: `Pal, Rng, EventBus, DB, Settings, Meta, Run, Hourglass, Save, GameAPI`. Autoload bez `class_name` (kolizja nazw).

## Stały krok czasu

- `TICK = DB.balance.tick_seconds` (`balance.json → time.tick_seconds`, 0.05 = 20 ticków/s).
- Gra: `GameLoop` (węzeł w `main.tscn`) akumuluje `delta`, woła `Run.tick()` w `while acc >= TICK`, max 10 ticków na klatkę. Headless: `GameAPI.advance(n)` woła `Run.tick()` n razy.
- System: `func tick(ticks: int = 1) -> void`. Czas w `int` tickach; konwersja tylko `DB.balance.s_to_ticks(s)` / `ticks_to_s(t)`. System nie zna `delta`, `Time`, `OS`, węzłów.
- `Run.tick()` woła systemy w kolejności z przeglądu §3.3: `Hourglass → Years → Chute → Machine → Resolve → Survivor → Helper → Backroom → Counter → Envelope → Schematic → Demon → Tutorial → Life`. Systemu z przyszłego kamienia po prostu nie ma na liście.
- Pauza (stos niepusty) zatrzymuje piasek, timery Maszyn, fal, efektów na czas itd. – każdy system sprawdza `Hourglass.is_paused()` albo dostaje ticki „płynące”. „Zatrzymanie piasku” z karty (`stop_for_ticks`) to **nie** pauza.

## Zakazane wywołania

| Gdzie | Zakaz | Dlaczego |
| --- | --- | --- |
| `scripts/systems/`, autoloady poza `save.gd`/`settings.gd`/`db.gd` | `get_node`, `get_tree`, `$`, `await`, `Timer`, `Tween`, `_process`, `Time.`, `OS.get_ticks` | logika bez ekranu, stały krok (wym. 1, 2) |
| wszędzie poza `rng.gd` | `randi()`, `randf()`, `randi_range()` globalne, `Array.shuffle()`, `Array.pick_random()`, `RandomNumberGenerator.new()` | powtarzalność (wym. 3); boty mają własny RNG w `scripts/sim/` |
| `scripts/ui/` (pilnujesz kontraktu) | wywołania systemów, zapis `Run.x = …` | UI tylko czyta i woła `GameAPI.decide()` (wym. 4) |
| `scripts/systems/` | literały balansu (liczby ≥ 2 poza `const` technicznymi) | F11; harness `gd` ostrzega |

Wyjątek: `await` w `headless_runner.gd` (runner to nie system). Harness `gd` grepuje te wzorce.

## Rng – strumienie

```gdscript
Rng.set_seed(seed)                              # tworzy strumienie z hash(str(seed) + name)
Rng.roll(&"trials", p) -> bool
Rng.randf(&"victims") / Rng.randi_range(&"victims", a, b)
Rng.pick_weighted(&"envelopes", items, weights) -> Variant
Rng.shuffle(&"offers", arr)
Rng.state() -> Dictionary / Rng.restore(state)  # zapis i powtórka
```
Strumienie (`STREAM_NAMES`): `victims`, `trials`, `alembic`, `envelopes`, `marked`, `offers`, `shackles`, `upgrade` (+ nowe dopisujesz do stałej i `API.md`). Losowanie w jednym systemie nie przesuwa innego strumienia. Rozkłady z wag w danych, nie z `if`.

## EventBus i dziennik

```gdscript
EventBus.emit(&"victim_died", {"victim": v.id, "machine": m.id, "family": &"verdict", "blood": 15})
```
- `emit(name, payload)` emituje sygnał o tej nazwie (sygnał zadeklarowany w `event_bus.gd`; brak → `push_warning` w debug, bez crasha) i dopisuje linię JSONL `{"t": tick, "sand": …, "life": n, "e": name, "p": payload}`, gdy dziennik włączony (`--log-events=path.jsonl` / `EventBus.enable_log(path)`).
- Nazwy w czasie przeszłym, `snake_case`, z `SLOWNIK.md` §9. Payload: tylko typy JSON (id jako `String`/`StringName`, liczby, bool) – żadnych obiektów.
- Payload ma wystarczyć Analitykowi do metryk z sekcji „Co sprawdza Analityk” pliku mechaniki (rodzina, tier, Ciężar, grzech, waluta, źródło).
- Słuchacze w systemach łączą się w `_init()` (`EventBus.victim_died.connect(_on_victim_died)`); żadnych własnych globalnych sygnałów poza `EventBus`.
- Każde nowe zdarzenie → wiersz w `docs/mechaniki/API.md` „Zdarzenia” (nazwa → payload → kiedy → kto słucha).

## GameAPI – jedyne wejście decyzji

```gdscript
GameAPI.start_life(opts := {}) -> Dictionary   # seed, character, circle, overrides
GameAPI.end_life(reason := &"sand_out")        # → life_ended → _settle() → life_settled(summary)
GameAPI.advance(ticks: int)                    # tylko headless/debug
GameAPI.available_actions() -> Array[Dictionary]
GameAPI.decide(action: Dictionary) -> Dictionary   # {ok, reason, result}
GameAPI.snapshot() -> Dictionary               # {run, meta, actions} – stan dla botów
```
- Akcja zawsze ma pełny kształt: `{id: StringName, kind: StringName, params: Dictionary, cost: Dictionary, enabled: bool, why_disabled: StringName, label_key: String}`.
- `decide` sprawdza, czy `id` + `params` są na liście i `enabled`, inaczej `{ok: false, reason: "not_available"}`; loguje `action`; dispatch `match action.id` do metody systemu.
- Nowa decyzja gracza = nowa akcja (nazwy z `SLOWNIK.md` §10: `place_victim`, `buy_machine`, `survivor_choice`, `use_key`…) + wiersz w `API.md` „Akcje” (id → params → koszt → zdarzenia).
- Pomocnicy, samouczek, oferta demona i boty wołają te same akcje co UI.

## DB, Balance, nadpisania

- `DB.balance: Balance` – `Balance.from_json("res://data/balance.json")`; `get_value("hourglass.start_sand", default)`, `override(path, value)` (tylko pamięć), `s_to_ticks`, `ticks_to_s`, cache `tick_seconds`.
- `DB.scan(folder, category)` ładuje `.tres` przez `DirAccess` **po posortowanych nazwach** (determinizm); w eksporcie pomija `.remap` i ładuje `ResourceLoader.load` z nazwą bez sufiksu.
- `DB.get_def(&"machines", &"sand_cage")`, `DB.all(&"machines")`, wygodne `DB.machine(id)`, `DB.machines_by_family(f)`; `DB.stats`, `DB.effects` – z `stats.json` i `effects_catalog.json`.
- `DB.override_def("machines/sand_cage", "work_time_s", 4)` – zmienia załadowaną instancję w pamięci, stosowane po `scan()`. **Pliki nigdy nie są zapisywane** (test: hash pliku bez zmian).
- `DB.validate() -> Array[String]` woła `_validate()` każdej definicji + reguły przekrojowe (suma udziałów Ciężarów = 100%, każdy efekt ma status, każdy klucz tekstu w `strings.csv`). Harness: `tools/harness/validate_data.gd`.
- Staty efektywne (perki, karty, Kajdany, postać) czytasz przez `EffectSystem`/`StatLayer`, nie z `balance.json` wprost – szczegóły w skillu `katalog-efektow`.

## Klasy Resource

```gdscript
class_name MachineDef
extends Resource

@export var id: StringName                         # sand_cage (w logach machine.sand_cage)
@export var name_key: String                       # MACHINE_SAND_CAGE_NAME
@export_enum("verdict", "penance", "trial") var family: String = "verdict"
@export_range(1, 3) var tier: int = 1
@export_range(1, 4) var slot_size: int = 1
@export var cost: Dictionary = {}                  # {sand, blood, souls, scrap} – ROBOCZE
@export_range(0.0, 60.0) var work_time_s: float = 3.0   # ROBOCZE
@export_range(0, 1) var crystal_slots: int = 0

func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if tier == 1 and crystal_slots > 0:
		out.append("tier I bez slotu kryształu (mechaniki/04 §2.4)")
	if tier == 1 and cost.get("scrap", 0) > 0:
		out.append("tier I nie kosztuje Złomu (D14)")
	return out
```
- Lista klas i pól minimum: przegląd §3.4 i `SLOWNIK.md` §8; pełne pola w kamieniu, który klasę wprowadza.
- `id` `snake_case`, unikalne w kategorii; pola tekstu kończą się `_key`. Wpis `_validate()` z prefiksem `UWAGA:` = ostrzeżenie.
- `.tres` tekstowo (format 3) albo skryptem `@tool`; po nowej klasie `godot --headless --import` (cache klas).
- Tekstury nie wprost: pole `art_id: StringName` → `data/assets.json` (Grafik).

## Run, Meta, Save, Settings

- `Run` – stan bieżącego życia (typowane pola + słowniki), `start(opts)` zeruje, `tick()`, `snapshot()` (kopia bez systemów, typy JSON). Zasoby tylko metodami (`Hourglass.add_sand(amount, reason)`, `spend_sand(amount, reason) -> bool`, `Run.earn_blood(n, source)`…), każda emituje zdarzenie.
- `Meta` – stan trwały; `to_dict()` i `load_from_dict(d)` symetryczne (test round-trip), `SCHEMA_VERSION`, `reset()`.
- `Save` – `user://save.json` `{"version", "meta", "rng"}`, `migrate(dict, from)`; zapis przy `life_settled`, wyjściu, co 60 s gry; `Save.enabled = false` przy `--sim`. Zapis życia w toku – M12 (D29).
- `Settings` – `user://settings.cfg` (`blood_mode`, `reduce_motion`, głośności, `locale`…), zmiana → `EventBus.emit(&"settings_changed", …)`. Systemy nie czytają `blood_mode` – to sprawa komponentów UI.

## Headless runner

```
godot --headless --path . -s scripts/sim/headless_runner.gd -- --sim --seed=42 --lives=3 --bot=random \
  --log-events=out.jsonl --override=hourglass.start_sand=200 --overrides=f.json --meta=profile.json \
  --character=condemned --circle=1 [--max-ticks=24000] [--verbose]
```
`extends SceneTree`; nie ładuje `main.tscn`; `call_deferred` / `await process_frame` raz (autoloady gotowe po pierwszej klatce); pętla `start_life → advance(20) + bot.step() → life_settled`; na koniec JSON na stdout i `quit(0)`. Bot (`BotBase`) ma własny `RandomNumberGenerator` z seedem z argumentów – nie rusza `Rng` gry. Format i boty: `docs/mechaniki/symulacja.md`.

## Konwencje GDScript

- Typowanie statyczne wszędzie; pliki `snake_case.gd`, klasy `PascalCase`, `&"string_name"` dla id i nazw zdarzeń.
- Nazwy wyłącznie z `docs/SLOWNIK.md`; sekcja 11 (np. `trap`, `nest`, `durability`, `conversion`, `roulette`, `mechanism`, `queue_size`) jest zakazana.
- Teksty gracza tylko `tr("KEY")` (`locale/strings.csv`, `key,en,pl`).
- Dzielenie całkowite: `floori(a / 60.0)` albo `@warning_ignore("integer_division")` – zero ostrzeżeń w konsoli.
- Zaokrąglenia walut do wielokrotności 5 (F8) w jednym miejscu (helper), nie rozsiane po systemach.

### Pułapki składni Godota 3 (harness `gd` je łapie)

| Godot 3 (źle) | Godot 4 (dobrze) |
| --- | --- |
| `export var x` | `@export var x` |
| `onready var n = $N` | `@onready var n := $N` (tylko UI) |
| `yield(obj, "sig")` | `await obj.sig` (nie w systemach) |
| `connect("sig", self, "_m")` | `sig.connect(_m)` |
| `emit_signal("x", a)` | `x.emit(a)`; globalnie `EventBus.emit(&"x", {...})` |
| `tool` | `@tool` |
| `rand_range(a, b)`, `randomize()` | `Rng.randf(&"stream")…` |
| `PoolStringArray`, `KinematicBody2D` | `PackedStringArray`, `CharacterBody2D` |

## Testy GUT

- `godot --headless -s tests/run.gd` (wszystko), harness `testy`. `tests/unit/test_*.gd`, `extends GutTest`.
- Każdy system: ścieżka szczęśliwa, brzegi z pliku mechaniki, determinizm z seedem. Każda akcja: `decide` z `enabled=false` → `not_available`.
- `tests/stats/`: 10 000 prób, tolerancja z kamienia (np. wagi 70/20/10 → ±1,5 pp; szansa Próby = liczba w UI).
- `tests/sim/`: życie bez instancjonowania scen, ten sam seed → identyczny JSONL, `advance(100)` = 10× `advance(10)`, `--max-ticks`.
- Reset w `before_each()`: `Rng.set_seed(…)`, `GameAPI.start_life({seed: …})` albo `Run.start(...)`, stos pauz, `EventBus.disable_log()`.
- GUT na Godocie 4.x: doubles zwracają wartości domyślne typu zamiast `null`.

```gdscript
extends GutTest

func before_each() -> void:
	GameAPI.start_life({"seed": 7})

func test_pause_stops_drain() -> void:
	var s := Hourglass.sand_s()
	Hourglass.push_pause(&"build")
	GameAPI.advance(100)
	assert_eq(Hourglass.sand_s(), s)
	Hourglass.pop_pause(&"build")
	GameAPI.advance(20)
	assert_lt(Hourglass.sand_s(), s)

func test_trial_roll_matches_shown_chance() -> void:
	Rng.set_seed(42)
	var hits := 0
	for i in 10000:
		if Rng.roll(&"trials", 0.5):
			hits += 1
	assert_almost_eq(hits / 10000.0, 0.5, 0.01)
```

## Dokumentacja

`docs/mechaniki/API.md` (sekcje: Autoloady, Akcje, Zdarzenia, Snapshot) aktualizujesz w tym samym kroku co kod. Z niego korzystają Grafik (UI), Analityk (boty, metryki) i samouczek. Architektura i tick: `docs/mechaniki/ARCHITEKTURA.md`; symulacja: `docs/mechaniki/symulacja.md` (oba od M0).
