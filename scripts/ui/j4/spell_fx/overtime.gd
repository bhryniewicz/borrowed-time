# Nadgodziny (add_sand_instant, 25.12.2026): zegar we wnęce cofa wskazówki, struga piasku płynie z wnęki na obudowę
# licznika czasu, a na posadzce tarcza zegara cofa się o skok. Nie rani stworów – bez rozbłysku planszy.
# Taśmy i czasy: data/spell_fx/overtime.json. `stream` to cała droga piasku na nieruchomej taśmie (kotwica = wnęka).
extends RefCounted


func play(ctx: RefCounted) -> void:
	ctx.sfx("skill_overtime_cast")
	ctx.tape("cast", ctx.chamber)
	if not ctx.applied:
		ctx.impact()
		return
	ctx.tape("stream", ctx.chamber, {"delay": ctx.param("stream_delay_s")})
	# Tarcza leży na posadzce pod pułapkami (warstwa `ground`), z prawie pustym środkiem; krycie z danych.
	var see := Color(Color.WHITE, ctx.param("dial_alpha", 1.0))
	var dial: Control = ctx.tape("hit", ctx.ground.get_center(), {"delay": ctx.param("hit_delay_s"), "tint": see})
	await dial.hit
	ctx.impact()
	ctx.sfx("skill_overtime_stamp")
	ctx.shake(int(ctx.param("shake_px", 1.0)), int(ctx.param("shake_frames", 4.0)))
