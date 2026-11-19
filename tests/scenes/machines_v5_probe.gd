# Zrzut kontrolny Maszyn v5 (Grafik, 19.11.2026; tools/art/machines_v5.py): Piwnica z 11 Maszynami (budowa za darmo
# przez MachineSystem – tylko sonda wizualna, bez zapisu) albo Warsztat (`--state=build`). Wygląd zależy wyłącznie
# od manifestu: po `machines_v5.py revert` ta sama sonda pokazuje v3.
# Użycie: godot --path . res://tests/scenes/machines_v5_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 8 -- [--state=cellar|work|build|reduced] [--defs=a,b,c]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const DEFS := [&"sand_cage", &"acid_vat", &"blood_jar", &"breath_chamber", &"clock_collar", &"iron_maiden",
	&"needle_chair", &"cage_of_shame", &"coil_of_fate", &"great_wheel", &"glass_walk"]

var _state := "cellar"
var _defs: Array = DEFS


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--defs="):  # np. --defs=great_wheel,coil_of_fate (posadzka mieści nie wszystkie)
			_defs = Array(a.get_slice("=", 1).split(",")).map(func(x: String) -> StringName: return StringName(x))
	Save.enabled = false
	Meta.tutorial_flags = {}
	Settings.persist = false
	Settings.tutorial_skip = true
	Settings.blood_mode = &"reduced" if _state == "reduced" else &"full"
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	Run.slots_total = 99
	if _state == "build":
		Run.blood = 9999
		_decide(&"open_build", {"machine": "iron_maiden"})
		return
	for d: StringName in _defs:
		Run.machines.build(d, true)
	if _state == "work":
		await get_tree().process_frame
		for m: Dictionary in Run.snapshot()["machines"]:
			var v := _first_victim()
			if v >= 0 and m["state"] == "idle":
				GameAPI.decide({"id": "place_victim", "params": {"victim": v, "machine": int(m["id"])}})
		GameAPI.advance(DB.balance.s_to_ticks(2.0))
	Meta.tutorial_flags = {}


func _first_victim() -> int:
	for r: Variant in Run.snapshot()["chute"]["rings"]:
		if r != null:
			return int(r["id"])
	return -1


func _decide(id: StringName, params := {}) -> void:
	for a in GameAPI.available_actions():
		if a["id"] == id:
			var p: Dictionary = a["params"].duplicate()
			p.merge(params, true)
			GameAPI.decide({"id": id, "params": p})
			return
