# Pociągnięcie w trybie bitewnym (25.12.2026): obręcz zegara podskakuje i błyska, para bucha z jej boków, spod gzymsu
# ołtarza spływa zielony dym, a z osi wajchy lecą iskry. Bębny zostają odsłonięte; bez wstrząsu ekranu, bo gracz
# klika często. Kolejne pociągnięcia biorą na zmianę warianty a/b. Taśmy i przesunięcia: data/spell_fx/_pull.json
# (liczone od środka rzędu wnęk). „Ogranicz ruch”: sam błysk obręczy, bez pary, dymu i iskier.
# Panel z zaklęciami na kamieniach (29.12.2026) ma własny pokaz – łuki, zieleń, dźwignię; te taśmy są malowane pod
# dawny ołtarz (obręcz, gzyms) i nie grają.
extends RefCounted

const STONES := preload("res://scripts/ui/battle_spell_stones.gd")
const TURN := &"pull_fx_turn"  # licznik na dyspozytorze: skrypt pokazu powstaje od nowa przy każdym pociągnięciu


func play(ctx: RefCounted) -> void:
	if STONES.wanted():
		ctx.impact()
		return
	var turn := int(ctx.hub.get_meta(TURN, 0))
	ctx.hub.set_meta(TURN, 1 - turn)
	var near := "a" if turn == 0 else "b"
	var far := "b" if turn == 0 else "a"
	var rim: Control = ctx.tape("rim", _at(ctx, "rim_dx", "rim_dy"))
	if not ctx.still:
		var steam := {"delay": ctx.param("steam_delay"),
			"tint": Color(Color.WHITE, ctx.param("steam_alpha", 1.0))}  # świece prześwitują
		ctx.tape("steam_" + near, _at(ctx, "steam_l_dx", "steam_dy"), steam)
		ctx.tape("steam_" + far, _at(ctx, "steam_r_dx", "steam_dy"), steam.merged({"flip": true}))
		ctx.tape("mist", _at(ctx, "mist_dx", "mist_dy"), {"delay": ctx.param("mist_delay")})
		ctx.tape("spark_" + near, _at(ctx, "spark_dx", "spark_dy"))
	await rim.hit
	ctx.impact()


func _at(ctx: RefCounted, dx: String, dy: String) -> Vector2:
	return ctx.chamber + Vector2(ctx.param(dx), ctx.param(dy))
