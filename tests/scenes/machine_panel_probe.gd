# Sonda PANELU MASZYNY (Grafik 23.12.2026): prawdziwa gra (main.tscn) i prawdziwa mysz – zębatka → spis → klik
# w Maszynę → panel. Bez zapisu Meta, bez samouczka.
# Użycie: godot --path . res://tests/scenes/machine_panel_probe.tscn --write-movie <out> --fixed-fps 5|30 \
#   --quit-after N -- [opcje]
#   --machine=<id>  Maszyna (domyślnie iron_maiden; brak schematu w ręku – panel niedostępnej), --list – tylko spis
#                   z najechaniem na nią, --none – spis bez najechania
#   --built=1       stoi w Piwnicy (panel stojącej sztuki), --floor=1 – otwarta dwuklikiem na posadzce
#   --stand=a,b     dodatkowe stojące Maszyny, --have=a,b – schematy w ręku, --blood=n – zapas Krwi
#   --crystals=quartz:2,garnet:1   zapas, --preset=<id> – kryształ już osadzony, --pick=<id> – wzięty z zasobnika
#   --insert=1      włożenie pierwszego kryształu z listy, --next=1 – następna Maszyna, --build=1 – stempel
#   --film=1        całość po kolei: spis → panel stojącej → kryształ → sąsiednia → spis → druga → stempel → Piwnica
#   --locale=pl|en, --motion=reduced
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const START := Vector2(1100, 900)

var _o := {"machine": "iron_maiden", "blood": "900"}
var _c: Control
var _at := START
var _film := false


func _ready() -> void:
	Settings.persist = false
	Save.enabled = false
	for a in OS.get_cmdline_user_args():
		_o[a.trim_prefix("--").get_slice("=", 0)] = a.get_slice("=", 1) if "=" in a else "1"
	if _o.has("locale"):
		Settings.set_value(&"locale", _o["locale"])
	if _o.get("motion", "") == "reduced":
		Settings.set_value(&"reduce_motion", true)
	_film = _o.has("film")
	var main := MAIN.instantiate()
	(main.get_node("Debug") as CanvasLayer).visible = false
	add_child(main)
	_run.call_deferred()


func _list(key: String) -> PackedStringArray:
	return str(_o.get(key, "")).split(",", false)


func _setup() -> void:
	GameAPI.start_life({"seed": 3})
	Run.earn(&"blood", int(_o["blood"]), &"probe")
	Run.earn(&"souls", 100, &"probe")
	for id in _list("have"):
		Run.schematics.grant(StringName(id), &"debug")
	var stand := _list("stand")
	if _o.has("built"):
		stand.append(str(_o["machine"]))
	for id in stand:
		Run.schematics.grant(StringName(id), &"debug")
		if not Run.machines.instances.any(func(m: Object) -> bool: return m.get(&"def_id") == StringName(id)):
			Run.machines.build(StringName(id), true)
	for c in _list("crystals"):
		Run.add_crystal(StringName(c.get_slice(":", 0)), int(c.get_slice(":", 1)), &"probe")
	if _o.has("preset"):
		Run.add_crystal(StringName(str(_o["preset"])), 1, &"probe")
		GameAPI.decide({"id": "insert_crystal", "params": {"machine": _inst(_o["machine"]), "crystal": _o["preset"]}})
	var seen: Array = []
	for n: Dictionary in (Run.snapshot().get("schematics", {}) as Dictionary).get("nodes", []):
		seen.append(str(n.get("id", "")))
	GameAPI.decide({"id": "schematics_mark_seen", "params": {"ids": seen}})


func _inst(id: String) -> int:
	for m in Run.machines.instances:
		if m.def_id == StringName(id):
			return m.id
	return -1


