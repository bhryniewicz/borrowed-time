# WYŁADOWANIE TŁUMU (Kondensator strachu): z pułapki wysuwa się cewka, zapala na niebiesko i strzela w najbliższego
# stwora, a prąd od razu spina siatką wszystkich na sali: sąsiadów wprost, dalsze pary łukiem nad głowami. Każdy
# kolejny stwór dokłada łuk do każdego z pozostałych, więc przy większym tłumie siatka jest gęstsza.
# Taśmy i czasy: data/trap_ability_fx/fear_condenser.json.
extends "res://scripts/ui/trap_abilities/_base.gd"

const TEMPO := 4  # tyle różnych szybkości łuków, żeby nie migały równo


func play_cast(ctx: RefCounted) -> void:
	var crowd: Array[Dictionary] = []
	crowd.assign(ctx.targets)
	crowd.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["chest"].x < b["chest"].x)
	var at: Vector2 = ctx.trap_at()["center"]
	var c: Dictionary = ctx.cfg["tapes"]["cast"]
	ctx.tape("cast", at)
	await ctx.wait(float(c["hit_frame"]) / float(c["fps"]))
	_feed(ctx, at - Vector2(0, ctx.param("coil_up")), crowd)
	_net(ctx, crowd)
	for t in crowd:
		ctx.tape("hit", t["chest"], {"scale": int(ctx.param("boss_scale", 1.0)) if bool(t["boss"]) else 1})
	ctx.shake(int(ctx.param("shake_px")), int(ctx.param("shake_frames")))
	await ctx.wait(ctx.param("impact_s"))
	ctx.impact()


## Prąd z cewki do najbliższego stwora.
func _feed(ctx: RefCounted, from: Vector2, crowd: Array[Dictionary]) -> void:
	var best := Vector2.INF
	for t in crowd:
		if from.distance_to(t["chest"]) < from.distance_to(best):
			best = t["chest"]
	if best.is_finite():
		_line(ctx, from, best, 0, 0.0)


## Każdy z każdym: `gap` = o ile miejsc dalej stoi drugi; im dalej, tym wyższy i późniejszy łuk. Gasną razem.
func _net(ctx: RefCounted, crowd: Array[Dictionary]) -> void:
	var top: float = (ctx.field() as Rect2).position.y + ctx.param("top_margin")
	var n := 1
	for gap in range(1, crowd.size()):
		for i in crowd.size() - gap:
			var spot := "chest" if gap == 1 else "head"
			var a: Vector2 = crowd[i][spot]
			var b: Vector2 = crowd[i + gap][spot]
			var late: float = ctx.param("step_s") * (gap - 1)
			if gap == 1:
				_line(ctx, a, b, n, late)
			else:
				var peak := (a + b) * 0.5
				peak.y = maxf(top, minf(a.y, b.y) - ctx.param("peak_up") * (gap - 1))
				_line(ctx, a, peak, n, late)
				_line(ctx, peak, b, n + 1, late)
			n += 1


## Łuk z odcinków zbliżonych do długości klatki, żeby piksele się nie rozciągały.
func _line(ctx: RefCounted, from: Vector2, to: Vector2, seed_i: int, late: float) -> void:
	var parts := maxi(1, roundi(from.distance_to(to) / float(ctx.cfg["tapes"]["arc"]["frame_w"])))
	for i in parts:
		var k := seed_i + i
		ctx.span("arc", from.lerp(to, float(i) / parts), from.lerp(to, float(i + 1) / parts), {
			"delay": late, "loop_s": ctx.param("net_s") - late, "backward": k % 2 == 1,
			"speed": 1.0 + ctx.param("tempo_step") * (k % TEMPO)})
