---
name: implementacja-godot
description: "Architektura i konwencje kodu GDScript „Borrowed Time” w Godocie 4.7 – autoloady (Rng, Events, Meta, Run, Hourglass, Save, Settings), klasy danych Resource (.tres) z _validate(), rejestr DB, Balance i warstwa modyfikatorów, CardEffect, systemy z PLAN, pauzy przez stos powodów, zapis user://save.json, testy GUT 9.7, pułapki składni Godota 3. Używaj przy każdym pisaniu lub poprawianiu kodu logiki gry."
---

# Implementacja w Godocie 4

Źródło architektury: `docs/PLAN_IMPLEMENTACJI.md` §1. Ten skill to skrót + konwencje.

## Struktura

```
scripts/autoload/   Rng, Events, Meta, Run, Hourglass, Save, Settings (+ DB od M2); pal.gd = class_name Pal (NIE autoload – kolizja nazw)
scripts/resources/  klasy danych: TrapDef, SchematicDef, PartDef, SinDef, VictimDef, FateCardDef, CardEffect (+ effects/), EnvelopeDef, PerkDef, HelperDef, Balance
scripts/systems/    TrapSystem, VictimSystem, ResolveSystem, ConversionSystem, HelperSystem, EnvelopeSystem, GambleSystem, DemonSystem, LifeSystem, AutomationSystem, db.gd
scripts/ui/         Grafik (UI czyta stan, woła intencje)
data/               .tres – instancje klas danych (D-005); żadnego JSON
tests/unit/         GUT: test_*.gd, extends GutTest; tests/fixtures/ dane testowe; tests/scenes/ sceny testowe
```

Autoloady w `project.godot` (kolejność): Rng, Events, Meta, Run, Hourglass, Save, Settings. Nowy autoload (np. `DB`) dopisuje Mechanik w sekcji `[autoload]` – jedyna dozwolona zmiana `project.godot` poza Reżyserem; zgłoś ją w raporcie.

## Klasy danych

```gdscript
class_name TrapDef
extends Resource

enum Kind { VERDICT, TRIAL, ROULETTE }

@export var id: StringName
@export var name_key: String            # klucz w localization/strings.csv
@export var kind: Kind = Kind.VERDICT
@export var sprite_idle: Texture2D
@export var sprite_used: Texture2D
@export_range(1, 50) var base_durability: int = 5     # ROBOCZE
@export_range(0.0, 60.0) var operate_time: float = 2.0  # ROBOCZE
@export_range(0.0, 1.0) var base_survival: float = 0.0  # tylko Próba, ROBOCZE

func _validate() -> PackedStringArray:
	var out := PackedStringArray()
	if kind == Kind.TRIAL and base_survival <= 0.0:
		out.append("Próba bez base_survival")
	return out
```

- `id` snake_case, unikalne w klasie; pola tekstów kończą się na `_key` – harness sprawdza je w `strings.csv`.
- `_validate()` – reguły klasy; wpis „UWAGA: …” = ostrzeżenie. Harness uruchamia to dla każdego pliku w `data/`.
- Wartości robocze: komentarz `# ROBOCZE` przy polu w skrypcie klasy.
- Pliki `.tres` tworzysz tekstowo (format 3) albo skryptem `@tool`; po dodaniu klasy `godot --headless --import`, żeby odświeżyć cache klas.
- `DB` (`scripts/systems/db.gd`) ładuje `data/<folder>/` przez `DirAccess` przy starcie: `DB.trap(&"pendulum")`, `DB.all(&"traps")`. Uwaga na eksport: w buildzie pliki mają `.remap` – ładuj przez `ResourceLoader` z nazwą bez `.remap`.

## Balance i modyfikatory

- `Balance` (`scripts/resources/balance.gd`, instancja `data/balance.tres`) = rejestr statów: każde pole `@export_range(min, max)`. Opis w `docs/mechaniki/STATY.md`.
- Wartość efektywna: `(baza + Σ add) × Π mult`, przycięta do zakresu z `@export_range`. Rekomendowane API (finalizujesz w M1/M5 i opisujesz w `API.md`): `Run.stat(&"sand_rate") -> float`, modyfikatory ze źródłem `Run.add_modifier(source: StringName, stat: StringName, add := 0.0, mult := 1.0, duration := 0.0)`, `Run.remove_source(source)`.
- Perki (`PerkDef.modifiers: Dictionary` stat → {add, mult}) nakładane na starcie życia; nigdy nie zapisujesz zmian do `balance.tres`.
- Nieznany stat = `push_error` + wartość bazowa 0; test to łapie.

## Efekty kart

