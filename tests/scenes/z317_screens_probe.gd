# Zrzuty kontrolne walut 15.11 (Grafik, Q-317; D255–D258): prawdziwa gra (main.tscn), stan przez GameAPI. Stany:
#   tree_blood   – drzewko Maszyny: DRIVE za Krew (chipy kropli, ramka `blood`), wybrany węzeł dostępny; legenda walut
#   tree_souls   – drzewko: SPRING za Dusze, wybrany NOTABLE z dopłatą piasku (chip klepsydry), za mało Dusz (`alarm`)
#   counter      – Lada: nowe pozycje Fiolka Godziny, Godzina na Kredyt (dział Krwi), Knot Duszy (dział Dusz)
#   counter_debt – Lada po Kredycie: wybrany Kredyt zablokowany (`debt_active`)
#   tribute      – Piwnica: żądanie Daniny po Kredycie – PAY i PAY ×2 (Nadpłata) w dymku, plakietka z długiem
# Użycie: godot --path . --resolution 1920x1080 res://tests/scenes/z01_capture.tscn -- --probe=z317 --state=tree_blood
#   --out=<plik>.png [--wait=1.5] [--locale=pl]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "tree_blood"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(a.get_slice("=", 1))
	Save.enabled = false
	Settings.persist = false
	Settings.tutorial_skip = true  # D250: samouczek modalny zostawia tylko `tutorial_next`
	Meta.tutorial_flags = {}
	Settings.reduce_motion = false
	Settings.blood_mode = &"full"
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	Meta.tutorial_flags = {"FIRST_UPGRADE_TREE": true, "FIRST_UPGRADE_INSTALLED": true, "FIRST_KEYSTONE": true}
	for i in 8:
		_d("debug_add_sand", _first(&"debug_add_sand").get("params", {}))
	match _state:
		"tree_blood", "tree_souls":
			Run.earn(&"blood", 120, &"probe")
			Run.earn(&"souls", 200, &"probe")
			_d("open_upgrade_tree")
			await _frames(3)
			for id in ["drive_dc_0", "drive_dc_1", "drive_sp_0", "spring_bl_0", "spring_bl_1", "spring_bc_0", "spring_bc_1",
					"spring_bc_2", "spring_tt_0", "spring_tt_1", "spring_tt_2", "spring_bl_2"]:
				_d("buy_upgrade", {"node": id})
			await _frames(3)
			var sel := "drive_dc_2" if _state == "tree_blood" else "spring_notable"
			var scr := _find_script(get_tree().root, "res://scripts/ui/upgrade_tree_screen.gd")
			if scr != null:
				scr.call(&"_select", sel)
				scr.call(&"_center_on", scr.call(&"_pos", sel))
		"counter", "counter_debt":
			Run.earn(&"blood", 260, &"probe")
			Run.earn(&"souls", 40, &"probe")
			if _state == "counter_debt":
				_d("buy_counter", {"item": "credit_hour"})
			_d("open_counter")
			await _frames(3)
			var c := get_tree().root.find_child("CounterScreen", true, false)
			if c != null:
				c.call(&"_select", &"hour_vial" if _state == "counter" else &"credit_hour")
		"tribute":
			_d("buy_counter", {"item": "credit_hour"})
			var t: Dictionary = Run.snapshot().get("tribute", {})
			GameAPI.advance(DB.balance.s_to_ticks(float(t.get("next_in_s", 90.0)) + 1.0))
			Run.earn(&"blood", 120, &"probe")
			Run.earn(&"souls", 30, &"probe")


func _d(id: String, params := {}) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if String(a["id"]) != id:
			continue
		var ok := true
		for k: String in params:
			if str(a["params"].get(k, "")) != str(params[k]):
				ok = false
		if ok:
			var r := GameAPI.decide({"id": id, "params": a["params"]})
			if not bool(r.get("ok", false)):
				push_warning("z317 probe: %s %s -> %s" % [id, params, r])
			return r
	push_warning("z317 probe: brak akcji %s %s" % [id, params])
	return {}


func _first(id: StringName) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == id and bool(a.get("enabled", false)):
			return a
	return {}


func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame


func _find_script(n: Node, path: String) -> Node:
	var sc: Script = n.get_script() as Script
	if sc != null and sc.resource_path == path:
		return n
	for c in n.get_children():
		var f := _find_script(c, path)
		if f != null:
			return f
	return null
