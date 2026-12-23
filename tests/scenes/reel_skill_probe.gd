# Sonda „umiejętności z automatu” – Burza (PROPOZYCJA, 23.12.2026): prawdziwa Piwnica z kilkoma Maszynami i ofiarami.
# Pociągnięcie wajchy → trzy pioruny w linii → ReelSkillFx. Logika nie zna jeszcze symbolu: sonda podmienia siatkę
# w payloadzie `reels_spun` (bez wygranych), zanim zobaczy go UI. Pokaz niczego w grze nie zmienia.
# `--line=row|diag`, `--locale=pl|en`, `--motion=reduced`, `--salt=N` (inny rozkład uderzeń).
# Na stdout `MARK <nazwa> <klatka>`. Użycie: xvfb-run -a -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 \
#   --path . res://tests/scenes/reel_skill_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- --line=row
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const PULL_AT := 2.6  # ofiary i przywołane Maszyny już stoją
const SKIP_S := 14.0
const END_S := 0.9
const GRID: Array[String] = ["key", "hourglass", "blood", "skull", "soul", "crown", "soul", "key", "skull"]
const LINES := {"row": [3, 4, 5], "diag": [0, 4, 8]}
const MACHINES: Array[String] = ["iron_maiden", "key_chest", "clock_collar"]

var _line := "row"
var _salt := 3
var _t := 0.0
var _pulled := false
var _fx: ReelSkillFx


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--line=") and LINES.has(v):
			_line = v
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(v)
		elif a.begins_with("--salt="):
			_salt = int(v)
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
	Save.enabled = false
	Settings.persist = false
	EventBus.reels_spun.connect(_on_spun)  # przed main.tscn – sonda dostaje payload przed UI
	var main := MAIN.instantiate()
	(main.get_node("Debug") as CanvasLayer).visible = false
	add_child(main)
	_fx = ReelSkillFx.new()
	add_child(_fx)
	_fx.cast.connect(_mark.bind(&"cast"))
	_fx.struck.connect(func(p: Vector2) -> void: _mark(StringName("strike %d,%d" % [p.x, p.y])))
	_fx.finished.connect(func() -> void:
		_mark(&"finished")
		await get_tree().create_timer(END_S).timeout
		get_tree().quit())
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": 5, "overrides": {}})
	Run.earn(&"blood", 3000, &"probe")
	Run.earn(&"souls", 3000, &"probe")
	for m in MACHINES:
		Run.schematics.grant(StringName(m), &"debug")
		var r := GameAPI.decide({"id": "build_machine", "params": {"machine": m}})
		print("probe: build %s %s" % [m, r.get("ok")])
	GameAPI.advance(DB.balance.s_to_ticks(SKIP_S))  # kolejna fala Potępionych już stoi


func _process(delta: float) -> void:
	_t += delta
	if not _pulled and _t >= PULL_AT:
		_pulled = true
		_mark(&"pull")
		_fx.prepare()
		print("probe: pull %s" % GameAPI.decide({"id": "pull_lever", "params": {}}).get("ok"))


func _on_spun(p: Dictionary) -> void:
	var g: Array = GRID.duplicate()
	for c: int in LINES[_line]:
		g[c] = "bolt"
	p.merge({"grid": g, "wins": [], "lines": [], "tier": 0, "bonus_triggered": false, "near_miss": {}}, true)
	var grid := get_tree().root.find_child("Reels", true, false) as ReelGrid
	grid.play_finished.connect(func() -> void:
		_mark(&"charge")
		var cells: Array[int] = []
		cells.assign(LINES[_line])
		_fx.play(grid, cells, "UI_SKILL_STORM", {"salt": _salt, "avoid": _machines(),
			"floor": get_tree().root.find_child("Decals", true, false)}), CONNECT_ONE_SHOT)


## Prostokąty Maszyn na ekranie – pioruny biją obok nich.
func _machines() -> Array[Rect2]:
	var out: Array[Rect2] = []
	for n in get_tree().root.find_children("*", "MachineView", true, false):
		var c := n as Control
		out.append(c.get_global_transform_with_canvas() * Rect2(Vector2.ZERO, c.size))
	return out


func _mark(n: StringName) -> void:
	print("MARK %s %d" % [n, Engine.get_frames_drawn()])
