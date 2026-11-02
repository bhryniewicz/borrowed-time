# Stan biezacego zycia + instancje systemow (RefCounted) wolane w stalej kolejnosci z tick().
# Czas tylko w tickach (TICK = DB.balance.tick_seconds). Zadnych wezlow, _process, Timer, Time (wym. 1, 2).
# Kolejnosc ticku: Hourglass -> Years -> Chute -> Machine -> Resolve -> Survivor -> Helper -> Backroom
#   -> Counter -> Envelope -> Schematic -> Demon -> Tutorial -> Life (docs/mechaniki/ARCHITEKTURA.md §Tick).
#   M1: Hourglass (osobno, pierwszy) -> effects -> demon -> tutorial -> life.
#   Pauza (Hourglass.is_paused()) zatrzymuje systemy z runs_in_pause() == false; Demon i Tutorial tickuja dalej
#   (dymki znikaja, samouczek nie czeka). tick_count plynie zawsze, life_time_ticks tylko poza pauza.
# Zmiany stanu tylko przez GameAPI i systemy. Specyfikacja: docs/mechaniki/API.md §Run.
extends Node

var tick_count: int = 0
## Piasek w tickach – zmienia tylko Hourglass (add_sand/remove_sand/tick).
var sand_ticks: int = 0
## Czas zycia bez pauz (plynie tez przy Zatrzymanej Klepsydrze) – fale, wycena, efekty na czas.
var life_time_ticks: int = 0
var run_seed: int = 0
## Numer zycia (Meta.lives_played + 1 w chwili startu).
var life_index: int = 0
var is_alive: bool = false
var character: StringName = Meta.DEFAULT_CHARACTER
var circle: int = 1
## Powod konca zycia (pusty, gdy trwa).
var end_reason: StringName = &""
## Zasoby zycia (M1: zera; rosna od M2+).
var blood: int = 0
var souls: int = 0
var scrap: int = 0
var slots_total: int = 0
var slots_used: int = 0
var crystals: Dictionary = {}
var keys: int = 0
var kills: int = 0
var spared: int = 0
## Systemy RefCounted z metoda tick(ticks: int); kolejnosc listy = kolejnosc ticku.
var systems: Array = []
var effects: EffectSystem = null
var demon: DemonSystem = null
var tutorial: TutorialSystem = null
var life: LifeSystem = null


## Zeruje stan zycia i buduje systemy. opts: seed, life_index, character, circle, demon_carry (dymki z poprzedniego).
func start(opts: Dictionary = {}) -> void:
	dispose_systems()
	tick_count = 0
	sand_ticks = 0
	life_time_ticks = 0
	blood = 0
	souls = 0
	scrap = 0
	slots_total = 0
	slots_used = 0
	crystals = {}
	keys = 0
	kills = 0
	spared = 0
	run_seed = int(opts.get("seed", 0))
	life_index = int(opts.get("life_index", Meta.lives_played + 1))
	character = StringName(str(opts.get("character", Meta.DEFAULT_CHARACTER)))
	circle = maxi(1, int(opts.get("circle", 1)))
	end_reason = &""
	effects = EffectSystem.new()
	var carry: Variant = opts.get("demon_carry", [])
	demon = DemonSystem.new(carry if carry is Array else [])
	tutorial = TutorialSystem.new(demon)
	life = LifeSystem.new(effects, demon)
	systems = [effects, demon, tutorial, life]
	is_alive = true


## Odlacza systemy od EventBus (przed nowym zyciem).
func dispose_systems() -> void:
	for s: Variant in systems:
		(s as RefCounted).call(&"dispose")
	systems = []


## Jeden krok staly. Pauza zatrzymuje systemy bez runs_in_pause(); licznik ticku plynie zawsze.
func tick() -> void:
	if not is_alive:
		return
	tick_count += 1
	var paused := Hourglass.is_paused()
	Hourglass.tick()
	for s: Variant in systems:
		if not is_alive:
			break
		var sys := s as RefCounted
		if paused and not bool(sys.call(&"runs_in_pause")):
			continue
		sys.call(&"tick", 1)
	if EventBus.verbose and tick_count % DB.balance.ticks_per_second() == 0:
		EventBus.emit(&"tick_1s", {"t": tick_count})


func seconds() -> float:
	return DB.balance.ticks_to_s(tick_count)


## Kopia stanu bez systemow, tylko typy JSON.
func snapshot() -> Dictionary:
	var d := {
		"tick": tick_count,
		"seconds": seconds(),
		"sand_ticks": sand_ticks,
		"seed": run_seed,
		"life": life_index,
		"is_alive": is_alive,
		"character": String(character),
		"circle": circle,
		"end_reason": String(end_reason),
		"life_time_s": DB.balance.ticks_to_s(life_time_ticks),
		"blood": blood,
		"souls": souls,
		"scrap": scrap,
		"slots_total": slots_total,
		"slots_used": slots_used,
		"crystals": crystals.duplicate(true),
		"keys": keys,
		"kills": kills,
		"spared": spared,
		"speech": demon.current_json() if demon != null else {},
		"effects": effects.mods_json() if effects != null else [],
	}
	d.merge(Hourglass.snapshot())
	return d
