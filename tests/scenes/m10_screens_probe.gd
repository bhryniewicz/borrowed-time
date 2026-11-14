# Zrzuty kontrolne M10 (Grafik): drzewko Maszyny NA PRAWDZIWYM STANIE – gra (main.tscn) + akcje GameAPI
# (`debug_add_sand`, `open_upgrade_tree`, `buy_upgrade`), bez widoków przykładowych.
# Użycie: godot --path . res://tests/scenes/m10_screens_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 14 -- --state=<stan> [--locale=pl] [--motion=reduced]
# Stany: tree (start: tylko napęd), tree_bought (kilka zębatek w DRIVE i HOOK, wybrana dostępna), tree_x2 (skala ×2),
#   tree_poor (mało piasku – cena `alarm`), tree_locked (wybrana zablokowana), tree_key (keystone), hud (Piwnica –
#   przycisk MACHINE), hud_first (puls przycisku przed pierwszym otwarciem; --motion=reduced: ramka stała),
#   tree_chain / tree_chain_inst (ŁAŃCUCH OKUPU dostępny / zamontowany – Q-197),
#   popup (dymek Maszyny z szansami po premiach), install (Q-195: rura, potem błysk i obrót), sheet (arkusz).
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "tree"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(a.get_slice("=", 1))
		elif a == "--motion=reduced":
			Settings.persist = false  # Q-266: sonda/test nie zapisuje pliku gracza
			Settings.reduce_motion = true
	Save.enabled = false
	Meta.tutorial_flags = {}
	if _state == "sheet":
		_sheet()
		return
	add_child(MAIN.instantiate())
	_live.call_deferred()


func _live() -> void:
	GameAPI.start_life({"seed": 3})
	Meta.tutorial_flags = {"FIRST_UPGRADE_TREE": true, "FIRST_UPGRADE_INSTALLED": true, "FIRST_KEYSTONE": true}
	var adds := 1 if _state == "tree_poor" else 12
	for i in adds:
		_d("debug_add_sand", _first(&"debug_add_sand").get("params", {}))
	await _wait(0.3)
	if _state == "hud_first":  # przycisk THE MACHINE miga do pierwszego otwarcia (flaga FIRST_UPGRADE_TREE)
		Meta.tutorial_flags.erase("FIRST_UPGRADE_TREE")
		await _wait(1.0)
		return
	if _state == "install":  # Q-195: piasek płynie rurą (0,625 s), potem błysk i obrót
		_d("open_upgrade_tree")
		await _wait(0.3)
		var scr := _find_script(get_tree().root, "res://scripts/ui/upgrade_tree_screen.gd")
		_d("buy_upgrade", {"node": "drive_sp_0"})
		for t in [0.3, 0.5, 0.9]:
			await _wait(0.3 if t == 0.3 else (0.2 if t == 0.5 else 0.4))
			var g: Variant = (scr.get(&"_gears") as Dictionary).get("drive_sp_0") if scr != null else null
			print("probe: t=%.1f hold=%s fill=%s" % [t, g.get(&"hold") if g != null else "?", scr.get(&"_fill")])
		return
	if _state == "keys":  # M otwiera, → wybiera sąsiada, Enter montuje, Esc zamyka
		for k: Key in [KEY_M, KEY_RIGHT, KEY_ENTER, KEY_RIGHT, KEY_ENTER, KEY_UP, KEY_ESCAPE]:
			_key(k)
			await _wait(0.15)
			print("probe: key %s screen=%s count=%s" % [OS.get_keycode_string(k), Run.screen(),
				Run.snapshot().get("upgrades", {}).get("count", -1)])
		return
	if _state in ["hud", "popup"]:
		_d("open_upgrade_tree")
		for id in ["drive_dc_0", "drive_dc_1", "floor_tr_0", "floor_tr_1"]:
			_d("buy_upgrade", {"node": id})
		_d("close_screen")
		await _wait(0.3)
		if _state == "popup":
			var c := _find_script(get_tree().root, "res://scripts/ui/cellar.gd")
			var ms: Array = Run.snapshot().get("machines", [])
			if c != null and not ms.is_empty():
				c.call(&"_open_popup", int((ms[0] as Dictionary).get("id", 0)))
		await _wait(1.0)
		return
	_d("open_upgrade_tree")
	await _wait(0.3)
	var buys: Array[String] = []
	match _state:
		"tree_bought", "tree_x2", "tree_locked":
			buys = ["drive_sp_0", "drive_sp_1", "drive_sp_2", "drive_hs_0", "drive_dc_0", "hook_wv_0", "hook_wv_1",
				"spring_bl_0"]
		"tree_key":
			buys = ["drive_sp_0", "drive_sp_1", "drive_sp_2", "drive_notable", "drive_sp_4", "drive_sp_5", "drive_sp_6"]
		"tree_poor":
			buys = ["drive_sp_0", "drive_sp_1", "drive_sp_2"]
		"tree_chain", "tree_chain_inst":  # Q-197: ŁAŃCUCH OKUPU – opis z dwoma limitami, dwa wiersze TOTAL
			for p: StringName in Run.upgrades.path_from_hub(&"hook_rc_3"):
				if p != &"hub" and (p != &"hook_rc_3" or _state == "tree_chain_inst"):
					buys.append(String(p))
	for id in buys:
		_d("buy_upgrade", {"node": id})
	if _state == "tree_poor":
		for i in 2:
			_d("debug_remove_sand", _first(&"debug_remove_sand").get("params", {}))
	await _wait(0.2)
	var scr := _find_script(get_tree().root, "res://scripts/ui/upgrade_tree_screen.gd")
	print("probe: screen ", scr, " installed ", Run.snapshot().get("upgrades", {}).get("count", -1))
	if scr != null:
		var sel := {"tree": "drive_sp_0", "tree_bought": "drive_notable", "tree_x2": "drive_notable",
			"tree_locked": "drive_sp_5", "tree_key": "drive_keystone", "tree_poor": "drive_notable",
			"tree_chain": "hook_rc_3", "tree_chain_inst": "hook_rc_3"}
		scr.call(&"_select", str(sel.get(_state, "hub")))
		if _state == "tree_x2":
			scr.call(&"_set_zoom", 2)
		scr.call(&"_center_on", scr.call(&"_pos", str(sel.get(_state, "hub"))))
	await _wait(1.0)


