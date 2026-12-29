# Wyścig szczurów (enemies_brawl_timed, 28.12.2026): po posadzce od środka sali rozbiegają się smugi pazurów, a z góry
# sypią się podarte teczki, krawaty i identyfikatory i zostają chwilę na kamieniach. Same szarpaniny między stworami
# (przy każdym hall_brawl_hit, do końca zaklęcia) rysuje _hall_bonds.gd. Taśmy i liczby: data/spell_fx/rat_race.json.
extends RefCounted

const PAPERS: Array[String] = ["folder", "tie", "card"]


func play(ctx: RefCounted) -> void:
	ctx.sfx("skill_mark_cast")
	if not ctx.applied:
		ctx.impact()
		return
	await ctx.wait(ctx.param("lead_s"))
	_papers(ctx)
	var first: Control
	for c: Array in ctx.cfg["params"]["claws"]:  # [taśma, x i y w części pola, w którą stronę, opóźnienie]
		var at: Vector2 = ctx.field.position + ctx.field.size * Vector2(c[1], c[2])
		var gash: Control = ctx.tape("claw_" + str(c[0]), at, {"flip": float(c[3]) < 0.0, "delay": float(c[4])})
		if first == null:
			first = gash
	await first.hit
	ctx.hub.bonds.release(ctx.id)
	ctx.impact()
	ctx.sfx("skill_blast_hit")
	ctx.shake(int(ctx.param("shake_px")), int(ctx.param("shake_frames")))


func _papers(ctx: RefCounted) -> void:
	var s: Array = ctx.cfg["params"]["paper_s"]
	var n := int(ctx.param("papers"))
	for i in n:
		var kind := PAPERS[i % PAPERS.size()]
		var x: float = ctx.field.size.x * (i + ReelWinFxKit.hash01(i, 1)) / n
		var y: float = ctx.field.size.y * lerpf(ctx.param("floor_from"), ctx.param("floor_to"), ReelWinFxKit.hash01(i, 2))
		var to: Vector2 = ctx.field.position + Vector2(x, y)
		var from := Vector2(to.x + (ReelWinFxKit.hash01(i, 3) - 0.5) * 2.0 * ctx.param("paper_drift"),
			ctx.param("paper_top"))
		var sheet: Control = ctx.fly(kind, from, to, lerpf(s[0], s[1], ReelWinFxKit.hash01(i, 4)), 0.0, {
			"layer": ctx.board, "path": _flutter(from, to, ctx.param("sway") * (1.0 if i % 2 == 0 else -1.0)),
			"delay": ctx.param("paper_spread_s") * ReelWinFxKit.hash01(i, 5)})
		sheet.arrived.connect(func() -> void: ctx.tape("lie_" + kind, to, {"flip": i % 4 > 1}), CONNECT_ONE_SHOT)


## Tor kartki: buja się na boki, coraz słabiej ku posadzce.
static func _flutter(from: Vector2, to: Vector2, sway: float) -> Curve2D:
	var c := Curve2D.new()
	for i in 13:
		var u := i / 12.0
		c.add_point(from.lerp(to, u) + Vector2(sin(u * TAU * 1.5) * sway * (1.0 - u), 0.0))
	return c