func _run() -> void:
	_setup()
	await get_tree().process_frame
	if _film:
		var layer := CanvasLayer.new()
		layer.layer = 60
		add_child(layer)
		_c = PanelProbeCursor.new()
		_c.position = START
		layer.add_child(_c)
		await _wait(0.8)
	if _o.has("floor"):
		await _open_from_floor()
	else:
		var tabs := find_children("*", "PanelTabs", true, false)[0] as PanelTabs
		await _go(tabs.button(&"machines").get_global_rect().get_center())
		await _click()
	await _wait(1.0)
	if _o.has("none"):
		return
	if not _o.has("floor"):
		await _go(_slot_center(str(_o["machine"]), _o.has("built")))
		await _wait(0.6)
		if _o.has("list"):
			return
		await _click()
	await _wait(2.6 if _film else 1.6)
	if _o.has("pick"):
		await _press_node("Crystal_%s" % _o["pick"])
	if _o.has("insert"):
		await _press_node("Crystal_%s" % str(_list("crystals")[0]).get_slice(":", 0))
		await _wait(0.8)
		await _press_node("Socket_0")
		await _wait(1.8)
	if _o.has("next"):
		await _press_node("StepNext")
		await _wait(2.4)
	if _film:
		await _press_node("Back")
		await _wait(1.0)
		await _go(_slot_center(str(_o.get("second", "blood_jar")), false))
		await _wait(0.5)
		await _click()
		await _wait(2.6)
	if _o.has("build") or _film:
		var n := Run.machines.instances.size()
		await _press_node("Build")
		await _wait(4.0)
		print("PROBE_PANEL machines ", n, " -> ", Run.machines.instances.size())
	print("PROBE_PANEL crystal=", Run.snapshot()["machines"].map(func(m: Dictionary) -> String:
		return "%s:%s" % [m["def"], m.get("crystal", "")]))
	if _film:
		get_tree().quit()


func _open_from_floor() -> void:
	await _wait(1.0)
	var fv := find_child("Floor", true, false) as FloorView
	var v := fv.view(_inst(str(_o["machine"])))
	await _go(v.get_global_rect().get_center())
	await _click()
	await _click(true)


func _screen() -> MachinesScreen:
	return get_tree().root.find_child("MachinesScreen", true, false) as MachinesScreen


func _slot_center(id: String, built: bool) -> Vector2:
	var ms := _screen()
	var s := ms.find_child(("Cell_%d" % _inst(id)) if built else ("Hit_%s" % id), true, false) as Control
	return s.get_global_rect().get_center()


func _press_node(id: String) -> void:
	var n := _screen().panel().find_child(id, true, false) as Control
	if n == null:
		push_error("machine_panel_probe: brak %s" % id)
		return
	await _go(n.get_global_rect().get_center())
	await _wait(0.3)
	await _click()


func _go(to: Vector2) -> void:
	var from := _at
	var t := 0.0
	while _film and t < 0.55:
		await get_tree().process_frame
		t += get_process_delta_time()
		_motion(from.lerp(to, smoothstep(0.0, 1.0, minf(t / 0.55, 1.0))).round())
	_motion(to)
	await get_tree().process_frame


func _motion(at: Vector2) -> void:
	_at = at
	if _c != null:
		_c.position = at
	var e := InputEventMouseMotion.new()
	e.position = at
	e.global_position = at
	Input.parse_input_event(e)


func _wait(s: float) -> void:
	var t := 0.0
	while t < s:
		await get_tree().process_frame
		t += get_process_delta_time()


func _click(double := false) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = _at
		e.global_position = _at
		e.pressed = down
		e.double_click = double and down
		Input.parse_input_event(e)
		await get_tree().process_frame


## Pikselowa strzałka kursora (tylko film sondy): bone z obrysem void, ×3.
class PanelProbeCursor extends Control:
	const ROWS := ["X", "XX", "XOX", "XOOX", "XOOOX", "XOOOOX", "XOOOOOX", "XOOOXXXX", "XOXOX", "XX XOX", "X  XOX",
		"    XX"]

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _draw() -> void:
		for y in ROWS.size():
			var r: String = ROWS[y]
			for x in r.length():
				if r[x] == "X":
					draw_rect(Rect2(x * 3, y * 3, 3, 3), Pal.VOID)
				elif r[x] == "O":
					draw_rect(Rect2(x * 3, y * 3, 3, 3), Pal.BONE)
