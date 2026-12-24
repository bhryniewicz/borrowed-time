# Destylacja w Alembiku na prawdziwej grze i logice (AlembicDistillFlow): naczynie robi się gotowe, „gracz” klika je
# widocznym kursorem i naciska klawisze maszyny. Sonda szuka tylko stanu strumienia `distill`, przy którym wyniki prób
# wypadają tak jak w `--script`.
# `--script=win,win,lose` – wyniki kolejnych prób (po ostatniej wygranej bierze; puste = bierze pierwszy kryształ);
# `--start=quartz|garnet|amethyst|onyx|opal`, `--amount=n`; `--still=n` – po n-tym losowaniu wskazuje klawisz i kończy;
# `--keys` – sama plansza stanów klawiszy ×3 (zwykły, wskazany, wciśnięty, zablokowany);
# `--tip=take|more` – przy `--still` wskazuje ten klawisz i czeka na dymek; `--long` – film: drugie naczynie dochodzi
# na oczach gracza;
# `--locale=pl|en`, `--motion=reduced`.
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const THINK_S := 0.8
const MOVE_S := 0.45
const LOOK_S := 0.8  # chwila Piwnicy przed wejściem w zakładkę
const TAIL_S := 1.6
const SHEET_K := 3.0
const RUSH_S := 3.5
const TIP_S := 1.6
const RUSH_FROM := 0.6

var _script: PackedStringArray = []
var _start := &"quartz"
var _amount := 1
var _still := 0
var _tip := "more"
var _rush := false  # naczynie dochodzi w RUSH_S od RUSH_FROM pozostałego czasu
var _tries := 0
var _flow: AlembicDistillFlow
var _cursor: Control
var _at := Vector2(700, 620)


func _ready() -> void:
	if "--keys" in OS.get_cmdline_user_args():
		_sheet()
		return
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--script":
				_script = v.split(",", false)
			"--start":
				_start = StringName(v)
			"--amount":
				_amount = int(v)
			"--locale":
				TranslationServer.set_locale(v)
			"--motion":
				Settings.reduce_motion = v == "reduced"
			"--still":
				_still = int(v)
			"--tip":
				_tip = v
			"--long":
				_rush = true
	Settings.persist = false
	Save.enabled = false
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _run() -> void:
	GameAPI.start_life({"seed": 1})
	Run.sand_ticks = DB.balance.s_to_ticks(900.0)
	Run.souls = 480
	var sv := Run.survivors
	for i in 2:
		GameAPI.decide({"id": "alembic_buy_cauldron", "params": {}})
	sv.brew(sv.spawn(15))
	var c := sv.cauldrons[0]
	c.result = _start
	c.left_ticks = int(c.total_ticks * RUSH_FROM) if _rush else DB.balance.s_to_ticks(1.2)
	get_viewport().gui_embed_subwindows = true  # dymki silnika na filmie
	EventBus.alembic_ready.connect(_arrange)
	var at := sv.brew(sv.spawn(15))
	sv.cauldrons[at].left_ticks = DB.balance.s_to_ticks(100.0)
	Run.crystals = {&"quartz": 2, &"garnet": 1}
	_make_cursor()
	var panel := get_tree().root.find_children("*", "SidePanelJ4", true, false)[0] as SidePanelJ4
	await _wait(LOOK_S)
	panel.tabs().open(&"alembic")
	var slot := get_tree().root.find_child("Chamber_0", true, false) as AlembicSlot
	while slot._state() != "ready":
		await get_tree().process_frame
	await _wait(0.4)
	await _go(slot.get_global_rect().get_center(), true)
	while _flow == null:
		await get_tree().process_frame
		_flow = get_tree().root.find_child("DistillFlow", true, false) as AlembicDistillFlow
	_flow.waiting.connect(_choose)
	_flow.finished.connect(_on_finished)


func _process(delta: float) -> void:
	if _rush and Run.is_alive and not Run.survivors.cauldrons.is_empty():
		var c := Run.survivors.cauldrons[0]
		if c.left_ticks > 1 and get_tree().root.find_child("Chamber_0", true, false) != null:
			c.left_ticks = maxi(1, c.left_ticks - int(ceilf(c.total_ticks * RUSH_FROM * delta / RUSH_S)))


