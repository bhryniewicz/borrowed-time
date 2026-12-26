# Czyszczenie ogólne (enemies_smoke_timed, 26.12.2026): z wnęki bucha kłąb zielonego dymu, a na sali rusza dym
# (_hall_smoke.gd – sam trwa tyle, ile dym w logice, dlatego ten pokaz kończy się od razu po kłębie).
# Taśmy i liczby: data/spell_fx/cleanup.json.
extends RefCounted


func play(ctx: RefCounted) -> void:
	ctx.sfx("skill_cleanup_cast")
	var puff: Control = ctx.tape("cast", ctx.chamber)
	if not ctx.applied:
		ctx.impact()
		return
	await puff.hit
	ctx.hub.smoke.release()
	ctx.impact()
	ctx.shake(int(ctx.param("shake_px")), int(ctx.param("shake_frames")))
