# Wspolne przygotowanie testow M7 (hazard) – nie jest testem (brak prefiksu test_).
# GambleSystem: autoload, a do czasu wpisu w project.godot – instancja skryptu dopieta do root (sciezki /root/...).
extends RefCounted

const World := preload("res://tests/fixtures/m2_world.gd")
const GAMBLE_PATH := "res://scripts/systems/gamble_system.gd"
const DRUM := &"test_drum"
const VIALS := &"test_vials"
const WHEEL := &"test_wheel"
const BLACK := &"test_black"
const WAX := &"test_wax"


static func reset() -> void:
	World.reset_world()
	for id: StringName in [DRUM, VIALS, WHEEL]:
		DB.register(&"schematics", load("res://tests/fixtures/schematic_%s.tres" % id))
	DB.register(&"envelopes", load("res://tests/fixtures/envelope_test_black.tres"))
	DB.register(&"envelopes", load("res://tests/fixtures/envelope_test_wax.tres"))
	DB.register(&"cards", load("res://tests/fixtures/card_test_black_jackpot.tres"))
	DB.register(&"cards", load("res://tests/fixtures/card_test_black_curse.tres"))
	EnvelopeSystem.reset()
	Hourglass._set_sand(1000.0, &"test")


static func restore() -> void:
	EnvelopeSystem.reset()
	World.restore_world()


## [GambleSystem, czy_zwolnic]: autoload albo nowa instancja w root (bez _process).
static func gamble() -> Array:
	var root := (Engine.get_main_loop() as SceneTree).root
	var n := root.get_node_or_null("GambleSystem")
	if n != null:
		n.set_process(false)
		n.call(&"reset")
		return [n, false]
	var inst: Node = load(GAMBLE_PATH).new()
	inst.name = "GambleSystem"
	root.add_child(inst)
	inst.set_process(false)
	return [inst, true]


static func free_gamble(pair: Array) -> void:
	var n: Node = pair[0]
	n.call(&"reset")
	if bool(pair[1]):
		n.get_parent().remove_child(n)
		n.free()
	else:
		n.set_process(true)


## Buduje Ruletke (schemat testowy) w gniezdzie 0 i wprowadza ofiare.
static func build(schematic: StringName, sin: StringName = &"sloth") -> void:
	TrapSystem.request_build(0, schematic)
	World.admit_with_sin(0, sin)


## Przygotowuje gniazdo 0 do kolejnego rzutu: nowa ofiara, pelna trwalosc, bez odnowienia.
static func refill(i: int) -> void:
	var n := Run.nest(0)
	n.victim = VictimSystem.make_victim(StringName("m7_%d" % i))
	n.durability = n.max_durability
	n.broken = false
	n.cooldown = 0.0
