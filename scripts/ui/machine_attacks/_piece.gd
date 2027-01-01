# Jeden element ataku Maszyny (krok z data/machine_attack_fx/): tworzy go _hub.gd, znika sam.
# place – taśma w punkcie, fly – taśma lecąca od–do (łuk, obrót po torze), span – taśma rozciągnięta od–do,
# beam – kafel powtarzany od–do, który idzie za celem, wysuwa się (grow_s) i zwija (reel_s), z końcówką `tip`.
# Filtr z taśmy. „Ogranicz ruch”: klatka `still`, bez lotu i wysuwania. Nic nie liczy.
extends Control

const LOOK := preload("res://scripts/ui/machine_attacks/_look.gd")

var hub: Control
var step: Dictionary = {}
var tape: Dictionary = {}
var tip: Dictionary = {}
var machine := -1
var target: Dictionary = {}
var prev: Dictionary = {}
var still := false
var left := 0.0  # beam bez hold_s: do kiedy trzyma
var t := 0.0
var life := 0.0
var from := Vector2.ZERO
var to := Vector2.ZERO
var tex: Texture2D
var tip_tex: Texture2D


func setup() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = TrapFx.AREA  # węzeł bez rozmiaru wypada z rysowania pod FieldClip
	tex = load(str(tape["texture"]))
	tip_tex = load(str(tip["texture"])) if not tip.is_empty() else null
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR if str(tape["filter"]) == "linear" \
		else CanvasItem.TEXTURE_FILTER_NEAREST
	if str(step.get("blend", "")) == "add":
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
	life = _life_s()
	aim()
	visible = t >= 0.0


func _life_s() -> float:
	if step.has("hold_s"):
		return float(step["hold_s"])
	match str(step["kind"]):
		"beam":
			return left
		"fly":
			return float(step["time_s"])
	return LOOK.common("still_s") if still else float(tape["frames"]) / maxf(float(tape["fps"]), 1.0)


## Ten sam promień bije dalej: nowy cel i czas, taśma leci bez skoku.
func renew(p_target: Dictionary, p_left: float) -> void:
	target = p_target
	life = maxf(life, t + p_left)


func aim() -> void:
	var mode := str(step["kind"])
	from = hub.point(str(step.get("at" if mode == "place" else "from", "chest" if mode == "place" else "muzzle")),
		machine, target, prev) + _vec("from_off")
	to = hub.point(str(step.get("to", "chest")), machine, target, prev) + _vec("to_off")


func _vec(key: String) -> Vector2:
	var a: Array = step.get(key, [0, 0])
	return Vector2(float(a[0]), float(a[1]))


func _process(delta: float) -> void:
	t += delta
	if t >= life:
		queue_free()
		return
	visible = t >= 0.0
	if bool(step.get("follow", str(step["kind"]) == "beam")):
		target = hub.refresh(target)
		aim()
	var fade := float(step.get("fade_s", 0.0))
	modulate.a = clampf((life - t) / fade, 0.0, 1.0) if fade > 0.0 and not still else 1.0
	queue_redraw()


func frame_of(tp: Dictionary) -> int:
	var n := int(tp["frames"])
	if still:
		return clampi(int(tp["still"]), 0, n - 1)
	var i := int(maxf(t, 0.0) * float(tp["fps"]))
	return i % n if step.has("hold_s") or str(step["kind"]) in ["fly", "beam"] else mini(i, n - 1)


func _draw() -> void:
	match str(step["kind"]):
		"place":
			_put(tape, tex, from, 0.0)
		"fly":
			_draw_fly()
		"span":
			_draw_span()
		"beam":
			_draw_beam()


func _draw_fly() -> void:
	var u := pow(clampf(t / maxf(life, 0.001), 0.0, 1.0), float(step.get("ease", 1.0)))
	var mid := (from + to) * 0.5 - Vector2(0, float(step.get("arc_px", 0.0)) * 2.0)
	var a := from.lerp(mid, u)
	var b := mid.lerp(to, u)
	var angle := (b - a).angle() if bool(step.get("turn", false)) else 0.0
	_put(tape, tex, a.lerp(b, u), angle + TAU * float(step.get("spin", 0.0)) * t)


func _draw_span() -> void:
	var d := to - from
	var k := d.length() / maxf(float(tape.get("reach", float(tape["frame_w"]) - float(tape["anchor"][0]))), 1.0)
	var thin: Array = step.get("thin", [0.6, 1.0])
	_put(tape, tex, from, d.angle(), Vector2(k, clampf(k, float(thin[0]), float(thin[1]))))


func _draw_beam() -> void:
	var w := float(tape["frame_w"]) * _scale(tape)
	var h := float(tape["frame_h"]) * _scale(tape)
	var far := from.distance_to(to)
	if not still:
		var grow := float(step.get("grow_s", 0.0))
		var reel := float(step.get("reel_s", 0.0))
		far *= minf(1.0, t / grow) if grow > 0.0 else 1.0
		far *= clampf((life - t) / reel, 0.0, 1.0) if reel > 0.0 else 1.0
	var angle := (to - from).angle()
	draw_set_transform(from, angle, Vector2(1, _up(angle)))
	var src := _region(tape)
	var x := 0.0
	while x < far:
		var part := minf(w, far - x)
		draw_texture_rect_region(tex, Rect2(x, -float(tape["anchor"][1]) * _scale(tape), part, h),
			Rect2(src.position, Vector2(src.size.x * part / w, src.size.y)))
		x += w
	draw_set_transform(Vector2.ZERO)
	if tip_tex != null:
		_put(tip, tip_tex, from + (to - from).normalized() * far, angle)


## Klatka kotwicą w `at`; obrócona w lewo odbija się, żeby światło zostało u góry.
func _put(tp: Dictionary, tx: Texture2D, at: Vector2, angle: float, k := Vector2.ONE) -> void:
	var src := _region(tp)
	k *= Vector2(1, _up(angle)) if not is_zero_approx(angle) else Vector2.ONE
	if is_zero_approx(angle) and bool(step.get("face", false)) and to.x < hub.point("body", machine, {}, {}).x:
		k.x = -k.x
	draw_set_transform(at.round() if is_zero_approx(angle) else at, angle, k * _scale(tp))
	draw_texture_rect_region(tx, Rect2(-Vector2(float(tp["anchor"][0]), float(tp["anchor"][1])), src.size), src)
	draw_set_transform(Vector2.ZERO)


static func _up(angle: float) -> float:
	return -1.0 if absf(wrapf(angle, -PI, PI)) > PI * 0.5 else 1.0


## `scale` taśmy, a z `fit_h` – razem ze wzrostem celu (boss), najwyżej × fit_max.
func _scale(tp: Dictionary) -> float:
	var k := float(tp.get("scale", 1.0))
	if step.has("fit_h") and target.has("rect"):
		k *= clampf((target["rect"] as Rect2).size.y / float(step["fit_h"]), 1.0, float(step.get("fit_max", 2.0)))
	return k


func _region(tp: Dictionary) -> Rect2:
	var i := frame_of(tp)
	var cols := int(tp.get("cols", tp["frames"]))
	var s := Vector2(float(tp["frame_w"]), float(tp["frame_h"]))
	return Rect2(Vector2(i % cols, i / cols) * s, s)
