# Sonda filmiku maszyny bonusowej (Grafik, 16.12.2026): prawdziwa gra (main.tscn), sztuczny kursor klika gałkę wajchy
# (wstrzyknięte zdarzenia myszy – ten sam kod co prawdziwy klik). Pociągnięcia przed `--trigger` sonda przewija bez
# pokazu (jak reel_spin_probe: GameAPI.decide z chwilowym „Ogranicz ruch” + ReelGrid.skip_play), potem klika
# pociągnięcie wyzwalające bonus (wielka wygrana albo linia z `triggers.sym_line`), czeka na komunikat
# (+ `--wait` s pętli), klika spin bonusowy i czeka do powrotu zwykłej maszyny.
# Wyniki są PRAWDZIWE (seed życia), poza `--inject=jackpot|triple|tension|blood|souls|sand|schematic`: sonda
# PODMIENIA payload `reels_bonus_spun` (3 bębny: trójka jackpotów / trójka krwi / dwa jackpoty + krew – napięcie;
# rodzaj – nagroda tego rodzaju wygrywa ogłoszenie) w samej sondzie,
# zanim zobaczy go UI (wypłata w stanie gry zostaje prawdziwa) – tylko na filmik `_pokaz`.
# Inne: `--lang=pl|en`, `--resume` (wejście od razu w trybie bonus – jak po wczytaniu zapisu), `--rm` („Ogranicz
# ruch”). Na stdout `MARK <nazwa> <klatka>` – chwile faz do cięcia klipów.
# Użycie: xvfb-run -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/reel_bonus_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- --seed=S --trigger=N
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const FIRST_WAIT_S := 1.0
const MOVE_S := 0.6
const CLICK_S := 0.12
const END_S := 1.0
const REST := Vector2(1240, 640)

var _seed := 1
var _trigger := 1
var _wait_s := 1.5
var _inject := ""
var _lang := "en"
var _resume := false
var _lever: ReelLever
var _reels: ReelGrid
var _bonus: ReelBonus
var _cursor: Node2D
var _phase := 0
var _t := 0.0
var _from := REST
var _clicks := 0
var _last_state := -1
var _sub := 0
var _early := false


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		var v := a.get_slice("=", 1)
		if a.begins_with("--seed="):
			_seed = int(v)
		elif a.begins_with("--trigger="):
			_trigger = int(v)
		elif a.begins_with("--wait="):
			_wait_s = float(v)
		elif a.begins_with("--inject="):
			_inject = v
		elif a.begins_with("--lang="):
			_lang = v
		elif a == "--resume":
			_resume = true
		elif a == "--rm":
			Settings.reduce_motion = true
		elif a.begins_with("--trial-layout="):  # układ planszy Próby (TrialTitle.IDS), domyślnie „inter”
			ReelBonusBanner.layout_id = v
	TranslationServer.set_locale(_lang)
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
	Save.enabled = false
	Settings.persist = false
	# przed main.tscn – handler sondy dostaje payload przed UI (podmiana tylko przy --inject)
	EventBus.reels_bonus_spun.connect(_on_bonus_spun)
	EventBus.reels_spun.connect(func(p: Dictionary) -> void:
		if not Settings.reduce_motion or bool(p.get("bonus_triggered", false)):
			print("reel_bonus_probe: spin %d wins %s bonus %s" % [int(p.get("spin_n", 0)),
				(p.get("wins", []) as Array).map(func(w: Dictionary) -> String: return str(w.get("sym", ""))),
				p.get("bonus_triggered", false)]))
	add_child(MAIN.instantiate())
	var layer := CanvasLayer.new()
	layer.layer = 120
	add_child(layer)
	_cursor = Node2D.new()
	_cursor.position = REST
	_cursor.draw.connect(_draw_cursor)
	layer.add_child(_cursor)
	_setup.call_deferred()


func _setup() -> void:
	GameAPI.start_life({"seed": _seed})
	for a in GameAPI.available_actions():
		if a["id"] == &"skip_tutorial" and bool(a.get("enabled", false)):
			GameAPI.decide({"id": "skip_tutorial", "params": a.get("params", {})})