- `CardEffect` (bazowa, `extends Resource`) z `func apply(run: Node) -> void`; podklasy w `scripts/resources/effects/` (`AddSand`, `AddParts`, `UnlockSchematic`, `SummonVictim`, `SandSpeedMult`, `NextTrialForceKill`, `UnlockKey`…).
- Karta ma `effect: CardEffect` jako sub_resource w `.tres`.
- Nowy efekt: klasa + test `tests/unit/test_effect_<snake>.gd` + wiersz w `docs/mechaniki/EFEKTY.md` (`implemented`) + zamknięcie prośby w `KOLEJKA.md`.

## Klepsydra i pauza

- Piasek: `Hourglass.sand: float` (sekundy). `_process(delta)` odejmuje `delta × Run.stat(&"sand_rate") × mnożniki czasowe`, gdy stos pauz pusty.
- Pauza: `Hourglass.push_pause(reason: StringName)` / `pop_pause(reason)` – stos powodów (CLAUDE.md). Każde okno-nakładka (Build/Trial/Envelope) pauzuje przez to API.
- Zmiany piasku tylko metodami (np. `Hourglass.add_sand(amount, reason)`, `spend_sand(amount, reason) -> bool`) – emitują `Events.sand_changed`.
- Alarm: przejście poniżej `alarm_threshold` → `Events.alarm_started` raz; powyżej → `alarm_ended`.
- Koniec życia: `sand <= 0` → `Events.life_ended`.
- Debug F1/F2/F3 (M1) tylko w buildach debug (`OS.is_debug_build()`).

## Losowość

- Tylko `Rng` (`roll(p)`, `pick_weighted(weights)`, `randf()`…). Seed w zapisie → powtarzalne testy.
- Rozkłady z wag w danych, nie z `if` w kodzie.

## Zapis

- `Save` → `user://save.json`: `{"version": N, "meta": {...}, "rng_seed": ..., "run": {...}?}`. Migracja przy zmianie wersji.
- Zapis Meta po każdej śmierci i przy wyjściu (M5). Wczytanie nie daje darmowego piasku.
- Ustawienia osobno: `Settings` → `user://settings.cfg`.

## Konwencje GDScript

- Godot 4, typowanie statyczne wszędzie: `var sand: float = 0.0`, `func spend_sand(amount: float, reason: StringName) -> bool:`.
- `class_name` dla klas danych i systemów; pliki `snake_case.gd`, klasy `PascalCase`, sygnały w czasie przeszłym/zdarzeniowym (`victim_died`, `alarm_started`).
- `@export`, `@onready`, `await`, `signal.emit(...)`, `signal.connect(callable)`, `&"name"`.
- Nie używaj składni Godota 3: `export var`, `onready var`, `yield`, `connect("sig", self, "method")`, `emit_signal("x")`, `tool`. Harness to wyłapie.
- Dzielenie całkowite → `floori(a / 60.0)` albo `@warning_ignore("integer_division")`; zero ostrzeżeń w konsoli to AC każdego kamienia.
- Identyfikatory według `docs/SLOWNIK.md`. Teksty dla gracza tylko `tr("KLUCZ")`.
- Bez liczb balansu w kodzie. Dopuszczalne: 0, 1, -1, indeksy, stałe techniczne.
- UI → logika: sygnały w górę, wywołania metod-intencji w dół; logika nigdy nie sięga do węzłów UI.

## Testy GUT (9.7.1 w `addons/gut`)

- `tests/unit/test_*.gd`, `extends GutTest`. Uruchomienie: `python3 tools/harness/run_godot_tests.py` (albo harness `testy`).
- Godot 4.7: doubles zwracają wartości domyślne typu zamiast `null` – pamiętaj w asercjach.
- Minimum dla systemu: ścieżka szczęśliwa, przypadki brzegowe ze specyfikacji, determinizm z seedem. Testy rozkładów: 10 000 prób, tolerancja z PLAN (±1%).
- Autoloady są dostępne w testach; resetuj stan w `before_each()` (np. `Hourglass` stos pauz, `Run` modyfikatory).

```gdscript
extends GutTest

func before_each() -> void:
	Run.reset_life()

func test_pause_stops_drain() -> void:
	Hourglass.sand = 10.0
	Hourglass.push_pause(&"test")
	Hourglass._process(5.0)
	assert_eq(Hourglass.sand, 10.0)
	Hourglass.pop_pause(&"test")
	Hourglass._process(1.0)
	assert_lt(Hourglass.sand, 10.0)

func test_trial_chance_matches_rolls() -> void:
	Rng.set_seed(42)
	var hits := 0
	for i in 10000:
		if Rng.roll(0.55):
			hits += 1
	assert_almost_eq(hits / 10000.0, 0.55, 0.01)
```

## Dokumentacja API

Po każdej zmianie publicznych sygnałów/metod zaktualizuj `docs/mechaniki/API.md` (tabela: nazwa, parametry, opis, status). To jedyne miejsce, z którego Grafik bierze nazwy do UI.
