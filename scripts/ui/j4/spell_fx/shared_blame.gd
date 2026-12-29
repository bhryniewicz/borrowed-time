# Wspólna wina (trap_damage_shared_timed, 28.12.2026): z góry spada wielka pieczęć i przybija posadzkę; w miejscu
# uderzenia zostaje lak, a z niego do wszystkich stworów wybiegają łańcuchy. Lak, łańcuchy i czerwony impuls przy każdej
# porcji obrażeń rysuje do końca zaklęcia _hall_bonds.gd. Taśmy i liczby: data/spell_fx/shared_blame.json.
extends RefCounted


func play(ctx: RefCounted) -> void:
	ctx.sfx("skill_mark_cast")
	if not ctx.applied:
		ctx.impact()
		return
	var stamp: Control = ctx.tape("stamp", ctx.hub.bonds.seal_at(ctx.field), {"z": 1})
	await stamp.hit
	ctx.hub.bonds.release(ctx.id)
	ctx.impact()
	ctx.sfx("skill_mark_stamp")
	ctx.shake(int(ctx.param("shake_px")), int(ctx.param("shake_frames")))