func _on_bonus_spun(p: Dictionary) -> void:
	print("reel_bonus_probe: bonus grid %s prizes %s triple %s jackpot %s" % [p.get("grid"),
		(p.get("prizes", []) as Array).map(func(x: Dictionary) -> String: return "%s/%d/x%s" % [x["sym"],
			int(x.get("reel", -1)), x["mult"]]), p.get("triple"), p.get("jackpot")])
	if _inject == "":
		return
	# POKAZ (tylko w sondzie): jackpot – 3× jackpot; triple – 3× krew; tension – dwa jackpoty + krew na trzecim;
	# blood / souls / sand / schematic – nagroda tego rodzaju wygrywa ogłoszenie (schemat: pierwszy zablokowany węzeł)
	var jsym := str(DB.balance.get_value("reels.bonus.jackpot_sym", "jackpot"))
	var g: Array = {"jackpot": [jsym, jsym, jsym], "jackpot_line": [jsym, jsym, jsym], "triple": ["big_blood",
		"big_blood", "big_blood"], "tension": [jsym, jsym, "big_blood"], "blood": ["big_blood", "big_souls",
		"big_blood"], "souls": ["big_souls", "big_blood", "big_souls"], "sand": ["big_sand", "big_blood", "big_souls"],
		"schematic": ["big_blood", "schematic", "big_souls"]}.get(_inject, p["grid"])
	var triple := str(g[0]) == str(g[1]) and str(g[1]) == str(g[2])
	var prizes: Array = []
	var total := {"blood": 0, "souls": 0, "sand": 0}
	var schem: Array = []
	for c in 3:
		var d: Dictionary = {}
		for s: Variant in DB.balance.get_value("reels.bonus.symbols", []):
			if str((s as Dictionary).get("id", "")) == str(g[c]):
				d = s
		var mult := float(d.get("line_mult", DB.balance.get_value("reels.bonus.line_mult", 1))) if triple else 1.0
		var amt := roundi(float(d.get("amount", 0)) * mult)
		var res := str(d.get("res", "blood"))
		var ids: Array = []
		if res == "schematic":
			ids = [_locked_schematic()]
		elif total.has(res):
			total[res] += amt
		schem.append_array(ids)
		prizes.append({"sym": str(g[c]), "reel": c, "cells": [c], "res": res, "amount": amt, "mult": mult,
			"ids": ids})
	total["schematics"] = schem
	p["grid"] = g
	p["prizes"] = prizes
	p["total"] = total
	p["triple"] = triple
	p["jackpot"] = triple and str(g[0]) == jsym
	print("reel_bonus_probe: INJECTED %s" % _inject)


## Id pierwszego niekupionego schematu z nazwą Maszyny (tylko na filmik).
func _locked_schematic() -> String:
	var nodes: Array = (Run.snapshot().get("schematics", {}) as Dictionary).get("nodes", [])
	for n: Variant in nodes:
		var d := n as Dictionary
		if str(d.get("name_key", "")) != "" and str(d.get("state", "")) != "bought":
			return str(d["id"])
	return str((nodes[0] as Dictionary).get("id", "")) if not nodes.is_empty() else ""


func _mark(n: String) -> void:
	print("MARK %s %d" % [n, Engine.get_frames_drawn()])


func _process(delta: float) -> void:
	if Engine.get_process_frames() % 10 == 0:
		for n in find_children("*", "Control", true, false):
			if n is TutorialHint:
				(n as CanvasItem).visible = false
	if _lever == null:
		for n in get_tree().get_nodes_in_group(&"hint_lever"):
			_lever = n as ReelLever
		if _lever != null:
			_reels = _lever.get_parent().find_child("Reels", false, false) as ReelGrid
			_bonus = _lever.get_parent().find_child("ReelBonus", false, false) as ReelBonus
		return
	if _bonus != null and int(_bonus.state) != _last_state:
		_last_state = int(_bonus.state)
		_mark("state_%s" % ReelBonus.St.keys()[_last_state])
	_t += delta
	match _phase:
		0:
			if _t >= FIRST_WAIT_S:
				if _resume:
					_skip_to_bonus()
					_next(6)
					return
				_skip_to(_trigger - 1)
				if _early and not _resume:
					_clicks = 1
					_mark("early_trigger")
					_next(2)
					return
				_next(1)
				_from = _cursor.position
		1:
			_drive(delta)
		2:  # czekamy na komunikat gotowy + pętla
			if _bonus.state == ReelBonus.St.WAIT and not _lever.busy:
				if _t >= _wait_s:
					_next(1)
					_from = _cursor.position
			else:
				_t = 0.0
		3:  # po spinie bonusowym – czekamy na powrót
			if _bonus.state == ReelBonus.St.IDLE:
				_mark("end")
				_next(5)
		5:
			if _t >= END_S:
				get_tree().quit()
		6:
			if _t >= _wait_s + 1.0:
				_next(1)
				_from = _cursor.position
	_cursor.queue_redraw()


