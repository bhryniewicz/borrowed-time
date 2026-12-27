# Sonda filmiku automatu (Grafik, 16.12.2026): prawdziwa gra (main.tscn), sztuczny kursor podjeżdża do gałki wajchy
# i klika (wstrzyknięte zdarzenia myszy – ten sam kod co prawdziwy klik), czeka na koniec pokazu + chwilę.
# Bez zapisu Meta, bez samouczka modalnego. Wyniki bębnów są PRAWDZIWE (GameAPI.decide pull_lever, strumień Rng
# `reels` z seeda życia) – sonda niczego nie wstrzykuje. `--plan=3,7,12` = numery pociągnięć (spin_n) pokazane na
# filmie; pociągnięcia pomiędzy sonda „przewija”: w jednej klatce woła GameAPI.decide({"id": "pull_lever"}) z
# chwilowo włączonym „Ogranicz ruch” (bez animacji) i kończy pokaz (ReelGrid.skip_play) – koszt piasku jest
# prawdziwy (timer spada o koszt × liczba przewiniętych). Bez `--plan` – SPINS kolejnych pociągnięć.
# `--near=hit|miss|pass|far` („prawie trafione”, ReelNearMiss): bez wstrzykiwania – sonda szuka od `--seed` w górę
# życia, w którym prawdziwy wynik jest taki (hit – bonus; miss – symbolowi zabrakło pola, pass – przejechał o pole,
# far – pudło bez symbolu obok), i pokazuje zwykłe pociągnięcie przed nim oraz samo „prawie trafione”.
# `--rm` – „Ogranicz ruch”, `--after=S` – ile s po ostatnim pociągnięciu (fanfara bonusu).
# Użycie: xvfb-run -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/reel_spin_probe.tscn --write-movie <out>.avi --fixed-fps 60 --quit-after N -- --seed=S \
#   --plan=a,b,c
extends Node

const MAIN := preload("res://scenes/main/main.tscn")
const SPINS := 5
const FIRST_WAIT_S := 1.5
const MOVE_S := 0.6
const AFTER_S := 1.0
const CLICK_S := 0.12
const END_S := 1.0
const NEAR_SEEDS := 4000
const NEAR_SPINS := 8  # „prawie trafione” najpóźniej w tym pociągnięciu życia (piasek)
const REST := Vector2(1240, 640)  # kursor odpoczywa nad polem gry

var _seed := 1
var _plan: Array[int] = []
var _plan_i := 0
var _near := ""
var _rm := false
var _after := END_S
var _lever: ReelLever
var _reels: ReelGrid
var _cursor: Node2D
var _phase := 0  # 0 czekanie, 1 dojazd, 2 klik, 3 czekanie na bębny, 4 po spinie, 5 koniec
var _t := 0.0
var _from := REST
var _spins := 0


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--seed="):
			_seed = int(a.get_slice("=", 1))
		elif a.begins_with("--plan="):
			for x in a.get_slice("=", 1).split(",", false):
				_plan.append(int(x))
		elif a.begins_with("--near="):
			_near = a.get_slice("=", 1)
		elif a.begins_with("--after="):
			_after = float(a.get_slice("=", 1))
		elif a == "--rm":
			_rm = true
	Save.enabled = false
	DB.balance.override("reels.start_coins", 100000)  # monet nie może zabraknąć na przewijane kręcenia
	Settings.persist = false
	if _near != "":
		_find_near()
	Settings.reduce_motion = _rm
	add_child(MAIN.instantiate())
	EventBus.reels_spun.connect(func(p: Dictionary) -> void:
		if not Settings.reduce_motion or _rm:  # pokazane pociągnięcia (przewijane – bez wpisu)
			print("reel_spin_probe: spin %d tier %d wins %s total %s" % [int(p.get("spin_n", 0)), int(p.get("tier", 0)),
				(p.get("wins", []) as Array).map(func(w: Dictionary) -> String: return str(w.get("sym", ""))),
				p.get("total", {})]))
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


