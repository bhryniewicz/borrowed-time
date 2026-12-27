# Sonda „prawie trafione” (ReelNearMiss, ReelCellShape): sam prawy panel, prawdziwe wyniki (szukane życia, nic nie
# wstrzykuje), kolejne przypadki jeden po drugim. `--cases=hit,miss,pass,far` + opcjonalnie układ po dwukropku:
# `miss:row` / `:down` (przekątna ↘) / `:up` (↗) / `:multi` (więcej niż jedno brakujące pole). `--rm` – „Ogranicz ruch”.
# `--play=S` – ile s pokazywać każdy przypadek.
# Użycie: xvfb-run -s "-screen 0 1920x1080x24" godot --rendering-driver opengl3 --path . \
#   res://tests/scenes/reel_near_probe.tscn --write-movie <out>.avi --fixed-fps 60 -- --cases=miss:down,hit:row
extends Node

const SEEDS := 6000
const SPINS := 6
const REST_S := 0.35

var _cases: Array = ["miss", "hit"]
var _found: Array[Vector2i] = []  # (seed, numer pociągnięcia)
var _play_s := 4.6
var _rm := false
var _i := -1
var _t := 0.0
var _pulled := true


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--cases="):
			_cases = Array(a.get_slice("=", 1).split(",", false))
		elif a.begins_with("--play="):
			_play_s = float(a.get_slice("=", 1))
		elif a == "--rm":
			_rm = true
	Save.enabled = false
	DB.balance.override("reels.start_coins", 100000)  # monet nie może zabraknąć na przewijane kręcenia
	Settings.persist = false
	Settings.reduce_motion = true
	for c: String in _cases:
		_found.append(_find(c))
	var bg := ColorRect.new()
	bg.color = Pal.VOID_DEEP
	bg.size = Vector2(1920, 1080)
	add_child(bg)
	var p := SidePanelJ4.new()
	p.size = Vector2(SidePanelJ4.frame_width(), 1080)
	p.position = Vector2(1920.0 - p.size.x, 0)
	add_child(p)
	_next()


func _process(delta: float) -> void:
	_t += delta
	if not _pulled and _t >= REST_S:
		_pulled = true
		Settings.reduce_motion = _rm
		GameAPI.decide({"id": "pull_lever"})
	if _t >= REST_S + _play_s:
		_next()


func _next() -> void:
	_i += 1
	if _i >= _cases.size():
		get_tree().quit()
		return
	_t = 0.0
	_pulled = false
	Settings.reduce_motion = true
	GameAPI.start_life({"seed": _found[_i].x})
	for _k in _found[_i].y:
		GameAPI.decide({"id": "pull_lever"})
	for n in find_children("Reels", "ReelGrid", true, false):
		(n as ReelGrid).skip_play()


func _find(want: String) -> Vector2i:
	for s in range(1, SEEDS):
		GameAPI.start_life({"seed": s})
		for k in SPINS:
			if not bool(Run.reels.can_spin()["ok"]) or Run.reels.mode != ReelSystem.MODE_NORMAL:
				break
			var p: Dictionary = GameAPI.decide({"id": "pull_lever"}).get("result", {})
			var n := ReelNearMiss.from_payload(p)
			if not n.is_empty() and _fits(n, want) and (bool(n["hit"]) or (p.get("wins", []) as Array).is_empty()):
				print("reel_near_probe: %s seed %d spin %d %s" % [want, s, k, n])
				return Vector2i(s, k)
	push_error("reel_near_probe: brak %s" % want)
	return Vector2i(1, 0)


static func _fits(n: Dictionary, want: String) -> bool:
	var kind := "hit" if bool(n["hit"]) else str({1: "miss", -1: "pass"}.get(int(n["near"]), "far"))
	var rows: Array = (n["have"] as Array).map(func(i: int) -> int: return i / 3)
	var form := "multi"
	if (n["targets"] as Array).size() == 1 and rows.size() == 2:
		form = "row" if rows[0] == rows[1] else ("up" if int(n["targets"][0]) == 2 else "down")
	return kind == want.get_slice(":", 0) and (not want.contains(":") or form == want.get_slice(":", 1))
