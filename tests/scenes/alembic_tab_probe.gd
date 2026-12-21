# Sonda ekranu Alembiku (makieta A2; Grafik, 21.12.2026): prawdziwa gra (main.tscn), klik myszą w trzecią zakładkę →
# WŁÓŻ → OTWÓRZ drugą komorę (alembic_buy_cauldron) → drugi Ocalony → warzenie przyspieszone (GameAPI.advance, tylko
# sonda) → ZBIERZ ×2 → Esc. Ocaleni na Progu podstawieni przez SurvivorSystem (tylko sonda, bez zapisu).
# `--still=start|mixed` – zamiast filmu stały stan do zrzutu: start (jedna komora warzy, boczne zamknięte, nie stać na
# nic) albo mixed (gotowa / warzy się / pusta). Użycie: godot --path . res://tests/scenes/alembic_tab_probe.tscn \
#   --write-movie <out>.avi --fixed-fps 60 [-- --motion=reduced] [--locale=pl] [--still=mixed]
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const WEIGHTS: Array[StringName] = [&"medium", &"light", &"heavy", &"light", &"medium"]

var _t := 0.0
var _steps: Array = []
var _panel: SidePanelJ4
var _ff := false
var _still := ""


func _ready() -> void:
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
	for a in OS.get_cmdline_user_args():
		if a == "--motion=reduced":
			Settings.reduce_motion = true
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(a.get_slice("=", 1))
		elif a.begins_with("--still="):
			_still = a.get_slice("=", 1)
	Save.enabled = false
	Settings.persist = false
	Meta.tutorial_flags = {}
	add_child(MAIN.instantiate())
	_setup.call_deferred()
	_steps = [
		[1.0, "hover_tab"], [1.6, "click_tab"], [3.4, "click", "Cand_1"], [4.4, "click", "PutIn_0"],
		[5.8, "click", "Unlock_1"], [8.6, "click", "PutIn_1"], [9.8, "ff_on"], [13.0, "ff_off"],
		[13.8, "click", "Collect_0"], [15.4, "click", "Chamber_1"], [17.4, "esc"], [18.4, "quit"],
	]
	if _still != "":
		_steps = [[0.8, "click_tab"], [1.6, "still"]]


func _setup() -> void:
	GameAPI.start_life({"seed": 1})
	Run.sand_ticks = DB.balance.s_to_ticks(3600.0)
	Run.souls = 900
	var sv := Run.survivors
	for i in WEIGHTS.size():
		var s := sv.spawn_external(15 + 5 * i)
		s.weight = WEIGHTS[i]
		if i == 3:
			s.kind = SurvivorSystem.KIND_INNOCENT
		sv.cards.erase(s)
		s.state = SurvivorSystem.AT_THRESHOLD
		sv.threshold.append(s)


func _process(delta: float) -> void:
	_t += delta
	if _ff and Run.is_alive:
		GameAPI.advance(DB.balance.s_to_ticks(6.0))
	while not _steps.is_empty() and _t >= float(_steps[0][0]):
		_run(_steps.pop_front())


func _run(s: Array) -> void:
	if _panel == null:
		_panel = _find(get_tree().root)
	match str(s[1]):
		"hover_tab":
			_move(_tab_center())
		"click_tab":
			_move(_tab_center())
			_click(_tab_center())
		"click":
			var n := get_tree().root.find_child(str(s[2]), true, false) as Control
			if n != null:
				var at := n.get_global_rect().get_center()
				_move(at)
				_click(at)
			else:
				push_warning("alembic_tab_probe: brak %s" % s[2])
		"ff_on":
			_ff = true
		"ff_off":
			_ff = false
		"esc":
			var k := InputEventAction.new()
			k.action = &"ui_cancel"
			k.pressed = true
			Input.parse_input_event(k)
		"still":
			_make_still()
		"quit":
			get_tree().quit()


func _make_still() -> void:
	var sv := Run.survivors
	Run.souls = 100 if _still == "start" else 480
	if _still == "mixed":
		for i in 2:
			GameAPI.decide({"id": "alembic_buy_cauldron", "params": {}})
		sv.decide(sv.threshold[0].id, SurvivorSystem.CHOICE_ALEMBIC, 1)
		sv.cauldrons[1].left_ticks = 1
		sv.tick(1)
	sv.decide(sv.threshold[0].id, SurvivorSystem.CHOICE_ALEMBIC, 0)
	sv.cauldrons[0].left_ticks = DB.balance.s_to_ticks(100.0)
	Run.crystals[&"quartz"] = 2


func _tab_center() -> Vector2:
	if _panel == null or _panel.tabs() == null or _panel.tabs().button(&"alembic") == null:
		return Vector2.ZERO
	var b := _panel.tabs().button(&"alembic")
	return b.get_global_transform_with_canvas() * (b.arch.get_center() + Vector2(0, 40))


func _move(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	Input.parse_input_event(m)


func _click(at: Vector2) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = at
		e.global_position = at
		e.pressed = down
		Input.parse_input_event(e)


func _find(n: Node) -> SidePanelJ4:
	if n is SidePanelJ4:
		return n
	for c in n.get_children():
		var r := _find(c)
		if r != null:
			return r
	return null
