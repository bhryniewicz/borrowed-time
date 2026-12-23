# Sonda PROPOZYCJI „hazard w Alembiku” (AlembicDistillFlow, 23.12.2026): prawdziwa gra, zakładka Alembik i gotowe naczynie;
# klik w nie zamiast od razu wydawać wynik otwiera wybór: odbierz albo destyluj dalej (wielki bęben na automacie).
# Szanse, strata i kolejność wyników są tylko tutaj (nie balans, nie wpięte w grę).
# `--mode=a|b` – druki za każdym razem / klawisze pod bębnem; `--script=win,win,lose` – wymuszone wyniki kolejnych prób,
# po ostatniej wygranej odbiór; `--start=souls|quartz|garnet|onyx|opal`; `--glow=1` – sam rozbłysk ikony zakładki
# (ekran Maszyn w tle, zakładka Alembik zamknięta); `--still=forms|console|spin` – zrzut: stoi na danym etapie.
# Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/alembic_distill_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- \
#   --mode=a --script=win,win --start=quartz [--locale=pl] [--motion=reduced]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const ODDS: Array[int] = [50, 35, 22, 12]
const LEVELS: Array[String] = ["souls", "quartz", "garnet", "onyx", "opal"]
const THINK_S := 1.25  # tyle „gracz” czyta druki
const THINK_B_S := 0.75
const MOVE_S := 0.45
const TAIL_S := 1.0

var _mode := "a"
var _script: PackedStringArray = ["win", "win", "lose"]
var _start := "quartz"
var _glow := false
var _still := ""
var _tries := 0
var _flow: AlembicDistillFlow
var _screen: AlembicTabScreen
var _cursor: Control
var _at := Vector2(700, 620)


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		match a.get_slice("=", 0):
			"--mode":
				_mode = v
			"--script":
				_script = v.split(",", false)
			"--start":
				_start = v
			"--locale":
				TranslationServer.set_locale(v)
			"--motion":
				Settings.reduce_motion = v == "reduced"
			"--glow":
				_glow = v == "1"
			"--still":
				_still = v
	Settings.persist = false
	Save.enabled = false
	add_child(MAIN.instantiate())
	_run.call_deferred()


func _run() -> void:
	GameAPI.start_life({"seed": 1})
	Run.sand_ticks = DB.balance.s_to_ticks(3600.0)
	Run.souls = 480
	var sv := Run.survivors
	for i in 2:
		GameAPI.decide({"id": "alembic_buy_cauldron", "params": {}})
	sv.brew(sv.spawn(15))
	sv.cauldrons[0].left_ticks = 1
	sv.tick(1)
	sv.cauldrons[0].result = &"souls_x3" if _start == "souls" else StringName(_start)
	var at := sv.brew(sv.spawn(15))
	sv.cauldrons[at].left_ticks = DB.balance.s_to_ticks(100.0)
	Run.crystals = {&"quartz": 2, &"garnet": 1}
	_make_cursor()
	var panel := get_tree().root.find_children("*", "SidePanelJ4", true, false)[0] as SidePanelJ4
	var tab := panel.tabs().button(&"alembic")
	AlembicTabGlow.attach(tab)  # docelowo ta jedna linia w PanelTabs
	if _glow:
		await _wait(10.5)
		get_tree().quit()
		return
	await _wait(0.4)
	panel.tabs().open(&"alembic")
	await _wait(0.8)
	_screen = get_tree().root.find_children("*", "AlembicTabScreen", true, false)[0] as AlembicTabScreen
	var slot := _screen._slots[0]
	slot.pressed.disconnect(_screen._on_chamber)  # tylko sonda: klik otwiera wybór zamiast wydobycia
	_flow = AlembicDistillFlow.new()
	_flow.mode = AlembicDistillFlow.Mode.CONSOLE if _mode == "b" else AlembicDistillFlow.Mode.FORMS
	_flow.levels = LEVELS
	_flow.odds = ODDS
	_flow.roll = func(n: int) -> bool: return n < _script.size() and _script[n] == "win"
	_flow.take = _take
	_flow.lose = _lose
	add_child(_flow)
	_flow.setup(slot, _screen._store, panel.get_global_rect().position.x)
	_flow.waiting.connect(_choose)
	_flow.finished.connect(_on_finished)
	slot.pressed.connect(func(_i: int) -> void: _flow.run(_start, _souls() if _start == "souls" else 1))
	await _go(slot.get_global_rect().get_center(), true)


func _souls() -> int:
	var c := Run.survivors.cauldrons[0]
	return AlembicChambers.souls_yield(c.survivor)


## „Gracz”: po namyśle klika druk albo klawisz wg scenariusza.
func _choose(kind: String) -> void:
	if _still == kind:
		return
	await _wait(THINK_S if kind == "forms" else THINK_B_S)
	var id := "more" if _tries < _script.size() else "take"
	_tries += 1
	var n: Control = _flow.forms.form(id) if kind == "forms" else _flow.console.key_node(id)
	var off := Vector2(20, 230) if kind == "forms" else Vector2(60, 8)
	await _go(n.get_global_rect().get_center() + off, true)


## Odbiór kamienia `key` prawdziwą akcją gry (wynik naczynia podstawiony tylko tutaj).
func _take(key: String) -> int:
	if key != "souls":
		Run.survivors.cauldrons[0].result = StringName(key)
	_screen.refresh()
	if _tries <= 1:
		_screen._collect(0)
		return 1
	return _screen._take(0)


func _lose() -> void:
	Run.survivors.cauldrons[0].clear()
	_screen.refresh()


func _on_finished(result: String) -> void:
	print("distill: %s" % result)
	await _wait(TAIL_S if _tries > 1 else 3.2)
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
