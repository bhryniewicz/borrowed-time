# Zrzuty kontrolne feedbacku 14.11 (Grafik, Q-292; D241, D243, D244, D246, Z14): prawdziwa gra (main.tscn), stan
# przez GameAPI. Stany:
#   cellar         – Piwnica z licznikiem Daniny (zwykły stan) i Maszyną po 2× Hartowaniu (romby w rogu płyty)
#   counter        – Lada: +1 SLOT, Upust Krwi, Prasa (zablokowana), Hartowanie (odblokowane, wybrana Maszyna)
#   counter_locked – Lada: wybrana Prasa przed odblokowaniem (LOCKED + podpowiedź)
#   tree           – drzewko Maszyny (D269): środek `floor_hk_2` zablokowany (2 / 3 wymagań), strzałki rur bok → środek
#   years          – pasek Lat (YearsBar) na prawdziwym stanie: 6 kresek progów, etap z `label_key`
#   cellar_years   – Piwnica po ~45 latach: cienki pasek Lat (YearsStripJ4) pod małymi walutami, progi zaliczone
# Użycie: godot --path . --resolution 1920x1080 res://tests/scenes/z01_capture.tscn -- --probe=z292 --state=cellar
#   --out=<plik>.png [--wait=1.0]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const BAR := preload("res://scenes/ui/hud/years_bar.tscn")

var _state := "cellar"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	Settings.tutorial_skip = true  # D250: samouczek modalny zostawia tylko `tutorial_next`
	Meta.tutorial_flags = {}
	Settings.reduce_motion = false
	add_child(MAIN.instantiate())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	Meta.tutorial_flags = {"FIRST_UPGRADE_TREE": true, "FIRST_UPGRADE_INSTALLED": true, "FIRST_KEYSTONE": true}
	Run.earn(&"blood", 1500, &"probe")
	Run.earn(&"souls", 200, &"probe")
	Run.effects.apply_effect({"type": "counter_item_unlock", "item": "temper"}, &"probe")
	match _state:
		"cellar":
			for i in 2:
				_d("buy_counter", {"item": "temper", "machine": _first_machine()})
			_d("buy_counter", {"item": "floor_slot"})
			GameAPI.advance(DB.balance.s_to_ticks(20.0))
		"counter", "counter_locked":
			_d("buy_counter", {"item": "temper", "machine": _first_machine()})
			_d("open_counter")
			await _frames(3)
			var c := get_tree().root.find_child("CounterScreen", true, false)
			if c != null:
				c.call(&"_select", &"temper" if _state == "counter" else &"press")
				if _state == "counter":
					c.set(&"_frenzy_machine", _first_machine())
					c.call(&"refresh")
		"tree":
			for i in 12:
				_d("debug_add_sand", _first(&"debug_add_sand").get("params", {}))
			Run.earn(&"blood", 600, &"probe")  # D255/D269: ceny w Krwi / Duszach
			Run.earn(&"souls", 400, &"probe")
			_d("open_upgrade_tree")
			await _frames(3)
			for id in ["floor_hk_0", "floor_hk_1", "floor_ch_0", "floor_ch_1"]:
				_d("buy_upgrade", {"node": id})
			await _frames(3)
			var scr := _find_script(get_tree().root, "res://scripts/ui/upgrade_tree_screen.gd")
			if scr != null:
				scr.call(&"_select", "floor_hk_2")
		"years", "cellar_years":
			for guard in 3:  # 25 + 25 + … lat: progi 20 / 40 zaliczone, Kajdany wybrane
				_years()
				_resolve_picks()
				if float(Run.snapshot().get("years", 0.0)) >= 45.0:
					break
			_resolve_picks()
			if _state == "cellar_years":
				return
			await _frames(2)
			var layer := CanvasLayer.new()
			layer.layer = 50
			add_child(layer)
			var box := SchemBits.box(Pal.VOID_2, 3, Vector4(16, 16, 16, 16), Pal.INK)
			box.position = Vector2(560, 380)
			box.custom_minimum_size = Vector2(420, 0)
			layer.add_child(box)
			var bar := BAR.instantiate()
			box.add_child(bar)
			bar.call(&"set_view", ShackleBits.years_state())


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
				push_warning("z292 probe: %s %s -> %s" % [id, params, r.get("reason", "")])
			return r
	push_warning("z292 probe: brak akcji %s %s" % [id, params])
	return {}


func _first(id: StringName) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == id and bool(a.get("enabled", false)):
			return a
	return {}


func _first_machine() -> int:
	var ms: Array = Run.snapshot().get("machines", [])
	return int(ms[0]["id"]) if not ms.is_empty() else -1


func _years() -> void:
	var a := _first(&"debug_add_years")
	if not a.is_empty():
		GameAPI.decide({"id": &"debug_add_years", "params": a["params"]})


func _resolve_picks() -> void:
	for guard in 8:
		if GameAPI.overlay() != &"shackles":
			return
		var a := _first(&"pick_shackle")
		if a.is_empty():
			a = _first(&"seal_pick")
		if a.is_empty():
			return
		GameAPI.decide({"id": a["id"], "params": a["params"]})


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
