# OŚLEPIENIE (Święte światło): przysłona zamyka się na soczewce i sala gaśnie, potem jeden biały błysk na całą salę.
# Każdy oślepiony dostaje błysk w pysk i oko, które się zamyka i zostaje przekreślone; na oczach zostaje mu czarna
# plama z powidokami – żyje dokładnie tyle, co stan `blind` (przed końcem miga). Kogo dodatkowo ogłuszyło (stoi przy
# tej pułapce), do tego z soczewki idzie snop światła.
# Taśmy i czasy: data/trap_ability_fx/sacred_light.json.
extends "res://scripts/ui/trap_abilities/_base.gd"

const DARK_STEPS := 3.0  # ściemnianie skokami
const ROW := 4.0  # klocek snopa

var _stunned: Array[int] = []  # ogłuszeni ostatnim błyskiem
var _covers := {}  # id stwora → plama na oczach


func play_cast(ctx: RefCounted) -> void:
	_stunned.clear()
	var crowd: Array[Dictionary] = []
	crowd.assign(ctx.targets)
	var me: Dictionary = ctx.trap_at()
	var muzzle: Vector2 = me["muzzle"]
	_darkness(ctx)
	var right: bool = muzzle.x > (me["center"] as Vector2).x  # taśma: przysłona po lewej stronie lufy
	await ctx.tape("cast", muzzle, {"flip": right}).hit
	ctx.tape("rays", me["feet"])
	ctx.flash(Pal.BONE, ctx.param("flash_alpha"), ctx.param("flash_s"))
	for id in _stunned:
		_beam(ctx, muzzle, ctx.victim_at(id))
	for t in crowd:
		var g: Dictionary = ctx.victim_at(int(t["id"]))
		if g.is_empty():
			continue
		var k := _scale(ctx, g)
		var side: float = ctx.param("stun_side") if int(t["id"]) in _stunned else 0.0  # nie zasłania znaku ogłuszenia
		ctx.tape("hit", g["head"] + Vector2(-side, ctx.param("hit_down") * k),  # oko zakrywa znak ramy
			{"scale": k, "z": 1, "delay": ctx.param("hit_delay_s")})
	ctx.impact()


func on_event(ctx: RefCounted, name: StringName, p: Dictionary) -> void:
	if name != &"creature_status":
		return
	var id := int(p["victim"])
	if str(p["status"]) == "stun":
		_stunned.append(id)
	elif str(p["status"]) == "blind" and not is_instance_valid(_covers.get(id, null)):
		var g: Dictionary = ctx.victim_at(id)
		if g.is_empty():
			return
		var c := Cover.new()
		c.k = _scale(ctx, g)
		c.still = ctx.still
		c.wait_s = 0.0 if ctx.still else _flash_at(ctx) + ctx.param("hit_delay_s") + ctx.param("cover_in_s")
		ctx.add(c, "over")
		ctx.follow_victim(c, id, {"at": "head", "offset": _eyes(ctx, g) - g["head"], "status": "blind"})
		_covers[id] = c


func sync(ctx: RefCounted, _m: Dictionary) -> void:
	for id: int in _covers.keys():
		if not is_instance_valid(_covers[id]):
			_covers.erase(id)
			continue
		var left := 0.0
		for s: Dictionary in (ctx.victim_json(id) as Dictionary).get("statuses", []):
			if str(s["id"]) == "blind":
				left = float(s["left_s"])
		var blink := maxf(ctx.param("blink_s", 0.1), 0.01)
		_covers[id].dim = not ctx.still and left > 0.0 and left < ctx.param("fade_s") and int(left / blink) % 2 == 1


## Sala gaśnie, gdy przysłona się zamyka; błysk przerywa ciemność.
func _darkness(ctx: RefCounted) -> void:
	if ctx.still:
		return
	var room: Rect2 = ctx.field()
	var alpha: float = ctx.param("dark_alpha")
	ctx.paint(_flash_at(ctx) + ctx.param("dark_extra_s"), func(ci: Control, u: float) -> void:
		var step := minf(1.0, ceilf(u * 2.0 * DARK_STEPS) / DARK_STEPS)
		ci.draw_rect(room, Color(Pal.VOID_DEEP, alpha * step)), "over", ctx.param("dark_from_s"))


