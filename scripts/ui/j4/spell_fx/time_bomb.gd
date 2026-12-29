# Bomba zegarowa (enemies_bomb_delayed, 28.12.2026). Bomba żyje dłużej niż pokaz i chodzi według logiki, więc rysuje ją
# _hall_bomb.gd (upadek, tykanie, wybuch, odłamki, osmalona posadzka). Ten skrypt tylko trzyma efekt na całą salę
# (skill_screen_fx.gd: krawędzie czerwienieją) aż do wybuchu – wtedy błysk i fala idą od miejsca bomby.
extends RefCounted


func play(ctx: RefCounted) -> void:
	var bomb: Node = ctx.hub.bomb
	if ctx.applied and bomb.ticking():
		ctx.endless = true
		ctx.center = bomb.center()
		await bomb.burst
	ctx.impact()
