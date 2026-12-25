# Sonda PANELU STOJĄCEJ MASZYNY (Grafik 27.12.2026): prawdziwa gra (main.tscn) i prawdziwa mysz – dwuklik Maszyny na
# posadzce (albo --tab: zębatka → spis → karteczka „stoi: n”) → panel. Bez zapisu Meta, bez samouczka.
# Użycie: godot --path . res://tests/scenes/machine_panel_probe.tscn --write-movie <out> --fixed-fps 5|30|60 \
#   --quit-after N -- [opcje]
#   --machine=<id>  Maszyna (domyślnie iron_maiden; stoi), --stand=a,b – dodatkowe stojące Maszyny
#   --slots=n       tyle gniazd kryształu ma ta Maszyna (podmiana w pamięci, tylko sonda)
#   --crystals=quartz:2,garnet:1   zapas, --preset=a,b – kryształy już osadzone, --cycles=n – licznik i ostatni łup
#   --open=1        klik w pierwszą wolną oprawę (zasobnik), --hover=<id> – wskazany kryształ, --insert=<id> – osadzony
#   --next=n        n razy strzałka w prawo, --wait=s – czas po ostatniej (kadry przejścia: --burst=<katalog>)
#   --point=<węzeł> kursor nad węzłem karty (Next, Prev, Back, Field, Yes, No), --held=1 – wciśnięty
#   --ask=1         pytanie o rozbiórkę, --arrows=top – strzałki nad Maszyną (tylko porównanie)
#   --film=1        całość: wejście → oprawa → zasobnik → kryształ → zajęta oprawa → sąsiednia → kryształ → wyjście
#   --tour=1        wejście → strzałka w prawo → powrót do Piwnicy → karta z posadzki → rozbiórka → Piwnica
#                   (klatki kroków w dzienniku: PROBE_AT)
#   --shot=<png>    zapis ostatniej klatki i koniec (bez --write-movie, z --fixed-fps)
#   --phase – życie z pętlą piętra (pułapki mają życie)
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
	_film = _o.has("film") or _o.has("tour")
	var main := MAIN.instantiate()
	(main.get_node("Debug") as CanvasLayer).visible = false
	add_child(main)
	_run.call_deferred()


func _list(key: String) -> PackedStringArray:
	return str(_o.get(key, "")).split(",", false)


func _setup() -> void:
	GameAPI.start_life({"seed": 3, "overrides": {"phase.enabled": true} if _o.has("phase") else {}})
	Run.earn(&"blood", int(_o["blood"]), &"probe")
	Run.earn(&"souls", 100, &"probe")
	if _o.has("slots"):
		(DB.machine(StringName(str(_o["machine"]))) as MachineDef).crystal_slots = int(_o["slots"])
	var stand := _list("stand")
	stand.append(str(_o["machine"]))
	for id in stand:
		Run.schematics.grant(StringName(id), &"debug")
		if not Run.machines.instances.any(func(m: Object) -> bool: return m.get(&"def_id") == StringName(id)):
			Run.machines.build(StringName(id), true)
	for c in _list("crystals"):
		Run.add_crystal(StringName(c.get_slice(":", 0)), int(c.get_slice(":", 1)), &"probe")
	for c in _list("preset"):
		Run.add_crystal(StringName(c), 1, &"probe")
		GameAPI.decide({"id": "insert_crystal", "params": {"machine": _inst(_o["machine"]), "crystal": c}})
	if _o.has("cycles"):
		var m := Run.machines.get_inst(_inst(_o["machine"]))
		m.cycles = int(_o["cycles"])
		m.last_loot = {"blood": 14, "souls": 0} if m.family != &"penance" else {"souls": 9}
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
	if _o.has("tab"):
		var tabs := find_children("*", "PanelTabs", true, false)[0] as PanelTabs
		await _go(tabs.button(&"machines").get_global_rect().get_center())
		await _click()
		await _wait(1.0)
		var id := StringName(str(_o["machine"]))
		_screen().pick((DB.machine(id) as MachineDef).family)
		await _wait(0.6)
		for i in 2:  # najechany druk się unosi – kursor poprawia się na karteczkę
			await _go((_screen().slot(id).get(&"_tag") as Control).get_global_rect().get_center())
			await _wait(0.3)
		_mark("spis")
		await _click()
	else:
		await _open_from_floor()
	await _wait(2.2 if _film else 1.8)
	if _o.has("tour"):
		await _play_tour()
		return
	if _film:
		await _play_film()
		return
	if _o.get("arrows", "") == "top":
		for c: Control in _node("Nav").get_children():
			c.position = Vector2(56.0 if c.name == &"Next" else -56.0, -262) - c.size * 0.5
	var sockets := _screen().panel().sheet().sockets
	if _o.has("open") or _o.has("hover") or _o.has("insert"):
		await _press_node("Socket_%d" % maxi(sockets.next_free(), 0))
		await _wait(0.8)
	if _o.has("hover"):
		await _go(_node("Crystal_%s" % _o["hover"]).get_global_rect().get_center())
	if _o.has("insert"):
		await _press_node("Crystal_%s" % _o["insert"])
		await _wait(1.8)
		await _go(START)
	if _o.has("next"):
		for i in int(_o["next"]) - 1:
			await _press_node("Next")
			await _wait(0.6)
		await _press_node("Next")
		if _o.has("burst"):
			await _burst(str(_o["burst"]))
		await _wait(float(_o.get("wait", "1.0")))
	if _o.has("ask"):
		await _press_node("Field")
		await _go(START)
	if _o.has("point"):
		await _go(_node(str(_o["point"])).get_global_rect().get_center())
		if _o.has("held"):
			_button(true)
	print("PROBE_PANEL ", _state())
	if _o.has("shot"):
		await _wait(0.4)
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(str(_o["shot"]))
		get_tree().quit()


