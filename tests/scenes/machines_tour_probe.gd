# Sonda DOKUMENTACYJNA (Grafik, 23.12.2026): jak dziś wygląda i działa ekran Maszyn – prawdziwa gra (main.tscn),
# prawdziwa mysz (ProbeCursor), cały ekran z prawym panelem. Bez zapisu; sama kończy nagranie.
# Zasoby na start są ustawione (Krew, Dusze, kryształy, część schematów), reszta to zwykłe klikanie.
# Użycie: godot --path . res://tests/scenes/machines_tour_probe.tscn --write-movie <out>.avi --fixed-fps 60 \
#   --quit-after 9000 -- [--mode=flow|all] [--locale=pl|en]
#   flow – Piwnica → spis → karta → budowa → kryształ → praca → rozbiórka → Piwnica
#   all  – wszystkie Maszyny po kolei w panelu, na końcu komplet w Piwnicy
# Czas każdego kroku wypisuje jako `TOUR <s> <opis>`.
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const START := Vector2(1080, 880)
const MOVE_S := 0.65
const NEW_MACHINE := "iron_maiden"
const HAVE := ["iron_maiden", "clock_collar", "needle_chair", "great_wheel"]
const LOCKED := "coil_of_fate"

var _mode := "flow"
var _at := START
var _f0 := 0
var _mask := 0


func _ready() -> void:
	Settings.persist = false
	Save.enabled = false
	Settings.set_value(&"locale", "pl")
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--mode":
				_mode = v
			"--locale":
				Settings.set_value(&"locale", v)
	var main := MAIN.instantiate()
	(main.get_node("Debug") as CanvasLayer).visible = false
	add_child(main)
	_run.call_deferred()


func _log(what: String) -> void:
	print("TOUR %.1f %s" % [(Engine.get_process_frames() - _f0) / 60.0, what])


func _run() -> void:
	GameAPI.start_life({"seed": 3})
	Run.earn(&"blood", 1400 if _mode == "all" else 240, &"probe")
	Run.earn(&"souls", 1400 if _mode == "all" else 160, &"probe")
	for m: MachineDef in DB.all(&"machines"):
		if _mode == "all" or String(m.id) in HAVE:
			Run.schematics.grant(m.id, &"debug")
	for c: String in ["garnet", "quartz", "opal"]:
		Run.add_crystal(StringName(c), 2 if c == "quartz" else 1, &"probe")
	var seen: Array = []
	for n: Dictionary in (Run.snapshot().get("schematics", {}) as Dictionary).get("nodes", []):
		seen.append(str(n.get("id", "")))
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": seen}})
	ProbeCursor.add_to(self, START)
	_f0 = Engine.get_process_frames()
	if _mode == "all":
		await _tour_all()
	else:
		await _tour_flow()
	_log("koniec")
	get_tree().quit()


# --- przebieg gracza ------------------------------------------------------------------------------------------------

func _tour_flow() -> void:
	_log("Piwnica")
	await _wait(2.2)
	_log("klik zebatki")
	await _tab()
	await _wait(1.8)
	_log("najechania w spisie")
	await _go(_center(_screen().find_child("Cell_%d" % int(Run.machines.instances[0].id), true, false)))
	await _wait(1.0)
	await _go(_center(_screen().find_child("Free_0", true, false)))
	await _wait(1.2)
	await _go(_center(_screen().find_child("Hit_great_wheel", true, false)))
	await _wait(1.4)
	await _go(_center(_screen().find_child("Hit_%s" % LOCKED, true, false)))
	await _wait(1.0)
	_log("klik Maszyny bez schematu")
	await _click()
	await _wait(3.0)
	_log("powrot do spisu")
	await _press("Back")
	await _wait(1.0)
	_log("klik Maszyny do budowy: %s" % NEW_MACHINE)
	await _go(_center(_screen().find_child("Hit_%s" % NEW_MACHINE, true, false)))
	await _wait(0.7)
	await _click()
	await _wait(3.4)
	_log("stempel ZBUDUJ")
	await _press("Build", 0.8)
	await _wait(5.0)
	var id := _inst(NEW_MACHINE)
	_log("dwuklik zbudowanej (id %d)" % id)
	await _open_from_floor(id)
	await _wait(2.4)
	_log("najechania na krysztaly")
	for c: String in ["quartz", "garnet", "onyx", "opal"]:
		await _go(_center(_panel_node("Crystal_%s" % c)))
		await _wait(1.0)
	_log("klik krysztalu, ktorego nie ma (onyks)")
	await _press("Crystal_onyx")
	await _wait(0.8)
	_log("wziecie granatu")
	await _press("Crystal_garnet")
	await _wait(1.0)
	_log("wlozenie do oprawy")
	await _press("Socket_0")
	await _wait(2.6)
	_log("proba drugiego krysztalu (zajete)")
	await _press("Crystal_quartz")
	await _wait(1.4)
	_log("powrot do Piwnicy (klik zebatki)")
	await _tab()
	await _wait(1.2)
	await _until_victim()
	_log("Potepiony na Maszyne")
	await _drag_victim(id)
	_log("Maszyna pracuje")
	await _until_idle(id, 14.0)
	_log("lup")
	await _wait(2.6)
	await _until_victim()
	_log("drugi Potepiony i panel w trakcie pracy")
	await _drag_victim(id)
	await _wait(2.4)
	await _open_from_floor(id)
	await _wait(1.6)
	var dis := _panel_node("Dismantle")
	_log("Rozbierz zablokowane=%s" % str((dis as BaseButton).disabled))
	await _go(_center(dis))
	await _wait(1.5)
	await _until_idle(id, 14.0)
	await _wait(1.0)
	_log("Rozbierz zablokowane=%s – klik" % str((_panel_node("Dismantle") as BaseButton).disabled))
	await _press("Dismantle", 0.5)
	await _wait(2.6)
	_log("po rozbiorce: Maszyny %s, krysztaly %s" % [str(_defs()), str(Run.snapshot()["crystals"])])
	await _tab()
	_log("Piwnica bez Maszyny")
	await _wait(2.4)


