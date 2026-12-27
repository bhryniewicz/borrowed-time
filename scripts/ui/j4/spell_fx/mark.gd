# Piętno (mark_timed, 25.12.2026): stalowy stempel wybija z wnęki rozgrzaną pieczęć, ta leci do JEDNEGO celu, wbija się
# w pierś i na chwilę zostaje nad głową. Taśmy i czasy: data/spell_fx/mark.json.
# Zdarzenie nie mówi, kto dostał Piętno: żywy boss, a bez niego stwór z trwającym mark_until (tylko odczyt).
extends RefCounted


func play(ctx: RefCounted) -> void:
	ctx.sfx("skill_mark_cast")
	ctx.tape("cast", ctx.chamber)
	if not ctx.applied:
		ctx.impact()
		return
	await ctx.wait(ctx.param("cast_s"))
	var wall: WallView = ctx.hub.wall
	var vid := _target_id()
	var box := _target_box(ctx, vid)
	var found := box.has_area()
	var chest: Vector2 = ctx.ground.get_center()
	if found:
		chest = box.position + box.size * Vector2(0.5, 1.0 - TrapFx.CHEST)
	var from: Vector2 = ctx.chamber + Vector2(0.0, ctx.param("fly_from_y"))
	var seal: Control = ctx.fly("fly", from, chest, ctx.param("fly_s"), ctx.param("arc"))
	await seal.arrived
	var brand: Control = ctx.tape("hit", chest)
	await brand.hit
	ctx.impact()
	ctx.sfx("skill_mark_stamp")
	ctx.shake(int(ctx.param("shake_px")), int(ctx.param("shake_frames")))
	await ctx.wait(ctx.param("over_delay_s"))
	if found and wall.victim_box(vid).has_area():  # cel mógł tymczasem paść
		box = _target_box(ctx, vid)
		var gap: float = ctx.param("over_gap_boss" if wall.is_boss(vid) else "over_gap")
		var over: Control = ctx.tape("over", Vector2(box.get_center().x, box.position.y - gap), {"z": 1})
		var hub: Control = ctx.hub if ctx.hub is Control else wall
		over.follow = func() -> Vector2:
			var now := wall.victim_box(vid) if is_instance_valid(wall) else Rect2()
			if not now.has_area():
				return Vector2.INF
			now = hub.get_global_transform().affine_inverse() * wall.get_global_transform() * now
			return Vector2(now.get_center().x, now.position.y - gap)


## Prostokąt celu w chwili odlotu (stwór mógł zejść z miejsca od pociągnięcia); pusty = cel już padł.
func _target_box(ctx: RefCounted, vid: int) -> Rect2:
	if vid < 0:
		return Rect2()
	var wall: WallView = ctx.hub.wall
	var live := wall.victim_box(vid)
	if live.has_area():
		var to: Transform2D = ctx.hub.get_global_transform().affine_inverse() * wall.get_global_transform()
		return to * live
	for t: Dictionary in ctx.targets:
		if int(t["id"]) == vid:
			return t["rect"]
	return Rect2()


## Ta sama kolejność co PhaseSystem.mark_target: żywy boss, potem stwór z najświeższym Piętnem.
func _target_id() -> int:
	if Run.phase.boss_hp > 0:
		return Run.phase.boss_id
	var best := -1
	var until := Run.life_time_ticks
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		if v.mark_until > until:
			until = v.mark_until
			best = v.id
	return best
