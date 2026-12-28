# Tor symboli z pól bębnów do komór ołtarza (26.12.2026): pod symbolami w bok, potem prostym korytarzem przy krawędzi
# panelu i od boku do komory – nigdy przez licznik czasu, stawki ani zasoby. Wspólny dla zbierania (BattleSkin)
# i rzuconego zaklęcia (_screen.gd). Miejsca liczone od środka okna bębnów (panel v6).
extends RefCounted

const SIDE := 212.0  # oś korytarza od osi panelu
const TOP := 224.0  # początek i koniec prostej, od środka okna w dół
const BOTTOM := 440.0  # poniżej kieszeni waluty: pierwszy rząd kamieni leży tuż pod nią
const IN := 0.55  # długość uchwytów łuków (część drogi)


static func path(from: Vector2, to: Vector2, center: Vector2) -> Curve2D:
	var x := center.x + (SIDE if to.x > center.x else -SIDE)
	var top := Vector2(x, center.y + TOP)
	var low := Vector2(x, center.y + BOTTOM)
	var c := Curve2D.new()
	c.add_point(from, Vector2.ZERO, Vector2((x - from.x) * IN, 0.0))
	c.add_point(top, Vector2(0.0, (from.y - top.y) * IN), Vector2.ZERO)
	c.add_point(low, Vector2.ZERO, Vector2(0.0, (to.y - low.y) * IN))
	c.add_point(to, Vector2((x - to.x) * IN, 0.0))
	return c


## Punkt toru w części `u` długości (0…1).
static func at(c: Curve2D, u: float) -> Vector2:
	return c.sample_baked(clampf(u, 0.0, 1.0) * c.get_baked_length())
