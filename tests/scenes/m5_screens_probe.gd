# Zrzuty kontrolne M5 (Grafik): Budowa tier II/III, Seria na posadzce, dymek Słoja, Lombard/żetony bez surowych
# `{…}` – w prawdziwej grze (main.tscn). 21.12.2026: Stół kreślarski, oferta schematu i Lada usunięte z gry. Stan przez
# GameAPI (start_life, decide, debug); postęp celów, waluty i Złom wpisane tylko w tej scenie (fixture jak Run.earn).
# Bez zapisu Meta.
# Użycie: godot --path . res://tests/scenes/m5_screens_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 8 -- --state=build|build_t3|series|jar|
#   pawnshop|chips|tab [--locale=pl] [--character=<id>]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "build"
var _character := ""  # M11 (Q-211): --character=<id> – Maszyna startowa postaci (STARTING)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--character="):
			_character = a.get_slice("=", 1)
		elif a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(a.get_slice("=", 1))  # zrzut wersji PL (np. dymek oferty)
	Save.enabled = false
	Meta.tutorial_flags = {}
	Settings.persist = false  # Q-266: sonda/test nie zapisuje pliku gracza
	Settings.tutorial_skip = true  # samouczek modalny nie zasłania ekranu sondy
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3, "character": _character} if _character != "" else {"seed": 3})
	Meta.tutorial_flags = {}
	Run.earn(&"blood", 260, &"probe")
	Run.earn(&"souls", 120, &"probe")
	Run.scrap = 9
	if _state in ["build", "build_t3", "series", "jar", "chips", "tab"]:
		Run.earn(&"blood", 600, &"probe")
		Run.earn(&"souls", 600, &"probe")
		Run.scrap = 40
		for i in 8:
			_decide(&"debug_add_sand")
	_decide(&"debug_add_crystals")
	await _frames(2)
	match _state:
		"build", "build_t3":
			_decide(&"debug_buy_schematics")
			_decide(&"open_build")
			await _frames(2)
			var b := _find(get_tree().root, "BuildScreen")
			if b != null:
				b.set(&"focus", &"great_wheel" if _state == "build_t3" else &"acid_vat")  # v3: wybór karty = `focus`
				b.call(&"refresh")
		"series", "jar":
			_decide(&"debug_buy_schematics")
			_decide(&"dismantle", {"machine": _first_machine()})
			_decide(&"build_machine", {"machine": "acid_vat"})
			_decide(&"build_machine", {"machine": "blood_jar"})
			await _frames(2)
			var ms: Array = Run.snapshot().get("machines", [])
			var ring: Array = (Run.snapshot().get("chute", {}) as Dictionary).get("rings", [])
			for r: Variant in ring:
				if r is Dictionary and not ms.is_empty():
					_decide(&"place_victim", {"victim": (r as Dictionary)["id"], "machine": ms[0]["id"]})
					break
			await _frames(3)
			if _state == "jar":
				var cellar := _find(get_tree().root, "Cellar")
				for m: Dictionary in Run.snapshot().get("machines", []):
					if str(m["def"]) == "blood_jar":
						cellar.call(&"_open_popup", int(m["id"]))
						var v: MachineView = cellar.get(&"_floor").view(int(m["id"]))
						v.show_backfire(15.0)
		"pawnshop":
			_decide(&"open_backroom")
			_decide(&"open_room", {"room": "pawnshop"})  # D249: Lombard Ciała od startu
			_decide(&"sacrifice", {"part": "finger"})
		"chips", "tab":
			_decide(&"debug_buy_schematics")
			_decide(&"dismantle", {"machine": _first_machine()})
			_decide(&"build_machine", {"machine": "cage_of_shame"})
			var ring: Array = (Run.snapshot().get("chute", {}) as Dictionary).get("rings", [])
			for r: Variant in ring:
				if r is Dictionary:
					_decide(&"place_victim", {"victim": (r as Dictionary)["id"], "machine": _first_machine()})
			GameAPI.advance(DB.balance.s_to_ticks(15.0))
			_decide(&"sacrifice", {"part": "ear"})
			await _frames(2)


## Akcja z available_actions o tym id i pasujących params.
func _decide(id: StringName, params: Dictionary = {}) -> void:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] != id:
			continue
		var ok := true
		for k: String in params:
			if str(a["params"].get(k, "")) != str(params[k]):
				ok = false
		if ok:
			var r := GameAPI.decide({"id": id, "params": a["params"]})
			if not bool(r.get("ok", false)):
				push_warning("m5_screens_probe: %s %s – %s" % [id, params, r.get("reason", "")])
			return
	push_warning("m5_screens_probe: brak akcji %s %s" % [id, params])


func _first_machine() -> int:
	var ms: Array = Run.snapshot().get("machines", [])
	return int(ms[0]["id"]) if not ms.is_empty() else -1


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _find(n: Node, name: String) -> Node:
	return n.find_child(name, true, false)
