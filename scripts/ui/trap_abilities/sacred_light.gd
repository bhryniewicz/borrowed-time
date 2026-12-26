# OŚLEPIENIE (Święte światło): przysłona zamyka się na soczewce i puszcza krótki błysk – poświata tylko przy pułapce,
# cienkie promienie, które od razu gasną, i po jednej nitce światła do każdego oślepionego. Wszystko za stworami i ich
# paskami; sala nie ciemnieje ani nie bieleje. Oślepiony dostaje iskrę w oko, a potem mały znak stanu `blind` nad
# głową – rysuje go hub (MARKS) dokładnie tyle, ile trwa stan.
# „Ogranicz ruch”: nieruchomy, słabszy błysk. Taśma i czasy: data/trap_ability_fx/sacred_light.json.
extends "res://scripts/ui/trap_abilities/_base.gd"

const PX := 2.0
const STEPS := 4.0  # gaśnie skokami
const FLAT := 0.7  # rozbłysk lekko spłaszczony, jak posadzka
const SHORT := 0.62  # co drugi promień krótszy
const STILL_U := 0.3


func play_cast(ctx: RefCounted) -> void:
	var crowd: Array[Dictionary] = []
	crowd.assign(ctx.targets)
	var me: Dictionary = ctx.trap_at()
	var muzzle: Vector2 = ctx.snapped2(me["muzzle"])
	var right: bool = muzzle.x > (me["center"] as Vector2).x  # taśma: przysłona po lewej stronie lufy
	var k: float = ctx.param("still_alpha") if ctx.still else 1.0
	await ctx.tape("cast", muzzle, {"flip": right, "tint": Color(Color.WHITE, k)}).hit
	_glow(ctx, muzzle, k)
	_rays(ctx, muzzle, k)
	for t in crowd:
		var g: Dictionary = ctx.victim_at(int(t["id"]))
		if not g.is_empty():
			_beam(ctx, muzzle, _eyes(ctx, g), k)
			_glint(ctx, _eyes(ctx, g), k * ctx.param("boss_scale", 1.0) if bool(g["boss"]) else k)
	ctx.impact()


## Poświata przy soczewce: trzy schodkowane koła.
func _glow(ctx: RefCounted, at: Vector2, k: float) -> void:
	var r: float = ctx.param("glow_r")
	var alpha: float = ctx.param("glow_alpha") * k
	ctx.paint(ctx.param("glow_s"), func(ci: Control, u: float) -> void:
		for i in 3:
			_disc(ci, at, r * (i + 1) / 3.0, Color(Pal.BONE, alpha * _fade(u) / 3.0)), "mid", 0.0, STILL_U)


## Cienkie kreski lecą od soczewki na zewnątrz i gasną.
func _rays(ctx: RefCounted, at: Vector2, k: float) -> void:
	var n := int(ctx.param("rays"))
	var from: float = ctx.param("ray_from")
	var far: float = ctx.param("ray_len")
	var part: float = ctx.param("ray_part")
	var alpha: float = ctx.param("ray_alpha") * k
	ctx.paint(ctx.param("ray_s"), func(ci: Control, u: float) -> void:
		var out := 1.0 - pow(1.0 - u, 2.0)
		for i in n:
			var dir := Vector2.from_angle(TAU * (i + 0.5) / n) * Vector2(1.0, FLAT)
			var reach := far * (1.0 if i % 2 == 0 else SHORT)
			var a := from + reach * out * (1.0 - part)
			_line(ci, at + dir * a, at + dir * (a + reach * part * (1.0 - u * 0.5)), PX,
				Color(Pal.BONE if i % 2 == 0 else Pal.STEEL, alpha * _fade(u))), "mid", 0.0, STILL_U)


## Nitka światła od soczewki do oczu oślepionego.
func _beam(ctx: RefCounted, from: Vector2, to: Vector2, k: float) -> void:
	var start := from.move_toward(to, ctx.param("ray_from"))
	var alpha: float = ctx.param("beam_alpha") * k
	ctx.paint(ctx.param("beam_s"), func(ci: Control, u: float) -> void:
		var tail := start.lerp(to, maxf(0.0, u * 2.0 - 1.0))
		if u < 0.5:
			_line(ci, tail, to, PX * 3.0, Color(Pal.STEEL, alpha * 0.4 * _fade(u)))
		_line(ci, tail, to, PX, Color(Pal.BONE, alpha * _fade(u))), "mid", 0.0, STILL_U)


## Mała iskra w oku: krzyż, który się zwija.
func _glint(ctx: RefCounted, at: Vector2, k: float) -> void:
	var r: float = ctx.param("glint_r") * k
	ctx.paint(ctx.param("glint_s"), func(ci: Control, u: float) -> void:
		var c: Vector2 = ctx.snapped2(at)
		var arm := maxf(PX, snappedf(r * (1.0 - u), PX))
		for q: Array in [[arm, PX * 0.5, Pal.STEEL], [snappedf(arm * 0.5, PX), PX, Pal.BONE]]:
			var long: float = q[0]
			var thin: float = q[1]
			ci.draw_rect(Rect2(c - Vector2(long, thin), Vector2(long, thin) * 2.0), q[2])
			ci.draw_rect(Rect2(c - Vector2(thin, long), Vector2(thin, long) * 2.0), q[2]),
		"over", ctx.param("glint_delay_s"), STILL_U)


static func _fade(u: float) -> float:
	return 1.0 - floorf(u * STEPS) / STEPS


## Linia z klocków 2 px; klocki nie zachodzą na siebie, więc krycie jest równe.
static func _line(ci: Control, a: Vector2, b: Vector2, thick: float, c: Color) -> void:
	var d := b - a
	var n := int(maxf(absf(d.x), absf(d.y)) / PX)
	var side := Vector2(PX, thick) if absf(d.x) >= absf(d.y) else Vector2(thick, PX)
	for i in n:
		ci.draw_rect(Rect2((a + d * (float(i) / n)).snapped(Vector2.ONE * PX) - (side * 0.5).floor(), side), c)


static func _disc(ci: Control, at: Vector2, r: float, c: Color) -> void:
	var step := PX * 2.0
	var y := -r
	while y < r:
		var half := snappedf(sqrt(maxf(0.0, r * r - (y + PX) * (y + PX))), step)
		ci.draw_rect(Rect2(at.x - half, at.y + snappedf(y, step), half * 2.0, step), c)
		y += step


## Pysk stwora: stwory są zwrócone w prawo, więc głowa jest trochę na prawo od środka (ułamki wysokości).
static func _eyes(ctx: RefCounted, g: Dictionary) -> Vector2:
	var tall: float = (g["rect"] as Rect2).size.y
	var who := "boss_eyes" if bool(g["boss"]) else "eyes"
	return g["head"] + Vector2(ctx.param(who + "_side"), ctx.param(who + "_down")) * tall
