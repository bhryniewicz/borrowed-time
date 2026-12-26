# Wybuch (enemies_damage_all, 25.12.2026): z ołtarza wyjeżdża kapsuła kotłowa, rozgrzewa się i startuje, wysokim łukiem
# leci na środek linii stworów i pęka – skutek (ctx.impact) pada w klatce błysku. count = kolejne, słabsze wybuchy
# po bokach. Pusta sala – wybuch na posadzce. „Ogranicz ruch”: kapsuła i kula ognia jako stojące klatki, bez dymu lotu.
# Taśmy i czasy: data/spell_fx/blast.json. Kotwica `hit` to linia stóp.
extends RefCounted


func play(ctx: RefCounted) -> void:
	ctx.sfx("skill_blast_cast")
	var cast: Control = ctx.tape("cast", ctx.chamber)
	if not ctx.applied and not ctx.targets.is_empty():
		ctx.impact()
		return
	# Klatka startu: kapsuły nie ma już w `cast`, dalej prowadzi ją `fly`.
	await cast.hit
	var from: Vector2 = ctx.chamber + Vector2(0.0, ctx.param("launch_dy"))
	var to := _middle(ctx)
	_smoke(ctx, from, to)
	var bomb: Control = ctx.fly("fly", from, to, ctx.param("fly_s"), ctx.param("arc"))
	await bomb.arrived
	await _burst(ctx, to, 0)
	var rounds := 1 if ctx.still else clampi(ctx.count, 1, int(ctx.param("rounds_max")))
	for n in range(1, rounds):
		await ctx.wait(ctx.param("again_s"))
		var side := 1.0 if n % 2 == 0 else -1.0
		await _burst(ctx, to + Vector2(side * ctx.param("again_dx"), ctx.param("again_dy")), n)


## Jeden wybuch; wraca w klatce błysku. Pierwszy to chwila skutku: znikają zabici.
func _burst(ctx: RefCounted, at: Vector2, n: int) -> void:
	var opts := {} if n == 0 else {"speed": ctx.param("again_speed"), "flip": n % 2 == 1}
	var boom: Control = ctx.tape("hit", at, opts)
	await boom.hit
	ctx.sfx("skill_blast_hit")
	_flash(ctx, ctx.param("flash_a" if n == 0 else "again_flash_a"))
	ctx.shake(int(ctx.param("shake_px")), int(ctx.param("shake_frames")))
	if n == 0:
		ctx.impact()
		ctx.hit_stop()


## Kłęby dymu na torze kapsuły (ten sam łuk co w ctx.fly), każdy w chwili jej przelotu.
func _smoke(ctx: RefCounted, from: Vector2, to: Vector2) -> void:
	if ctx.still:
		return
	var fly_s: float = ctx.param("fly_s")
	var step: float = maxf(ctx.param("trail_every_s"), 0.01)
	var mid: Vector2 = (from + to) * 0.5 - Vector2(0.0, ctx.param("arc"))
	var t := step
	while t < fly_s - ctx.param("trail_stop_s"):
		var u := t / fly_s
		ctx.tape("trail", from.lerp(mid, u).lerp(mid.lerp(to, u), u), {"delay": t})
		t += step


## Błysk sali pod kulą ognia – nad nią zszarzałby jej biel.
func _flash(ctx: RefCounted, alpha: float) -> void:
	var before: int = ctx.board.get_child_count()
	ctx.flash(Pal.ALARM, alpha, ctx.param("flash_s"))
	if ctx.board.get_child_count() > before:
		ctx.board.move_child(ctx.board.get_child(-1), 0)


## Środek linii stworów; od środka pasa najwyżej o side_max, żeby pierścień objął całą linię.
func _middle(ctx: RefCounted) -> Vector2:
	var ground: Vector2 = ctx.ground.get_center()
	if ctx.targets.is_empty():
		return ground
	var sum := Vector2.ZERO
	for t: Dictionary in ctx.targets:
		sum += t["feet"]
	var side: float = ctx.param("side_max")
	var mid: Vector2 = sum / ctx.targets.size()
	return Vector2(clampf(mid.x, ground.x - side, ground.x + side), clampf(mid.y, ctx.ground.position.y, ctx.ground.end.y))
