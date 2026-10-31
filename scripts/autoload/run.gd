# Stan biezacego zycia + instancje systemow (RefCounted) wolane w stalej kolejnosci z tick().
# Czas tylko w tickach (TICK = DB.balance.tick_seconds). Zadnych wezlow, _process, Timer, Time (wym. 1, 2).
# Kolejnosc ticku: Hourglass -> Years -> Chute -> Machine -> Resolve -> Survivor -> Helper -> Backroom
#   -> Counter -> Envelope -> Schematic -> Demon -> Tutorial -> Life (docs/mechaniki/ARCHITEKTURA.md §Tick).
#   M0: tylko Hourglass (stub).
# Zmiany stanu tylko przez GameAPI i systemy. Specyfikacja: docs/mechaniki/API.md §Run.
extends Node

var tick_count: int = 0
## Piasek w tickach (M1 – Hourglass); w M0 zawsze 0.
var sand_ticks: int = 0
var run_seed: int = 0
## Numer zycia (Meta.lives_played + 1 w chwili startu).
var life_index: int = 0
var is_alive: bool = false
var character: StringName = Meta.DEFAULT_CHARACTER
var circle: int = 1
## Powod konca zycia (pusty, gdy trwa).
var end_reason: StringName = &""
## Systemy RefCounted z metoda tick(ticks: int); kolejnosc listy = kolejnosc ticku.
var systems: Array = []


## Zeruje stan zycia. opts: seed, life_index, character, circle.
func start(opts: Dictionary = {}) -> void:
	tick_count = 0
	sand_ticks = 0
	run_seed = int(opts.get("seed", 0))
	life_index = int(opts.get("life_index", Meta.lives_played + 1))
	character = StringName(str(opts.get("character", Meta.DEFAULT_CHARACTER)))
	circle = maxi(1, int(opts.get("circle", 1)))
	end_reason = &""
	systems = []
	is_alive = true


## Jeden krok staly. Pauza (Hourglass) zatrzymuje systemy od M1; licznik ticku plynie zawsze.
func tick() -> void:
	if not is_alive:
		return
	tick_count += 1
	Hourglass.tick()
	for s: Variant in systems:
		(s as RefCounted).call(&"tick", 1)
	if EventBus.verbose and tick_count % DB.balance.ticks_per_second() == 0:
		EventBus.emit(&"tick_1s", {"t": tick_count})


func seconds() -> float:
	return DB.balance.ticks_to_s(tick_count)


## Kopia stanu bez systemow, tylko typy JSON.
func snapshot() -> Dictionary:
	return {
		"tick": tick_count,
		"seconds": seconds(),
		"sand_ticks": sand_ticks,
		"seed": run_seed,
		"life": life_index,
		"is_alive": is_alive,
		"character": String(character),
		"circle": circle,
		"end_reason": String(end_reason),
	}
