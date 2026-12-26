# Wzór skryptu zaklęcia dla sondy (--demo): rzucenie → lot → uderzenie, na istniejących taśmach pułapek.
extends RefCounted


func play(ctx: RefCounted) -> void:
	ctx.tape("cast", ctx.chamber)
	await ctx.wait(ctx.param("cast_s"))
	var to: Vector2 = ctx.ground.get_center()
	var f: Control = ctx.fly("fly", ctx.chamber, to - Vector2(0, ctx.param("above")), ctx.param("fly_s"),
		ctx.param("arc"))
	await f.arrived
	var wave: Control = ctx.tape("hit", to)
	for t: Dictionary in ctx.targets:
		ctx.span("bolt", to - Vector2(0, ctx.param("above")), t["chest"])
	await wave.hit
	ctx.impact()
	ctx.flash(Pal.ASH_LIGHT)
	ctx.shake()
