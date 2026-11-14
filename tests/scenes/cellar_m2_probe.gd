# Zrzuty kontrolne Piwnicy M2 (Grafik): prawdziwa gra (main.tscn) w wybranym stanie, ustawionym wyłącznie przez
# GameAPI (start_life, decide, advance – build debug) i stan UI Piwnicy (zaznaczenie ofiary). Bez zapisu Meta.
# Użycie: godot --path . res://tests/scenes/cellar_m2_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 8 -- --state=start|select|work|build|full|stains|stains_reduced [--origin=x,y]
# `--origin` – nadpisanie floor.origin_px (propozycja układu siatki wg makiety, Q-048).
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "start"
var _overrides := {}


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--origin="):
			var xy := a.get_slice("=", 1).split(",")
			_overrides["floor.origin_px"] = [int(xy[0]), int(xy[1])]
	Save.enabled = false
	Meta.tutorial_flags = {}
	Settings.persist = false  # Q-266: sonda/test nie zapisuje pliku gracza
	Settings.blood_mode = &"full"
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3, "overrides": _overrides})
	match _state:
		"select":
			_cellar().call(&"_select", _first_victim())
		"work":
			_place_first()
			GameAPI.advance(40)
		"build":
			_decide(&"open_build", {"machine": "sand_cage"})
		"full":
			_build(&"sand_cage")
			_build(&"glass_walk")
			GameAPI.advance(DB.balance.s_to_ticks(31.0))
			_cellar().call(&"_select", _first_victim())
		"stains", "stains_reduced":
			_build(&"sand_cage")
			await get_tree().process_frame  # Piwnica tworzy widok Maszyny w _process
			await get_tree().process_frame
			for i in 5:
				var cage := _idle_machine(&"sand_cage")
				var v := _first_victim()
				if cage >= 0 and v >= 0:
					GameAPI.decide({"id": "place_victim", "params": {"victim": v, "machine": cage}})
				GameAPI.advance(DB.balance.s_to_ticks(8.0))
				await get_tree().process_frame
			if _state == "stains_reduced":
				Settings.set_value(&"blood_mode", &"reduced")
	Meta.tutorial_flags = {}


func _cellar() -> Node:
	return get_tree().root.find_child("Cellar", true, false)


func _first_victim() -> int:
	for r: Variant in Run.snapshot()["chute"]["rings"]:
		if r != null:
			return int(r["id"])
	return -1


func _idle_machine(def: StringName) -> int:
	for m: Dictionary in Run.snapshot()["machines"]:
		if m["def"] == String(def) and m["state"] == "idle":
			return int(m["id"])
	return -1


func _place_first() -> void:
	var m := _idle_machine(&"key_chest")
	GameAPI.decide({"id": "place_victim", "params": {"victim": _first_victim(), "machine": m}})


func _build(def: StringName) -> void:
	GameAPI.decide({"id": "build_machine", "params": {"machine": String(def)}})


func _decide(id: StringName, params := {}) -> void:
	for a in GameAPI.available_actions():
		if a["id"] == id:
			var p: Dictionary = a["params"].duplicate()
			p.merge(params, true)
			GameAPI.decide({"id": id, "params": p})
			return
