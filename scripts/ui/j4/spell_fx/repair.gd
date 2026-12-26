# Naprawa (machines_repair_all, 25.12.2026): klucz we wnęce obraca zębatkę o dwa skoki, wylatuje nad planszę i nad
# pułapkami rozpada się na śruby – po jednej na pułapkę, wszystkie naraz. Od lewej: skok klucza, snop iskier
# spawania, zielona mgła od stóp. Nie rani stworów – bez rozbłysku planszy. Taśmy i czasy: data/spell_fx/repair.json.
# Śruba dolatuje w klatce uderzenia swojej taśmy `hit` (shard_s = hit_frame / fps), dalsze lecą o `step` dłużej.
# Paski życia pułapek rosną już przy pociągnięciu (logika), nie tutaj.
extends RefCounted


func play(ctx: RefCounted) -> void:
	ctx.sfx("skill_repair_cast")
	ctx.tape("cast", ctx.chamber)
	if not ctx.applied or ctx.traps.is_empty():
		ctx.impact()
		return
	await ctx.wait(ctx.param("cast_s"))
	var traps: Array = ctx.traps.duplicate()
	traps.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a["feet"].x < b["feet"].x)
	var split := _split_point(ctx, traps)
	if not ctx.still:
		var wrench: Control = ctx.fly("fly", ctx.chamber, split, ctx.param("fly_s"), ctx.param("arc"))
		await wrench.arrived
	var step := minf(ctx.param("trap_step_s"), ctx.param("sweep_max_s") / maxf(1.0, traps.size() - 1.0))
	var first: Control = null
	for i in traps.size():
		var feet: Vector2 = traps[i]["feet"]
		var late := step * i
		if not ctx.still:
			var bolt := feet + Vector2(ctx.param("bolt_dx"), ctx.param("bolt_dy"))
			ctx.fly("shard", split, bolt, ctx.param("shard_s") + late, ctx.param("shard_arc"),
				{"flip": bolt.x > split.x})
		var weld: Control = ctx.tape("hit", feet, {"delay": late})
		if first == null:
			first = weld
	await first.hit
	ctx.impact()
	ctx.sfx("skill_repair_hit")
	ctx.shake(int(ctx.param("shake_px")), int(ctx.param("shake_frames")))


## Miejsce rozpadu klucza: środek między skrajnymi pułapkami, nad najwyższą z nich.
func _split_point(ctx: RefCounted, traps: Array) -> Vector2:
	var top: float = traps[0]["feet"].y
	for t: Dictionary in traps:
		top = minf(top, t["feet"].y)
	return Vector2((traps[0]["feet"].x + traps[-1]["feet"].x) * 0.5, top - ctx.param("split_up"))
