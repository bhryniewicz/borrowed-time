# Sonda mocy klasy (Grafik, 18.12.2026): prawdziwa gra (main.tscn) i prawdziwa logika (ReelClassPower przez
# GameAPI). Dla każdej postaci: nowe życie z tą postacią (ładunek skrócony nadpisaniem balansu
# `reels.class_power.<id>.max`), spiny wajchą aż czaszka się naładuje (pierwsze spiny przewijane bez animacji),
# najechanie i klik w czaszkę sztucznym kursorem (wstrzyknięte zdarzenia myszy), efekt na maszynie; Zegarmistrz –
# wybór kolumny; postacie z efektem uzbrajanym – jeszcze jedno pociągnięcie. Na początku klik w nienaładowaną
# czaszkę (odmowa). Kadry `--shots=<katalog>` (PNG w kluczowych chwilach).
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/panel_crest_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- [--only=gambler]
#   [--shots=<dir>] [--motion=reduced] [--seeds=gambler:7,penitent:5] (inne ziarna życia)
#   [--extra=gambler:9] (po wszystkich – dodatkowe życie tej postaci z ziarnem, np. przegrana Va banque)
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const CHARS: Array[String] = ["condemned", "butcher", "clockmaker", "gambler", "penitent"]
const MAXES := {"condemned": 2, "butcher": 1, "clockmaker": 2, "gambler": 1, "penitent": 1}
const SEEDS := {"condemned": 3, "butcher": 19, "clockmaker": 2, "gambler": 4, "penitent": 1}
const REST := Vector2(1240, 640)

var _panel: SidePanelJ4
var _cursor: Node2D
var _down := false
var _only := ""
var _shots := ""
var _seeds := SEEDS.duplicate()
var _extra: Array = []  # [[postać, ziarno]]


func _ready() -> void:
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
	for a in OS.get_cmdline_user_args():
		if a == "--motion=reduced":
			Settings.reduce_motion = true
		elif a.begins_with("--only="):
			_only = a.get_slice("=", 1)
		elif a.begins_with("--shots="):
			_shots = a.get_slice("=", 1)
		elif a.begins_with("--seeds=") or a.begins_with("--extra="):
			for kv in a.get_slice("=", 1).split(","):
				if a.begins_with("--seeds="):
					_seeds[kv.get_slice(":", 0)] = int(kv.get_slice(":", 1))
				else:
					_extra.append([kv.get_slice(":", 0), int(kv.get_slice(":", 1))])
	EventBus.reels_class_power_resolved.connect(func(p: Dictionary) -> void: print("probe: resolved %s" % p))
	Save.enabled = false
	Settings.persist = false
	Meta.tutorial_flags = {}
	add_child(MAIN.instantiate())
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	_cursor = Node2D.new()
	_cursor.position = REST
	_cursor.draw.connect(_draw_cursor)
	layer.add_child(_cursor)
	_run.call_deferred()


func _process(_d: float) -> void:
	if Engine.get_process_frames() % 10 == 0:
		for n in find_children("*", "Control", true, false):
			if n is TutorialHint:
				(n as CanvasItem).visible = false


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _run() -> void:
	await _wait(0.2)
	_panel = _find(get_tree().root)
	var first := true
	for id in CHARS:
		if _only != "" and id != _only:
			continue
		await _life(id, first)
		first = false
	for ex: Array in _extra:
		_seeds[ex[0]] = ex[1]
		await _life(ex[0], false)
	await _wait(0.6)
	get_tree().quit()


func _life(id: String, deny: bool) -> void:
	GameAPI.start_life({"seed": int(_seeds[id]), "character": id,
		"overrides": {"reels.class_power.%s.max" % id: int(MAXES[id])}})
	for a in GameAPI.available_actions():
		if a["id"] == &"skip_tutorial" and bool(a.get("enabled", false)):
			GameAPI.decide({"id": "skip_tutorial", "params": a.get("params", {})})
	Run.sand_ticks = DB.balance.s_to_ticks(1800.0)
	print("probe: %s %s" % [id, _cp()])
	await _wait(0.8)
	if deny:  # klik w nienaładowaną czaszkę – drżenie + powód
		await _move_to(_skull(), 0.5)
		await _wait(0.5)
		await _click()
		await _wait(1.2)
		_shot("deny")
	# ładowanie: przewijanie do max − 1, potem animowane spiny (maks. 3), reszta przewijana
	var guard := 0
	while int(_cp().get("charge", 0)) < int(_cp().get("max", 1)) - 1 and guard < 200:
		guard += 1
		_fast_spin()
	var anim := 0
	while not bool(_cp().get("ready", false)) and anim < 3:
		anim += 1
		await _spin_animated()
	guard = 0
	while not bool(_cp().get("ready", false)) and guard < 200:
		guard += 1
		_fast_spin()
	if id == "gambler":  # va banque potrzebuje wygranej z ostatniego spinu
		guard = 0
		while not _enabled() and guard < 200:
			guard += 1
			_fast_spin()
	print("probe: %s ready %s" % [id, _cp()])
	await _wait(1.2)  # gotowa bez kursora – spokojny puls oczu
	_shot("%s_ready_idle" % id)
	await _move_to(_skull(), 0.5)
	await _wait(1.4)
	_shot("%s_ready" % id)
	await _click()
	if id == "clockmaker":
		await _wait(0.5)
		await _move_to(_col_center(1), 0.45)
		await _wait(0.7)
		_shot("%s_pick" % id)
		await _click()
		await _wait(0.75)
		_shot("%s_rewind" % id)
		await _wait_play()
		await _wait(0.8)
	elif id == "gambler":
		await _wait(0.5)
		_shot("%s_flip" % id)
		await _wait(1.25)
		_shot("%s_result" % id)
		await _wait(1.8)
	else:
		await _wait(0.45)
		_shot("%s_shout" % id)
		await _move_to(REST, 0.4)
		await _wait(0.8)
		_shot("%s_armed" % id)
		await _wait(0.3)
		await _spin_animated(id == "butcher")
		await _wait(2.2 if id == "penitent" else 0.6)  # Pokutnik: ziarna wracają do licznika po zatrzymaniu bębnów
	await _move_to(REST, 0.3)


