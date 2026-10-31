# Wspolne przygotowanie testow M2 (nie jest testem – brak prefiksu test_).
extends RefCounted

const PENDULUM := &"test_pendulum"
const TRAPDOOR := &"test_trapdoor"
## M3: Waga (data/traps/scale.tres, SIN MATCH Krwi) i Proba testowa z SIN MATCH przezycia.
const SCALE := &"test_scale"
const TRIAL_SURVIVAL := &"test_trial_survival"
const CONVERSION_PATH := "res://scripts/systems/conversion_system.gd"


## Czysty stan zycia + fixtures schematow w DB; recznie tikowane systemy.
static func reset_world() -> void:
	Hourglass.set_process(false)
	TrapSystem.set_process(false)
	VictimSystem.set_process(false)
	TrapSystem.reset()
	ResolveSystem.reset()
	ConversionSystem.reset()
	Hourglass._pauses.clear()
	DB.reload()
	DB.register(&"schematics", load("res://tests/fixtures/schematic_test_pendulum.tres"))
	DB.register(&"schematics", load("res://tests/fixtures/schematic_test_trapdoor.tres"))
	DB.register(&"schematics", load("res://tests/fixtures/schematic_test_scale.tres"))
	DB.register(&"schematics", load("res://tests/fixtures/schematic_test_trial_survival.tres"))
	Rng.set_seed(42)
	Run.reset_life()
	Hourglass.start_life()


## Sprzatanie po tescie: przywraca stan gry jak po starcie.
static func restore_world() -> void:
	TrapSystem.reset()
	ResolveSystem.reset()
	ConversionSystem.reset()
	Hourglass._pauses.clear()
	DB.reload()
	Run.reset_life()
	Hourglass.start_life()
	VictimSystem.start_life()
	Hourglass.set_process(true)
	TrapSystem.set_process(true)
	VictimSystem.set_process(true)


## ConversionSystem: autoload (D-017), a do czasu wpisu w project.godot – instancja skryptu
## (system nie ma _ready ani sygnalow wejsciowych, dziala bez drzewa). Druga wartosc: czy trzeba zwolnic.
static func conversion() -> Array:
	var root := (Engine.get_main_loop() as SceneTree).root
	var n := root.get_node_or_null("ConversionSystem")
	if n != null:
		return [n, false]
	return [load(CONVERSION_PATH).new(), true]


## Ofiara z kolejki w gniezdzie z podanym grzechem (do testow SIN MATCH).
static func admit_with_sin(nest_id: int, sin: StringName) -> void:
	if Run.queue.is_empty():
		VictimSystem.spawn_victim()
	Run.queue[0]["sin"] = sin
	VictimSystem.admit(nest_id)
