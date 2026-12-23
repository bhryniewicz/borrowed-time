# Sonda „Wizyty kontrolera” (PROPOZYCJA, 23.12.2026): prawdziwa Piwnica z automatem. Pociągnięcie wajchy → na siatce 3×3
# jeden symbol kontrolera → ControllerVisitFx → ekran trzech rozporządzeń. Symbolu nie zna jeszcze logika: sonda
# podmienia siatkę w payloadzie `reels_spun` (bez wygranych), zanim zobaczy go UI, i sama wystawia ofertę druków.
# `--symbol=1|2` (oko w trójkącie | kontroler w meloniku), `--cell=0…8` (pole), `--locale=pl|en`, `--motion=reduced`.
# Na stdout `MARK <nazwa> <klatka>`. Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 \
#   --path . res://tests/scenes/controller_visit_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- --symbol=1
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const PULL_AT := 0.8
const END_S := 1.6
const GRID: Array[String] = ["key", "hourglass", "blood", "skull", "soul", "crown", "soul", "key", "skull"]

var _symbol := 1
var _cell := 5
var _t := 0.0
var _pulled := false
var _fx: ControllerVisitFx


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--symbol="):
			_symbol = clampi(int(v), 1, 2)
		elif a.begins_with("--cell="):
			_cell = clampi(int(v), 0, 8)
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(v)
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
	Save.enabled = false
	Settings.persist = false
	EventBus.reels_spun.connect(_on_spun)  # przed main.tscn – sonda dostaje payload przed UI
	add_child(MAIN.instantiate())
	_fx = ControllerVisitFx.new()
	add_child(_fx)
	for s: StringName in [&"alarm", &"burst", &"hit", &"forms_due", &"finished"]:
		_fx.connect(s, _mark.bind(s))
	_fx.forms_due.connect(_offer)
	_fx.finished.connect(func() -> void:
		_fx.release()
		await get_tree().create_timer(END_S).timeout
		get_tree().quit())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 5, "overrides": {}})
	Run.souls = 400
	Run.blood = 900
	for def: StringName in [&"iron_maiden", &"key_chest"]:
		GameAPI.decide({"id": "build_machine", "params": {"machine": String(def)}})
	_fx.prepare()


func _process(delta: float) -> void:
	_t += delta
	if not _pulled and _t >= PULL_AT:
		_pulled = true
		var r := GameAPI.decide({"id": "pull_lever", "params": {}})
		print("probe: pull %s" % r.get("ok"))


func _on_spun(p: Dictionary) -> void:
	var g: Array = GRID.duplicate()
	g[_cell] = "controller_%d" % _symbol
	p.merge({"grid": g, "wins": [], "lines": [], "tier": 0, "bonus_triggered": false, "near_miss": {}}, true)
	var grid := get_tree().root.find_child("Reels", true, false) as ReelGrid
	grid.play_finished.connect(func() -> void: _fx.play(grid, _cell), CONNECT_ONE_SHOT)


func _offer() -> void:
	Run.years_sys.pending.append({"stage": 1, "n": 1, "of": 1})
	Run.years_sys._maybe_open()


func _mark(n: StringName) -> void:
	print("MARK %s %d" % [n, Engine.get_frames_drawn()])
