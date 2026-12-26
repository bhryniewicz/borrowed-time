# Ekran bębnów przy rzuconym zaklęciu (25.12.2026): prąd obiega ramę i szczeliny okna 3×3, iskry – pola z symbolem
# zaklęcia, potem symbole skręcają się w warkocz i korytarzem przy krawędzi panelu (_lane.gd: obok licznika i zasobów)
# wpadają do komory. Wszystko pod symbolami bębnów (rysuje je hub), więc wynik kręcenia widać cały czas.
# Taśmy i czasy: data/spell_fx/_screen.json.
# Gra razem ze skryptem zaklęcia, a ten wypuszcza pocisk z komory po ok. 0,2–0,33 s – dlatego całość jest
# przyspieszona (`*_speed`, `travel_*`), a klatka uderzenia taśmy `impact` wypada w chwili dolotu symboli.
# „Ogranicz ruch”: nieruchomy błysk ramy, pól i komory, bez lotu.
extends RefCounted

const LANE := preload("res://scripts/ui/j4/spell_fx/_lane.gd")


func play(ctx: RefCounted) -> void:
	var params: Dictionary = ctx.cfg["params"]
	var hue := str((params["hue"] as Dictionary).get(ctx.id, params["hue_default"]))
	ctx.tape("cast_" + hue, ctx.reels.get_center(), {"speed": ctx.param("cast_speed")})
	var bare: bool = ctx.id in (params["own_cells"] as Array)  # zaklęcie ma własne iskry na polach
	var travel := "travel_" + str(ctx.id)
	var flies: bool = not ctx.still and (ctx.cfg["tapes"] as Dictionary).has(travel)  # bez taśmy – sam błysk pól i komory
	var from := _nearest_first(ctx)
	for i in from.size():
		var at := from[i]
		if not bare:
			ctx.tape("cell_" + hue, at, {"speed": ctx.param("cell_speed")})
		if flies:
			ctx.fly(travel, at, ctx.chamber, ctx.param("travel_s"), 0.0, {
				"path": LANE.path(at, ctx.chamber, ctx.reels.get_center()),
				"delay": _travel_at(ctx, i, from.size()),
				"speed": _once(ctx, travel, ctx.param("travel_s")),
			})
	var gulp: Control = ctx.tape("impact_" + hue, ctx.chamber, {"delay": _gulp_delay(ctx, "impact_" + hue)})
	ctx.panel.move_child(gulp, 0)  # pod taśmą zaklęcia we wnęce
	await gulp.hit
	ctx.sfx("reel_battle_overload" if ctx.overload else "reel_battle_assemble")
	ctx.impact()


## Środki pól z symbolem zaklęcia, od najbliższego komorze – wpadają sznurem, nie sztywną kratą.
func _nearest_first(ctx: RefCounted) -> Array[Vector2]:
	var out: Array[Vector2] = []
	for i: int in ctx.hit_cells:
		out.append((ctx.cells[i] as Rect2).get_center())
	var to: Vector2 = ctx.chamber
	out.sort_custom(func(a: Vector2, b: Vector2) -> bool:
		return to.distance_squared_to(a) < to.distance_squared_to(b))
	return out


## Start `i`-tego z `n` symboli; ostatni rusza zawsze w tej samej chwili (`travel_at` + `travel_spread_s`).
func _travel_at(ctx: RefCounted, i: int, n: int) -> float:
	var k := 1.0 if n < 2 else float(i) / (n - 1)
	return ctx.param("travel_at") + ctx.param("travel_spread_s") * k


## Tempo, przy którym taśma `phase` przechodzi raz w `s` sekund.
func _once(ctx: RefCounted, phase: String, s: float) -> float:
	var t: Dictionary = ctx.cfg["tapes"][phase]
	return float(t["frames"]) / float(t["fps"]) / s


## Opóźnienie, po którym klatka uderzenia taśmy `phase` wypada w chwili dolotu ostatniego symbolu.
func _gulp_delay(ctx: RefCounted, phase: String) -> float:
	var t: Dictionary = ctx.cfg["tapes"][phase]
	var lead := float(t["hit_frame"]) / float(t["fps"])
	return maxf(0.0, _travel_at(ctx, 0, 1) + ctx.param("travel_s") - lead)