## Naczynie gotowe: podstawiony kryształ i taki stan strumienia, że próby wypadną wg scenariusza.
func _arrange(_p: Dictionary) -> void:
	EventBus.alembic_ready.disconnect(_arrange)
	var c := Run.survivors.cauldrons[0]
	c.result = _start
	c.amount = _amount
	var rng := Rng.stream(AlembicDistill.STREAM)
	for s in 200000:
		rng.seed = s
		AlembicDistill.roll_next(c)
		var from := rng.state
		if _fits(c):
			rng.state = from
			return
	push_error("alembic_distill_probe: brak ziarna dla %s" % _script)


func _fits(c: SurvivorSystem.Cauldron) -> bool:
	var t := SurvivorSystem.Cauldron.new()
	t.result = c.result
	t.next_result = c.next_result
	for want in _script:
		if Rng.roll(AlembicDistill.STREAM, AlembicDistill.chance(t.level)) != (want == "win"):
			return false
		if want == "win":
			t.level += 1
			t.result = t.next_result
			AlembicDistill.roll_next(t)
	return true


## „Gracz”: po namyśle naciska klawisz wg scenariusza.
func _choose() -> void:
	_tries += 1
	if _still == _tries:
		await _go(_flow.keys().key(_tip).get_global_rect().get_center() + Vector2(30, 12), false)
		await _wait(1.5)
		get_tree().quit()
		return
	await _wait(THINK_S)
	var pad := _flow.keys().key("more" if _tries <= _script.size() else "take")
	if _rush:  # najpierw chwila na dymek
		await _go(pad.get_global_rect().get_center() + Vector2(30, 12), false)
		await _wait(TIP_S)
	await _go(pad.get_global_rect().get_center() + Vector2(30, 12), true)


func _sheet() -> void:
	RenderingServer.set_default_clear_color(Pal.VOID)
	for i in 4:
		var row := AlembicDistillKeys.new()
		row.scale = Vector2.ONE * SHEET_K
		row.position = Vector2(1080, 135 + 270 * i) - Vector2(0, AlembicDistillKeys.KEY_AT[0].y * SHEET_K)
		row.position.x -= AlembicDistillKeys.KEY_AT[0].x * SHEET_K
		add_child(row)
		for id: String in AlembicDistillKeys.IDS:
			var pad := row.key(id)
			pad.on = i < 3
			pad.lit = i == 1 or i == 2
			if i == 2:
				pad._down = 1e9
			pad._look()


func _on_finished(result: String) -> void:
	print("distill: %s · kryształy %s" % [result, Run.crystals])
	await _wait(TAIL_S)
	get_tree().quit()


# --- widoczny kursor (na filmie) ------------------------------------------------------------------------------------

func _make_cursor() -> void:
	var l := CanvasLayer.new()
	l.layer = 100
	add_child(l)
	_cursor = Control.new()
	_cursor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cursor.position = _at
	_cursor.draw.connect(func() -> void:
		var p := PackedVector2Array([Vector2.ZERO, Vector2(0, 27), Vector2(7, 21), Vector2(12, 32), Vector2(17, 30),
			Vector2(12, 19), Vector2(21, 19)])
		_cursor.draw_colored_polygon(p, Pal.BONE)
		p.append(Vector2.ZERO)
		_cursor.draw_polyline(p, Pal.INK, 2.0))
	l.add_child(_cursor)


func _go(to: Vector2, click: bool) -> void:
	var from := _at
	var t := 0.0
	while t < MOVE_S:
		t += get_process_delta_time()
		var k := smoothstep(0.0, 1.0, t / MOVE_S)
		_at = from.lerp(to, k).round()
		_cursor.position = _at
		var m := InputEventMouseMotion.new()
		m.position = _at
		m.global_position = _at
		Input.parse_input_event(m)
		await get_tree().process_frame
	if not click:
		return
	await _wait(0.18)
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = _at
		e.global_position = _at
		e.pressed = down
		Input.parse_input_event(e)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