## Dojazd kursora, klik, powrót do spoczynku; po kliku – kolejna faza wg liczby kliknięć.
func _drive(_delta: float) -> void:
	match _sub:
		0:
			var x := clampf(_t / MOVE_S, 0.0, 1.0)
			_move(_from.lerp(_target(), 1.0 - pow(1.0 - x, 3.0)))
			if x >= 1.0:
				_click(true)
				_mark("click_%d" % _clicks)
				_sub = 1
				_t = 0.0
		1:
			if _t >= CLICK_S:
				_click(false)
				_clicks += 1
				_sub = 2
				_t = 0.0
		2:
			var x2 := clampf(_t / MOVE_S, 0.0, 1.0)
			_move(_target().lerp(REST, x2 * x2))
			if x2 >= 1.0:
				_sub = 0
				_next(2 if _clicks == 1 and not _resume else 3)


func _skip_to(done: int) -> void:
	var rm := Settings.reduce_motion
	Settings.reduce_motion = true
	var guard := 0
	while _spin_count() < done and guard < 500:
		guard += 1
		var ok := false
		for a in GameAPI.available_actions():  # czekający Ocalony blokuje wajchę – pierwszy możliwy los, bez pokazu
			if a["id"] == &"reels_survivor_pick" and bool(a.get("enabled", false)):
				GameAPI.decide({"id": a["id"], "params": a.get("params", {})})
				ok = true
				break
		for a in GameAPI.available_actions():
			if a["id"] == &"pull_lever" and bool(a.get("enabled", false)):
				var r: Dictionary = GameAPI.decide({"id": "pull_lever", "params": a.get("params", {})})
				ok = true
				if bool((r.get("result", r) as Dictionary).get("bonus_triggered", false)):
					_early = true  # bonus wypadł już przy przewijaniu (bez pokazu) – dalej jak po pierwszym kliku
		if not ok or _early:
			break
	if _reels != null:
		_reels.skip_play()
	Settings.reduce_motion = rm


## --resume: pociągnięcia do wyzwolenia bonusu bez pokazu, potem panel jak po wczytaniu zapisu.
func _skip_to_bonus() -> void:
	_skip_to(_trigger)
	_bonus.reset_from_snapshot()


func _spin_count() -> int:
	return int((Run.snapshot().get("reels", {}) as Dictionary).get("spins", 0)) if Run.is_alive else 0


func _next(p: int) -> void:
	_phase = p
	_t = 0.0


func _target() -> Vector2:
	return _lever.get_global_transform_with_canvas() * (SidePanelSlots.rect("lever_knob_c").position
		- SidePanelSlots.rect("lever").position)


func _move(p: Vector2) -> void:
	_cursor.position = p
	var e := InputEventMouseMotion.new()
	e.position = p
	e.global_position = p
	Input.parse_input_event(e)


func _click(down: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = down
	e.position = _cursor.position
	e.global_position = _cursor.position
	Input.parse_input_event(e)


func _draw_cursor() -> void:
	var d := Vector2(2, 2) if _sub == 1 else Vector2.ZERO
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(0, 30), Vector2(8, 23), Vector2(13, 34), Vector2(18, 32),
		Vector2(13, 21), Vector2(23, 21)])
	var outer := PackedVector2Array()
	for p in pts:
		outer.append(p + d)
	var g := Geometry2D.offset_polygon(outer, 3.0)
	_cursor.draw_colored_polygon(g[0] if not g.is_empty() else outer, Pal.INK)
	_cursor.draw_colored_polygon(outer, Pal.BONE)