func _cp() -> Dictionary:
	return (Run.snapshot().get("reels", {}) as Dictionary).get("class_power", {}) if Run.is_alive else {}


func _enabled() -> bool:
	for a in GameAPI.available_actions():
		if a["id"] == &"reels_class_power" and bool(a.get("enabled", false)):
			return true
	return false


func _fast_spin() -> void:
	var rm := Settings.reduce_motion
	Settings.reduce_motion = true
	for a in GameAPI.available_actions():
		if a["id"] == &"pull_lever" and bool(a.get("enabled", false)):
			GameAPI.decide({"id": "pull_lever", "params": a.get("params", {})})
			break
	if Run.reels.survivor_pending > 0:  # Ocaleni z automatu – pierwsza dostępna opcja
		for a in GameAPI.available_actions():
			if a["id"] == &"reels_survivor_pick" and bool(a.get("enabled", false)):
				GameAPI.decide({"id": "reels_survivor_pick", "params": a.get("params", {})})
				break
	_panel.reels().skip_play()
	Settings.reduce_motion = rm


## Pociągnięcie wajchy kursorem i czekanie na koniec pokazu (`shot_mid` – kadr przy wypłacie).
func _spin_animated(shot_mid := false) -> void:
	var lv := _panel.lever()
	var knob := lv.get_global_transform_with_canvas() * (SidePanelSlots.rect("lever_knob_c").position
		- SidePanelSlots.rect("lever").position)
	await _move_to(knob, 0.4)
	await _click()
	await _move_to(REST, 0.5)
	if shot_mid:
		await _wait(1.6)
		_shot("payout")
	await _wait_play()
	await _wait(0.3)
	if Run.reels.survivor_pending > 0:
		for a in GameAPI.available_actions():
			if a["id"] == &"reels_survivor_pick" and bool(a.get("enabled", false)):
				GameAPI.decide({"id": "reels_survivor_pick", "params": a.get("params", {})})
				break
		await _wait(0.5)


func _wait_play() -> void:
	var g := 0
	while (_panel.reels().busy() or _panel.lever().is_moving()) and g < 900:
		g += 1
		await get_tree().process_frame


func _skull() -> Vector2:
	return _panel.get_global_transform_with_canvas() * PanelCrest.SKULL_C


func _col_center(c: int) -> Vector2:
	return _panel.get_global_transform_with_canvas() * _panel.reels().column_rect(c).get_center()


func _move_to(p: Vector2, s: float) -> void:
	var from := _cursor.position
	var t := 0.0
	while t < s:
		t += get_process_delta_time()
		var x := clampf(t / s, 0.0, 1.0)
		_move(from.lerp(p, 1.0 - pow(1.0 - x, 3.0)))
		await get_tree().process_frame


func _move(p: Vector2) -> void:
	_cursor.position = p
	_cursor.queue_redraw()
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	Input.parse_input_event(e)


func _click() -> void:
	for down: bool in [true, false]:
		_down = down
		_cursor.queue_redraw()
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = _cursor.position
		e.global_position = _cursor.position
		Input.parse_input_event(e)
		await _wait(0.1)


func _shot(n: String) -> void:
	if _shots == "":
		return
	var img := get_viewport().get_texture().get_image()
	img.save_png("%s/moc_klasy_%s.png" % [_shots, n])


func _draw_cursor() -> void:
	var d := Vector2(2, 2) if _down else Vector2.ZERO
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(0, 30), Vector2(8, 23), Vector2(13, 34), Vector2(18, 32),
		Vector2(13, 21), Vector2(23, 21)])
	var outer := PackedVector2Array()
	for p in pts:
		outer.append(p + d)
	var g := Geometry2D.offset_polygon(outer, 3.0)
	_cursor.draw_colored_polygon(g[0] if not g.is_empty() else outer, Pal.INK)
	_cursor.draw_colored_polygon(outer, Pal.BONE)


func _find(n: Node) -> SidePanelJ4:
	if n is SidePanelJ4:
		return n
	for c in n.get_children():
		var r := _find(c)
		if r != null:
			return r
	return null
