# Sonda destylacji w Alembiku (AlembicDistillFlow, 24.12.2026) na prawdziwej grze: zakładka Alembik, naczynie dochodzi,
# samo wykłada druki, „gracz” wybiera widocznym kursorem. Wyniki prób bierze prawdziwa logika – sonda szuka tylko
# stanu strumienia `distill`, przy którym wypadają tak jak w `--script`.
# `--script=win,win,lose` – wyniki kolejnych prób (po ostatniej wygranej zbiera; puste = zbiera od razu);
# `--start=quartz|garnet|amethyst|onyx|opal`, `--amount=n`; `--still=forms|console|drum` – stoi na tym etapie i kończy.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/alembic_distill_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- \
#   --script=win,win --start=quartz [--locale=pl] [--motion=reduced]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const THINK_S := 1.4  # tyle „gracz” czyta druki
const THINK_KEYS_S := 0.8
const MOVE_S := 0.45
const TAIL_S := 1.6

var _script: PackedStringArray = []
var _start := &"quartz"
var _amount := 1
var _still := ""
var _tries := 0
var _flow: AlembicDistillFlow
var _cursor: Control
var _at := Vector2(700, 620)


func _ready() -> void:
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
				_still = v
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
	c.left_ticks = DB.balance.s_to_ticks(2.2)
	EventBus.alembic_ready.connect(_arrange)
	var at := sv.brew(sv.spawn(15))
	sv.cauldrons[at].left_ticks = DB.balance.s_to_ticks(100.0)
	Run.crystals = {&"quartz": 2, &"garnet": 1}
	_make_cursor()
	var panel := get_tree().root.find_children("*", "SidePanelJ4", true, false)[0] as SidePanelJ4
	await _wait(0.3)
	panel.tabs().open(&"alembic")
	while _flow == null:
		await get_tree().process_frame
		_flow = get_tree().root.find_child("DistillFlow", true, false) as AlembicDistillFlow
	_flow.waiting.connect(_choose)
	_flow.finished.connect(_on_finished)
	_choose("forms")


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


## „Gracz”: po namyśle klika druk albo klawisz wg scenariusza.
func _choose(kind: String) -> void:
	if _still == kind or (_still == "drum" and _tries > 0):
		await _wait(2.0)
		get_tree().quit()
		return
	await _wait(THINK_S if kind == "forms" else THINK_KEYS_S)
	var id := "more" if _tries < _script.size() else "take"
	_tries += 1
	var n: Control = _flow.forms.form(id) if kind == "forms" else _flow.console.key_node(id)
	var off := Vector2(20, 230) if kind == "forms" else Vector2(60, 8)
	await _go(n.get_global_rect().get_center() + off, true)


func _on_finished(result: String) -> void:
	print("distill: %s · kryształy %s" % [result, Run.crystals])
	await _wait(TAIL_S if result != "collect" else 3.6)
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
