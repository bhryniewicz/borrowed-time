# Wspolne przygotowanie testow M6 (pomocnicy, automatyzacja) – nie jest testem (brak prefiksu test_).
# HelperSystem / AutomationSystem: autoload, jesli jest w project.godot (wtedy _process wylaczony na czas testu),
# inaczej instancja skryptu (dziala bez drzewa; testy woluja tick/reset recznie).
extends RefCounted

const World := preload("res://tests/fixtures/m2_world.gd")
const HELPER_PATH := "res://scripts/systems/helper_system.gd"
const AUTOMATION_PATH := "res://scripts/systems/automation_system.gd"
## Zrodlo modyfikatorow testu – prefiks perk: przezywa Run.reset_life (jak perki).
const SRC := &"perk:test_m6"
const STAGE_STATS: Array[StringName] = [&"automation_repair", &"automation_build", &"automation_queue"]
## M8: etap 5 (Warsztat) odblokowuje klucz, nie stat.
const WORKSHOP_KEY := &"workshop"


## [system, czy_zwolnic]
static func system(node_name: String, path: String) -> Array:
	var root := (Engine.get_main_loop() as SceneTree).root
	var n := root.get_node_or_null(node_name)
	if n != null:
		n.set_process(false)
		return [n, false]
	return [load(path).new(), true]


static func helpers() -> Array:
	return system("HelperSystem", HELPER_PATH)


static func automation() -> Array:
	return system("AutomationSystem", AUTOMATION_PATH)


## Czysty swiat M2 + czysta Meta (auto_build) + bez modyfikatorow testu.
static func reset() -> void:
	Run.remove_source(SRC)
	Meta.auto_build.clear()
	Meta.workshop_enabled = true
	Meta.keys.erase(WORKSHOP_KEY)
	World.reset_world()


static func restore() -> void:
	Run.remove_source(SRC)
	Run.remove_source(&"demon:bored")
	Run.remove_source(&"demon:angry")
	Meta.keys.erase(WORKSHOP_KEY)
	Meta.auto_build.clear()
	Meta.workshop_enabled = true
	World.restore_world()
	var root := (Engine.get_main_loop() as SceneTree).root
	for node_name in ["HelperSystem", "AutomationSystem"]:
		var n := root.get_node_or_null(node_name)
		if n != null:
			n.call(&"reset")
			n.set_process(true)


## Etap 5 Warsztat (M8: klucz w Meta.keys; restore go zdejmuje).
static func unlock_workshop() -> void:
	Meta.add_key(WORKSHOP_KEY)


## Odblokowuje etapy 4–7 (staty = 1, klucz Warsztatu) i opcjonalnie dodatkowe gniazda; odbudowuje gniazda (Run.reset_life).
static func unlock_all_stages(extra_nests := 0) -> void:
	for s in STAGE_STATS:
		Run.add_modifier(SRC, s, 1.0)
	Meta.add_key(WORKSHOP_KEY)
	if extra_nests > 0:
		Run.add_modifier(SRC, &"start_nests", float(extra_nests))
	Run.reset_life()
	Hourglass.start_life()


static func add_helper(helper_class: StringName) -> StringName:
	var id := StringName("h_%d" % Run.helpers.size())
	Run.helpers.append({"id": id, "helper": helper_class, "sin": &"", "look": 0})
	return id


## Wstawia ofiare do kolejki (spawn bez czekania).
static func spawn() -> void:
	VictimSystem.spawn_victim()


## Buduje pulapke w gniezdzie (dokłada brakujace czesci). Zwraca wynik request_build.
static func build(nest_id: int, schematic_id: StringName) -> bool:
	var s := DB.schematic(schematic_id)
	for part_id: StringName in s.parts:
		Run.add_parts(part_id, int(s.parts[part_id]))
	return TrapSystem.request_build(nest_id, schematic_id)


## Psuje pulapke (zuzywa wszystkie uzycia).
static func break_trap(nest_id: int) -> void:
	var n := Run.nest(nest_id)
	while n.has_trap() and not n.broken:
		TrapSystem.wear(nest_id)
	n.cooldown = 0.0