func _play_film() -> void:
	var ids := _list("crystals")
	await _press_node("Socket_0")
	await _wait(0.9)
	await _press_node("Crystal_%s" % ids[0].get_slice(":", 0))
	await _wait(2.6)
	await _press_node("Socket_0")  # zajęta: na stałe
	await _wait(2.2)
	await _key(KEY_ESCAPE)
	await _wait(0.8)
	await _press_node("Next")
	await _wait(1.8)
	await _press_node("Socket_0")
	await _wait(0.8)
	await _press_node("Crystal_%s" % ids[1].get_slice(":", 0))
	await _wait(2.4)
	await _press_node("Back")
	await _wait(1.6)
	print("PROBE_PANEL ", _state())
	get_tree().quit()


func _state() -> Array:
	return Run.snapshot()["machines"].map(func(m: Dictionary) -> String: return "%s:%s" % [m["def"], m["crystals"]])


func _node(id: String) -> Control:
	return _screen().panel().sheet().find_child(id, true, false) as Control if id.begins_with("Socket") \
		else _screen().panel().find_child(id, true, false) as Control


func _play_tour() -> void:
	await _press_node("Next")
	await _wait(1.3)
	_mark("karta")
	await _press_node("Back")
	_mark("powrot")
	await _wait(1.8)
	_mark("piwnica")
	await _open_from_floor()
	await _wait(2.2)
	await _press_node("Field")
	await _wait(0.8)
	_mark("pytanie")
	await _press_node("Yes")
	_mark("tak")
	await _wait(2.4)
	_mark("piwnica po rozbiorce")
	print("PROBE_PANEL ", _state())
	get_tree().quit()


func _mark(what: String) -> void:
	var tabs := find_children("*", "PanelTabs", true, false)[0] as PanelTabs
	print("PROBE_AT %d %s | zakladka '%s', pauzy %s" % [Engine.get_frames_drawn(), what, tabs.open_tab,
		Hourglass.pause_reasons()])


## Kolejne klatki przejścia (30 na sekundę przy --fixed-fps 30).
func _burst(dir: String) -> void:
	for i in 14:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s/f%02d.png" % [dir, i])


func _key(code: Key) -> void:
	for down: bool in [true, false]:
		var e := InputEventKey.new()
		e.keycode = code
		e.physical_keycode = code
		e.pressed = down
		Input.parse_input_event(e)
		await get_tree().process_frame


func _open_from_floor() -> void:
	await _wait(1.0)
	var fv := find_child("Floor", true, false) as FloorView
	var v := fv.view(_inst(str(_o["machine"])))
	await _go(v.get_global_rect().get_center())
	await _click()
	await _click(true)


func _screen() -> MachinesScreen:
	return get_tree().root.find_child("MachinesScreen", true, false) as MachinesScreen


func _press_node(id: String) -> void:
	var n := _node(id)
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
		_button(down, double)
		await get_tree().process_frame


func _button(down: bool, double := false) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.position = _at
	e.global_position = _at
	e.pressed = down
	e.double_click = double and down
	Input.parse_input_event(e)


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
