# SoftLight – miękkie światło rysowane wielokątami z gradientem alfy w wierzchołkach (18.12.2026, moc klasy:
# oczy czaszki, snopy na bębny). Bez tekstur i shaderów: środek w pełnym kolorze, brzeg alfa 0 – interpolacja
# koloru między wierzchołkami daje gładki, malarski spadek (krawędź ma alfę 0, więc nie widać schodków).
# Kolor podaje wołający (Pal.* albo ich lerp/alfa); rysować na warstwie z BLEND_MODE_ADD (światło) albo
# zwykłej (cień, krew).
class_name SoftLight
extends RefCounted

## Profil spadku (promień względny → alfa względna) – przybliżenie gaussa.
const FALLOFF := [[0.0, 1.0], [0.28, 0.62], [0.62, 0.22], [1.0, 0.0]]
const SEG := 28


## Miękka plama (koło albo elipsa `squash`) o środku `c` i promieniu `r`.
static func disc(ci: CanvasItem, c: Vector2, r: float, col: Color, squash := Vector2.ONE, seg := SEG) -> void:
	if r <= 0.0 or col.a <= 0.0:
		return
	var dirs: Array[Vector2] = []
	for i in seg + 1:
		var a := float(i) / float(seg) * TAU
		dirs.append(Vector2(cos(a) * squash.x, sin(a) * squash.y))
	for k in FALLOFF.size() - 1:
		var r0: float = FALLOFF[k][0] * r
		var r1: float = FALLOFF[k + 1][0] * r
		var c0 := Color(col, col.a * float(FALLOFF[k][1]))
		var c1 := Color(col, col.a * float(FALLOFF[k + 1][1]))
		for i in seg:
			if r0 <= 0.0:
				ci.draw_polygon(PackedVector2Array([c, c + dirs[i] * r1, c + dirs[i + 1] * r1]),
					PackedColorArray([c0, c1, c1]))
			else:
				ci.draw_polygon(PackedVector2Array([c + dirs[i] * r0, c + dirs[i] * r1, c + dirs[i + 1] * r1,
					c + dirs[i + 1] * r0]), PackedColorArray([c0, c1, c1, c0]))


## Snop światła od `from` w kierunku `dir` (długość `ln`): u źródła szerokość `w0`, na końcu `w1`; jaśniejsza oś,
## brzegi i koniec alfa 0.
static func ray(ci: CanvasItem, from: Vector2, dir: Vector2, ln: float, w0: float, w1: float, col: Color) -> void:
	if ln <= 0.0 or col.a <= 0.0:
		return
	var d := dir.normalized()
	var p := Vector2(-d.y, d.x)
	var steps := [[0.0, 1.0], [0.35, 0.5], [1.0, 0.0]]
	for k in steps.size() - 1:
		var u0: float = steps[k][0]
		var u1: float = steps[k + 1][0]
		var a0 := Color(col, col.a * float(steps[k][1]))
		var a1 := Color(col, col.a * float(steps[k + 1][1]))
		var z := Color(col, 0.0)
		var m0 := from + d * ln * u0
		var m1 := from + d * ln * u1
		var h0 := lerpf(w0, w1, u0) * 0.5
		var h1 := lerpf(w0, w1, u1) * 0.5
		for s: float in [-1.0, 1.0]:
			ci.draw_polygon(PackedVector2Array([m0, m0 + p * h0 * s, m1 + p * h1 * s, m1]),
				PackedColorArray([a0, z, z, a1]))


## Pas o pionowym gradiencie (góra `top`, dół `bottom`) – zalanie, przygaszenie, smuga.
static func vband(ci: CanvasItem, r: Rect2, top: Color, bottom: Color) -> void:
	ci.draw_polygon(PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end,
		Vector2(r.position.x, r.end.y)]), PackedColorArray([top, top, bottom, bottom]))


## Miękka poświata wzdłuż krawędzi prostokąta: na krawędzi `col`, `pad` px na zewnątrz i do środka – alfa 0.
static func rim(ci: CanvasItem, r: Rect2, pad: float, col: Color) -> void:
	if col.a <= 0.0:
		return
	var z := Color(col, 0.0)
	var o := r.grow(pad)
	var i := r.grow(-pad)
	var corners := [[r.position, o.position, i.position],
		[Vector2(r.end.x, r.position.y), Vector2(o.end.x, o.position.y), Vector2(i.end.x, i.position.y)],
		[r.end, o.end, i.end], [Vector2(r.position.x, r.end.y), Vector2(o.position.x, o.end.y),
		Vector2(i.position.x, i.end.y)]]
	for k in 4:
		var a: Array = corners[k]
		var b: Array = corners[(k + 1) % 4]
		ci.draw_polygon(PackedVector2Array([a[0], a[1], b[1], b[0]]), PackedColorArray([col, z, z, col]))
		ci.draw_polygon(PackedVector2Array([a[0], a[2], b[2], b[0]]), PackedColorArray([col, z, z, col]))


## Stożek światła z punktu `from` na odcinek `l`–`r` (np. górna krawędź okna bębnów): źródło `col`, podstawa alfa
## `base_a` (względnie), boki 0 – „snop latarki”.
static func cone(ci: CanvasItem, from: Vector2, l: Vector2, r: Vector2, col: Color, base_a := 0.35) -> void:
	if col.a <= 0.0:
		return
	var m := l.lerp(r, 0.5)
	var b := Color(col, col.a * base_a)
	var z := Color(col, 0.0)
	ci.draw_polygon(PackedVector2Array([from, l, m]), PackedColorArray([col, z, b]))
	ci.draw_polygon(PackedVector2Array([from, m, r]), PackedColorArray([col, b, z]))