## Arkusz zębatek, płytek i ikon (×4) – GearNode we wszystkich stanach i rangach.
func _sheet() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var bg := ColorRect.new()
	bg.color = Pal.VOID
	bg.size = Vector2(1920, 1080)
	layer.add_child(bg)
	var x := 24
	var y := 24
	var defs := UpgradeTreeSystem.all_defs()
	var i := 0
	for st in ["installed", "available", "poor", "locked"]:
		x = 24
		for d: MachineNodeDef in defs:
			if d.kind == &"hub" and st != "installed":
				continue
			if i % 3 != 0 and d.kind == &"normal":
				i += 1
				continue
			i += 1
			var g := GearNode.new()
			g.setup(d.to_json(), st, 2, d.id == &"drive_sp_0")
			g.position = Vector2(x, y)
			layer.add_child(g)
			x += g.canvas_px() * 2 + 8
			if x > 1840:
				break
		y += 140


func _d(id: String, params := {}) -> Dictionary:
	var r := GameAPI.decide({"id": id, "params": params})
	if not bool(r.get("ok", false)):
		push_warning("probe: %s %s -> %s" % [id, params, r.get("reason", "")])
	return r


func _first(id: StringName) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == id and bool(a.get("enabled", false)):
			return a
	return {}


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _find_type(n: Node, cls: String) -> Node:
	var sc: Script = n.get_script() as Script
	if sc != null and sc.get_global_name() == cls:
		return n
	for c in n.get_children():
		var f := _find_type(c, cls)
		if f != null:
			return f
	return null


func _find_script(n: Node, path: String) -> Node:
	var sc: Script = n.get_script() as Script
	if sc != null and sc.resource_path == path:
		return n
	for c in n.get_children():
		var f := _find_script(c, path)
		if f != null:
			return f
	return null


func _key(k: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = pressed
		Input.parse_input_event(e)