# --- wszystkie Maszyny ----------------------------------------------------------------------------------------------

func _tour_all() -> void:
	_log("klik zebatki")
	await _wait(0.8)
	await _tab()
	_log("spis z kompletem schematow")
	await _wait(2.6)
	await _go(_center(_screen().find_child("Hit_sand_cage", true, false)))
	await _wait(0.5)
	await _click()
	for i in DB.all(&"machines").size():
		_log("%d %s" % [i + 1, String(_screen().panel().def().id)])
		await _wait(0.5)
		if i == 0:
			await _go(_center(_panel_node("StepNext")))
		await _wait(3.0)
		if i < DB.all(&"machines").size() - 1:
			await _click()
	_log("wszystkie w Piwnicy")
	while Run.floor_sys.add_slot(&"probe"):
		pass
	await _tab()
	for m: MachineDef in DB.all(&"machines"):
		if _inst(String(m.id)) < 0:
			Run.machines.build(m.id, true)
			await _wait(0.12)
	await _wait(6.0)


# --- mysz -----------------------------------------------------------------------------------------------------------

func _screen() -> MachinesScreen:
	return get_tree().root.find_child("MachinesScreen", true, false) as MachinesScreen


func _panel_node(id: String) -> Control:
	return _screen().panel().find_child(id, true, false) as Control


func _tab() -> void:
	var tabs := find_children("*", "PanelTabs", true, false)[0] as PanelTabs
	await _go(_center(tabs.button(&"machines")))
	await _wait(0.5)
	await _click()


func _press(id: String, before := 0.35) -> void:
	await _go(_center(_panel_node(id)))
	await _wait(before)
	await _click()


func _open_from_floor(id: int) -> void:
	await _go(_center(_view(id)))
	await _wait(0.4)
	await _click()
	await _click(true)


func _view(id: int) -> MachineView:
	return (find_child("Floor", true, false) as FloorView).view(id)


func _defs() -> Array:
	return Run.machines.instances.map(func(m: Object) -> String: return String(m.get(&"def_id")))


func _inst(id: String) -> int:
	for m in Run.machines.instances:
		if m.def_id == StringName(id):
			return m.id
	return -1


func _damned() -> Damned:
	var wall := find_child("Wall", true, false) as WallView
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"place_victim" and bool(a.get("enabled", false)):
			for d: Damned in wall.find_children("*", "Damned", true, false):
				if d.victim_id == int(a["params"]["victim"]):
					return d
	return null


func _until_victim() -> void:
	var t := 0.0
	while _damned() == null and t < 15.0:
		await _wait(0.2)
		t += 0.2


func _until_idle(id: int, most: float) -> void:
	var t := 0.0
	while t < most:
		var m: Object = Run.machines.get_inst(id)
		if m == null or StringName(str(m.get(&"state"))) == &"idle":
			return
		await _wait(0.1)
		t += 0.1


func _drag_victim(id: int) -> void:
	var d := _damned()
	if d == null:
		push_error("machines_tour_probe: brak Potepionego przy pierscieniu")
		return
	await _go(d.get_global_transform() * Vector2(0, -50))
	await _wait(0.4)
	_button(true)
	await _wait(0.25)
	await _go(_center(_view(id)), 0.9)
	await _wait(0.2)
	_button(false)
	await _wait(0.1)


static func _center(c: Control) -> Vector2:
	return c.get_global_transform() * (c.size * 0.5)


func _go(to: Vector2, s := MOVE_S) -> void:
	var from := _at
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()
		_at = from.lerp(to, smoothstep(0.0, 1.0, minf(t / s, 1.0))).round()
		var e := InputEventMouseMotion.new()
		e.position = _at
		e.global_position = _at
		e.button_mask = _mask
		Input.parse_input_event(e)
	await get_tree().process_frame


func _wait(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()


func _button(down: bool, double := false) -> void:
	_mask = MOUSE_BUTTON_MASK_LEFT if down else 0
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.button_mask = _mask
	e.position = _at
	e.global_position = _at
	e.pressed = down
	e.double_click = double and down
	Input.parse_input_event(e)


func _click(double := false) -> void:
	_button(true, double)
	await get_tree().process_frame
	_button(false)
	await get_tree().process_frame
