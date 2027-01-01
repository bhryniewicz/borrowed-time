# Kruszarka rogów: żelazne szczęki na łańcuchu – wylot, zwarcie na stworze, zwinięcie z powrotem do Maszyny.
# Krok `script` z data/machine_attack_fx/horn_crusher.json: out_s, grip_s, reel_s (czasy), link_px (rozstaw ogniw),
# sag_px (zwis luźnego łańcucha), fit_h / fit_max (większy cel = większe szczęki). „Ogranicz ruch”: zwarte i już.
# Nic nie liczy – obrażenia padły w chwili zdarzenia.
extends Control

const LOOK := preload("res://scripts/ui/machine_attacks/_look.gd")
const OPEN := 0
const HALF := 1
const SNAP := 2
const SHUT := 3
const LOOSE := 4
const SNAP_S := 0.05  # jedna klatka domykania
const RING_PX := 40.0  # od środka szczęk do ucha łańcucha

var cast := {}  # wypełnia _hub.gd
var t := 0.0
var _jaw: Dictionary
var _link: Dictionary
var _jaw_tex: Texture2D
var _link_tex: Texture2D
var _target := {}


func _ready() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var tapes: Dictionary = cast["cfg"]["tapes"]
	_jaw = tapes["jaw_snap"]
	_link = tapes["chain_link"]
	_jaw_tex = load(str(_jaw["texture"]))
	_link_tex = load(str(_link["texture"]))
	if (cast["targets"] as Array).is_empty():
		queue_free()
	else:
		_target = cast["targets"][0]


func _s(key: String) -> float:
	return float(cast["step"].get(key, 0.0))


func life_s() -> float:
	return LOOK.common("still_s") if bool(cast["still"]) else _s("out_s") + _s("grip_s") + _s("reel_s")


func _process(delta: float) -> void:
	t += delta
	if t >= life_s() or cast["hub"].floor_view.view(int(cast["machine"])) == null:
		queue_free()
		return
	if t <= _s("out_s") + _s("grip_s"):
		_target = cast["hub"].refresh(_target)
	queue_redraw()


## Jak daleko są szczęki: 0 – w Maszynie, 1 – na celu.
func reach() -> float:
	if bool(cast["still"]):
		return 1.0
	if t < _s("out_s"):
		return 1.0 - pow(1.0 - t / _s("out_s"), 1.6)
	var back := clampf((t - _s("out_s") - _s("grip_s")) / maxf(_s("reel_s"), 0.001), 0.0, 1.0)
	return 1.0 - back * back


func frame() -> int:
	if bool(cast["still"]):
		return SHUT
	var hit := t - _s("out_s")
	if hit < 0.0:
		return OPEN if hit < -SNAP_S else HALF
	if hit < SNAP_S:
		return SNAP
	return SHUT if hit < _s("grip_s") else LOOSE


func _draw() -> void:
	if _target.is_empty():
		return
	var from: Vector2 = cast["hub"].point("body", int(cast["machine"]), {}, {})
	var to: Vector2 = _target["chest"]
	var dir := from.direction_to(to)
	var at := from.lerp(to, reach())
	var k := clampf((_target["rect"] as Rect2).size.y / maxf(_s("fit_h"), 1.0), 1.0, maxf(_s("fit_max"), 1.0))
	_chain(from, at - dir * RING_PX * k)
	var up := -1.0 if dir.x < 0.0 else 1.0
	_put(_jaw, _jaw_tex, at, dir.angle(), Vector2(k, k * up), frame())


## Łańcuch wzdłuż paraboli: w chwycie napięty, w locie i przy zwijaniu luźny.
func _chain(a: Vector2, b: Vector2) -> void:
	var length := a.distance_to(b)
	if (b - a).dot(_target["chest"] - a) <= 0.0:
		return
	var n := int(length / maxf(_s("link_px"), 1.0))
	var sag := _s("sag_px") * (0.15 if frame() in [SNAP, SHUT] else 1.0) * minf(length / 300.0, 1.0)
	for i in n + 1:
		# od szczęk, żeby ostatnie ogniwo zawsze było zaczepione
		var u := 1.0 - (i + 0.5) * _s("link_px") / maxf(length, 1.0)
		if u < 0.0:
			break
		var p := a.lerp(b, u) + Vector2(0, sag * 4.0 * u * (1.0 - u))
		var slope := (b - a) + Vector2(0, sag * 4.0 * (1.0 - 2.0 * u))
		_put(_link, _link_tex, p, slope.angle(), Vector2(1, -1.0 if slope.x < 0.0 else 1.0), i % 2)


func _put(tape: Dictionary, tex: Texture2D, at: Vector2, angle: float, k: Vector2, i: int) -> void:
	var s := Vector2(float(tape["frame_w"]), float(tape["frame_h"]))
	draw_set_transform(at, angle, k)
	draw_texture_rect_region(tex, Rect2(-Vector2(float(tape["anchor"][0]), float(tape["anchor"][1])), s),
		Rect2(Vector2(s.x * i, 0), s))
	draw_set_transform(Vector2.ZERO)
