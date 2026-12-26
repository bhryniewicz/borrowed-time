# Rozruch / Overdrive (machines_boost_timed, 25.12.2026): zębatka we wnęce zrywa się do obrotu, z niej do każdej
# pułapki leci osobne koło w prądzie i parze; pułapka dostaje kopnięcie u podstawy, potem krótkie zwarcia.
# Cele to ctx.traps (nie stwory) – bez rozbłysku planszy. Taśmy i czasy: data/spell_fx/frenzy.json.
extends RefCounted


func play(ctx: RefCounted) -> void:
	ctx.sfx("skill_frenzy_cast")
	ctx.tape("cast", ctx.chamber)
	if not ctx.applied or ctx.traps.is_empty():
		ctx.impact()
		return
	await ctx.wait(ctx.param("cast_s"))
	var traps: Array[Dictionary] = _nearest_first(ctx)
	var wheels: Array[Control] = []
	for i: int in traps.size():
		var k := float(i) / maxf(1.0, traps.size() - 1.0)  # 0 – najbliższa pułapka, 1 – najdalsza
		var delay := minf(ctx.param("split_s") * i, ctx.param("split_max_s") * k)
		var wheel: Control = ctx.fly("fly", ctx.chamber, traps[i]["center"], ctx.param("fly_s"),
			ctx.param("arc") + ctx.param("arc_fan") * k, {"delay": delay})
		wheel.arrived.connect(_kick.bind(ctx, traps[i], i == 0), CONNECT_ONE_SHOT)
		wheels.append(wheel)
	await wheels.back().finished


## Prąd idzie od automatu w głąb sali; smugi rozchodzą się wachlarzem (do bliższych wyżej, do dalszych niżej).
func _nearest_first(ctx: RefCounted) -> Array[Dictionary]:
	var out: Array[Dictionary] = ctx.traps.duplicate()
	var from: Vector2 = ctx.chamber
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return from.distance_squared_to(a["center"]) < from.distance_squared_to(b["center"]))
	return out


## Koło doleciało: kopnięcie rozruchowe u podstawy, po nim zwarcia. Pierwsza pułapka = moment skutku.
func _kick(ctx: RefCounted, trap: Dictionary, first: bool) -> void:
	var ring: Control = ctx.tape("hit", trap["feet"], {"z": 1})
	if not ctx.still:  # „Ogranicz ruch”: jedna klatka kopnięcia wystarczy
		ctx.tape("spark", trap["feet"], {"delay": ctx.param("spark_delay"), "loop_s": ctx.param("spark_s")})
	if first:
		ring.hit.connect(_impact.bind(ctx), CONNECT_ONE_SHOT)


func _impact(ctx: RefCounted) -> void:
	ctx.impact()
	ctx.sfx("skill_frenzy_stamp")
	ctx.shake(int(ctx.param("shake_px")), int(ctx.param("shake_frames")))
