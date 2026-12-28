# Sonda DOKUMENTACYJNA (Grafik, 23.12.2026): jak dziś wygląda i działa ekran Maszyn – prawdziwa gra (main.tscn),
# prawdziwa mysz (ProbeCursor), cały ekran z prawym panelem. Bez zapisu; sama kończy nagranie.
# Zasoby na start są ustawione (Krew, Dusze, kryształy, część schematów), reszta to zwykłe klikanie.
# Użycie: godot --path . res://tests/scenes/machines_tour_probe.tscn --write-movie <out>.avi --fixed-fps 60 \
#   --quit-after 9000 -- [--mode=flow|all] [--locale=pl|en]
#   flow – Piwnica → spis → karta → budowa → kryształ → fala → rozbiórka → Piwnica
#   all  – trzy kategorie spisu z kompletem schematów, na końcu komplet w Piwnicy
# Czas każdego kroku wypisuje jako `TOUR <s> <opis>`.
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const START := Vector2(1080, 880)
const MOVE_S := 0.65
const NEW_MACHINE := "exorcism_bell"
const HAVE := ["exorcism_bell"]  # tier I są od startu
const LOCKED := "relic_mill"
const WAVE_MAX_S := 60.0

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
	await _go(_center(_screen().find_child("Hit_horn_crusher", true, false)))
	await _wait(1.4)
	await _go(_center(_screen().find_child("Hit_%s" % LOCKED, true, false)))
	await _wait(1.0)
	_log("klik Maszyny bez schematu")
	await _click()
	await _wait(1.4)
	await _go(_center(_screen().find_child("Hit_%s" % NEW_MACHINE, true, false)))
	await _wait(2.0)
	_log("ZBUDUJ w spisie: %s" % NEW_MACHINE)
	await _go(_screen().build_rect(StringName(NEW_MACHINE)).get_center())
	await _wait(0.7)
	await _click()
	await _wait(5.0)
	var id := _inst(NEW_MACHINE)
	_log("dwuklik zbudowanej (id %d)" % id)
	await _open_from_floor(id)
	await _wait(2.4)
	_log("klik oprawy: zasobnik krysztalow")
	await _press("Socket_0")
	await _wait(1.0)
	for c: String in ["quartz", "opal", "garnet"]:
		await _go(_center(_panel_node("Crystal_%s" % c)))
		await _wait(1.0)
	_log("osadzenie granatu")
	await _press("Crystal_garnet")
	await _wait(2.6)
	_log("powrot do Piwnicy (klik zebatki)")
	await _tab()
	await _wait(1.2)
	_log("fala: %s" % GameAPI.decide({"id": PhaseSystem.ACTION_START_WAVE}).get("ok"))
	await _until_break()
	_log("po fali, Krew %d" % Run.blood)
	await _wait(3.0)
	await _open_from_floor(id)
	await _wait(1.8)
	_log("klik Rozbierz, TAK")
	await _press("Field", 0.5)
	await _wait(1.2)
	await _press("Yes", 0.5)
	await _wait(2.6)
	_log("po rozbiorce: Maszyny %s, krysztaly %s" % [str(_defs()), str(Run.snapshot()["crystals"])])
	_log("Piwnica bez Maszyny")
	await _wait(2.4)


# --- wszystkie Maszyny ----------------------------------------------------------------------------------------------

func _tour_all() -> void:
	_log("klik zebatki")
	await _wait(0.8)
	await _tab()
	_log("spis z kompletem schematow")
	await _wait(2.6)
	for f: StringName in MachinesScreen.FAMS:
		_log("kategoria %s" % f)
		await _go(_center(_screen().family_tab(f)))
		await _wait(0.3)
		await _click()
		await _wait(3.0)
	_log("wszystkie w Piwnicy")
	Run.slots_total = maxi(Run.slots_total, Run.floor_sys.max_slots())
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


## Do przerwy po fali (najwyżej WAVE_MAX_S).
func _until_break() -> void:
	var t := 0.0
	while Run.is_alive and Run.phase.phase == PhaseSystem.WAVE and t < WAVE_MAX_S:
		await _wait(0.2)
		t += 0.2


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