## Snop z soczewki do ogłuszonego: rozszerza się ku stworowi i gaśnie skokami.
func _beam(ctx: RefCounted, from: Vector2, g: Dictionary) -> void:
	if g.is_empty():
		return
	var to := _eyes(ctx, g)
	var wide: float = ctx.param("beam_w") * _scale(ctx, g)
	var alpha: float = ctx.param("beam_alpha")
	ctx.paint(ctx.param("beam_s"), func(ci: Control, u: float) -> void:
		var rows := maxi(1, int(absf(to.y - from.y) / ROW))
		var a := alpha * (1.0 - floorf(u * 4.0) / 4.0)
		for i in rows:
			var k := (i + 0.5) / rows
			var at: Vector2 = ctx.snapped2(from.lerp(to, k))
			var half := snappedf(lerpf(4.0, wide, k), 2.0)
			ci.draw_rect(Rect2(at.x - half, at.y - ROW * 0.5, half * 2.0, ROW), Color(Pal.STEEL, a))
			var core := snappedf(half * 0.5, 2.0)
			ci.draw_rect(Rect2(at.x - core, at.y - ROW * 0.5, core * 2.0, ROW), Color(Pal.BONE, a)),
		"mid", 0.0, 0.0)


## Pysk stwora: stwory są zwrócone w prawo, więc głowa jest trochę na prawo od środka (ułamki wysokości).
static func _eyes(ctx: RefCounted, g: Dictionary) -> Vector2:
	var tall: float = (g["rect"] as Rect2).size.y
	var who := "boss_eyes" if bool(g["boss"]) else "eyes"
	return g["head"] + Vector2(ctx.param(who + "_side"), ctx.param(who + "_down")) * tall


## Od odpalenia do błysku.
static func _flash_at(ctx: RefCounted) -> float:
	var c: Dictionary = ctx.cfg["tapes"]["cast"]
	return float(c["hit_frame"]) / float(c["fps"])


static func _scale(ctx: RefCounted, g: Dictionary) -> float:
	return ctx.param("boss_scale", 1.0) if bool(g["boss"]) else 1.0


## Czarna plama na oczach z tlącymi się powidokami; `position` prowadzi ctx.follow_victim.
class Cover:
	extends Control

	const BAND := [Vector2(12, 6), Vector2(10, 10), Vector2(6, 12)]  # połowa szerokości × wysokość
	const SPOTS := [Vector2(-7, 0), Vector2(5, 0), Vector2(-3, 2), Vector2(7, 2)]
	const SPOT_S := 0.18
	const EDGE := 2.0  # stalowa krawędź: czerń ginie na ciemnej sali

	var k := 1.0
	var wait_s := 0.0
	var still := false
	var dim := false
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		if _t < wait_s or dim:
			return
		for edge: float in [EDGE, 0.0]:
			for b: Vector2 in BAND:
				draw_rect(Rect2(-b.x * k, -b.y * 0.5 * k, b.x * 2.0 * k, b.y * k).grow(edge * k),
					Pal.STEEL_DARK if edge > 0.0 else Pal.VOID)
		var lit := 0 if still else int(_t / SPOT_S)
		for i in SPOTS.size():
			var on := (i + lit) % SPOTS.size()
			var at: Vector2 = SPOTS[i] * k
			if on == 0:  # powidok: iskra w krzyż
				draw_rect(Rect2(at - Vector2(5, 1) * k, Vector2(10, 2) * k), Pal.STEEL)
				draw_rect(Rect2(at - Vector2(1, 5) * k, Vector2(2, 10) * k), Pal.STEEL)
				draw_rect(Rect2(at - Vector2(3, 1) * k, Vector2(6, 2) * k), Pal.BONE)
				draw_rect(Rect2(at - Vector2(1, 3) * k, Vector2(2, 6) * k), Pal.BONE)
			elif on == 1:
				draw_rect(Rect2(at - Vector2.ONE * k, Vector2.ONE * 2.0 * k), Pal.STEEL)