func _process(delta: float) -> void:
	if _lever == null:
		for n in get_tree().root.find_children("*", "ReelLever", true, false):
			_lever = n as ReelLever
		if _lever != null:
			_reels = _lever.get_parent().find_child("Reels", false, false) as ReelGrid
		return
	if SceneTransition3D.covering(get_tree()) or Hourglass.is_paused_by(Hourglass.PAUSE_CLOCK_START):
		return  # start piętra: plansza i wlot czasu do licznika
	_t += delta
	match _phase:
		0:
			if _t >= (FIRST_WAIT_S if _spins == 0 else AFTER_S):
				if not _plan.is_empty():
					if _plan_i >= _plan.size():
						_next(5)
						return
					_skip_to(_plan[_plan_i] - 1)
					_plan_i += 1
				_next(1)
				_from = _cursor.position
		1:
			var x := clampf(_t / MOVE_S, 0.0, 1.0)
			_move(_from.lerp(_target(), 1.0 - pow(1.0 - x, 3.0)))
			if x >= 1.0:
				_click(true)
				_next(2)
		2:
			if _t >= CLICK_S:
				_click(false)
				_next(3)
		3:
			if _t > 0.3 and not _lever.is_moving() and (_reels == null or not _reels.busy()):
				_spins += 1
				_next(4)
		4:
			var x := clampf(_t / MOVE_S, 0.0, 1.0)
			_move(_target().lerp(REST, x * x))
			if x >= 1.0:
				_next(0 if (_spins < SPINS or not _plan.is_empty()) else 5)
		5:
			if _t >= _after:
				get_tree().quit()
	_cursor.queue_redraw()


## Szuka życia z żądanym „prawie trafionym” (te same decyzje co w grze) → `_seed` i `_plan`.
func _find_near() -> void:
	for s in range(_seed, _seed + NEAR_SEEDS):
		GameAPI.start_life({"seed": s})
		var before_ok := false
		for k in NEAR_SPINS:
			if not bool(Run.reels.can_spin()["ok"]) or Run.reels.mode != ReelSystem.MODE_NORMAL:
				break
			var p: Dictionary = GameAPI.decide({"id": "pull_lever"}).get("result", {})
			var n := ReelNearMiss.from_payload(p)
			var plain := (p.get("wins", []) as Array).is_empty()
			if before_ok and not n.is_empty() and _near_kind(n) == _near and (_near == "hit" or plain):
				_seed = s
				_plan.assign([k, k + 1])
				print("reel_spin_probe: --near=%s seed %d plan %s %s" % [_near, s, _plan, n])
				GameAPI.end_life(&"test")
				return
			before_ok = n.is_empty() and plain
		GameAPI.end_life(&"test")
	push_error("reel_spin_probe: brak wyniku --near=%s" % _near)


static func _near_kind(n: Dictionary) -> String:
	if bool(n["hit"]):
		return "hit"
	return {1: "miss", -1: "pass"}.get(int(n["near"]), "far")


## Przewija pociągnięcia (prawdziwe decyzje, bez animacji), aż wykonano `done` pociągnięć w tym życiu.
func _skip_to(done: int) -> void:
	var rm := Settings.reduce_motion
	Settings.reduce_motion = true
	var guard := 0
	while _spin_count() < done and guard < 500:
		guard += 1
		var ok := false
		for a in GameAPI.available_actions():
			if a["id"] == &"pull_lever" and bool(a.get("enabled", false)):
				GameAPI.decide({"id": "pull_lever", "params": a.get("params", {})})
				ok = true
		if not ok:
			push_warning("reel_spin_probe: pull_lever niedostępne – plan przerwany")
			break
	if _reels != null:
		_reels.skip_play()
	Settings.reduce_motion = rm


func _spin_count() -> int:
	return int((Run.snapshot().get("reels", {}) as Dictionary).get("spins", 0)) if Run.is_alive else 0


func _next(p: int) -> void:
	_phase = p
	_t = 0.0


## Środek gałki wajchy na ekranie.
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


## Strzałka kursora: obrys ink, wypełnienie bone; przy kliknięciu przesunięta o 2 px.
func _draw_cursor() -> void:
	var d := Vector2(2, 2) if _phase == 2 else Vector2.ZERO
	var pts := PackedVector2Array([Vector2(0, 0), Vector2(0, 30), Vector2(8, 23), Vector2(13, 34), Vector2(18, 32),
		Vector2(13, 21), Vector2(23, 21)])
	var outer := PackedVector2Array()
	for p in pts:
		outer.append(p + d)
	_cursor.draw_colored_polygon(_grow(outer, 3.0), Pal.INK)
	_cursor.draw_colored_polygon(outer, Pal.BONE)


static func _grow(pts: PackedVector2Array, by: float) -> PackedVector2Array:
	var g := Geometry2D.offset_polygon(pts, by)
	return g[0] if not g.is_empty() else pts
