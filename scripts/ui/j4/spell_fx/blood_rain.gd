# Deszcz monet (reels.rain_mode = bounty, 25.12.2026): do końca fali każdy zabity stwór daje monety. Bez deszczu
# i bez krwi: z chmurki we wnęce wyskakuje jedna moneta, leci nad linię stworów, po posadzce idzie fala i na każdym
# stworze odbija się znak nagrody (obręcz z monetą). Nie rani. Dymek „+N” nad zabitym rysuje cellar.gd.
# Taśmy i czasy: data/spell_fx/blood_rain.json. Smuga w `fly` jest wygięta po torze lotu – po zmianie arc/fly_s
# lub punktów lotu trzeba ją wyrenderować od nowa.
extends RefCounted


func play(ctx: RefCounted) -> void:
	ctx.sfx("skill_blood_rain_cast")
	ctx.tape("cast", ctx.chamber)
	if not ctx.applied:
		ctx.impact()
		return
	await ctx.wait(ctx.param("cast_s"))
	var ground: Rect2 = ctx.ground
	var from: Vector2 = ctx.chamber + Vector2(0.0, ctx.param("from_dy"))
	var to: Vector2 = ground.position + Vector2(ctx.param("to_dx"), ctx.param("to_dy"))
	var fly_s: float = ctx.param("fly_s")
	if not ctx.still:
		ctx.fly("fly", from, to, fly_s, ctx.param("arc"))
	# Fala czeka już w locie – rusza w tej samej klatce, w której moneta dolatuje.
	var wave: Control = ctx.tape("hit", ground.get_center(), {"delay": fly_s})
	await wave.hit
	ctx.impact()
	_marks(ctx, ground)
	ctx.sfx("skill_blood_rain_hit")
	ctx.shake(int(ctx.param("shake_px")), int(ctx.param("shake_frames")))


## Znaki od lewej, w tempie czoła fali, na stworach stojących TERAZ (od pociągnięcia pułapki część zabiły, a na ich
## pierścienie weszły nowe – nagroda obejmuje je tak samo). Boss tylko gdy stoi sam, bo jego obręcz zasłania stwory
## przed nim. Bez nikogo – jeden znak na posadzce.
func _marks(ctx: RefCounted, ground: Rect2) -> void:
	var sweep: float = ctx.param("sweep_s")
	var wall: WallView = ctx.hub.wall
	var to_ctx: Transform2D = (ctx.hub as Control).get_global_transform().affine_inverse() * wall.get_global_transform()
	var marked := false
	var ids := wall.victim_ids()
	for vid in ids:
		if wall.is_boss(vid) and ids.size() > 1:
			continue
		var box: Rect2 = to_ctx * wall.victim_box(vid)
		var chest := box.position + box.size * Vector2(0.5, 1.0 - TrapFx.CHEST)
		if not box.has_area() or chest.x < ground.position.x or chest.x > ground.end.x:
			continue
		marked = true
		var u := (chest.x - ground.position.x) / maxf(ground.size.x, 1.0)
		ctx.tape("mark", chest, {"delay": sweep * u, "z": 1})
	if not marked:
		ctx.tape("floor", ground.get_center(), {"delay": sweep * 0.5})
