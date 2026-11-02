# ScarLine – rany Drzewa Blizn rysowane pikselowo do Image świata 720×700 (na ekranie ×3). Port `bez()`, `arcPts()`,
# `trim()` i `stroke()` z makiety ScreenScarTree (system designu, D56): wyryta = obrys `ink` r3, rana `scab` r2,
# rdzeń `blood` + blik `alarm` co 7 punktów, szwy w kolorze gałęzi co 10; otwarta = szew `flesh-dark` co 9;
# zablokowana = kreski `panel`. Krew ograniczona: rdzeń `scab`, bez bliku (linie bez `blood`).
# `progress` (0–1) = długość rany przy wyryciu – Animator `carve`: 10 skoków po 1/10 (Q-057).
class_name ScarLine
extends RefCounted

const OWNED := &"owned"
const OPEN := &"open"
const LOCKED := &"locked"

var points: PackedVector2Array = PackedVector2Array()
var state: StringName = LOCKED
var color: Color = Pal.FLESH
var progress := 1.0


func _init(p_points: PackedVector2Array = PackedVector2Array(), p_state: StringName = LOCKED,
		p_color: Color = Pal.FLESH) -> void:
	points = p_points
	state = p_state
	color = p_color


## Punkty widoczne przy bieżącym `progress` (co najmniej 1).
func visible_points() -> PackedVector2Array:
	if progress >= 1.0 or points.size() <= 1:
		return points
	return points.slice(0, maxi(1, floori(points.size() * progress)))


func paint(img: Image, reduced: bool) -> void:
	stroke(img, visible_points(), state, color, reduced)


## Krzywa Béziera 2. stopnia od a do b, wygięta o `bend` × długość (makieta: n = ceil(L × 1,6)).
static func bez(a: Vector2, b: Vector2, bend: float) -> PackedVector2Array:
	var m := (a + b) * 0.5
	var d := b - a
	var c := Vector2(m.x - d.y * bend, m.y + d.x * bend)
	var n := ceili(maxf(d.length(), 1.0) * 1.6)
	var out := PackedVector2Array()
	for i in n + 1:
		var t := float(i) / n
		var u := 1.0 - t
		out.append(a * (u * u) + c * (2.0 * u * t) + b * (t * t))
	return out


## Łuk okręgu (środek, promień) od kąta a0 do a1 w stopniach.
static func arc(center: Vector2, radius: float, a0: float, a1: float) -> PackedVector2Array:
	var n := ceili(absf(a1 - a0) * radius / 57.3 * 1.6)
	var out := PackedVector2Array()
	for i in n + 1:
		var a := deg_to_rad(a0 + (a1 - a0) * i / maxi(n, 1))
		out.append(center + Vector2(cos(a), sin(a)) * radius)
	return out


## Odcina punkty bliżej niż ra od początku i rb od końca (linia nie wchodzi pod węzły).
static func trim(p: PackedVector2Array, ra: float, rb: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	if p.is_empty():
		return out
	var a := p[0]
	var b := p[p.size() - 1]
	for q in p:
		if q.distance_to(a) > ra and q.distance_to(b) > rb:
			out.append(q)
	return out


static func stroke(img: Image, p: PackedVector2Array, st: StringName, col: Color, reduced: bool) -> void:
	if p.is_empty():
		return
	if st == OWNED:
		for q in p:
			_disc(img, _r(q), 3, Pal.INK)
		for q in p:
			_disc(img, _r(q), 2, Pal.SCAB)
		for i in p.size():
			if reduced:
				continue
			_px(img, p[i], Pal.BLOOD)
			if i % 7 < 2:
				_px(img, p[i] - Vector2(0, 1), Pal.ALARM)
		var i := 6
		while i < p.size() - 4:
			var q := p[i]
			var nxt := p[i + 1] if i + 1 < p.size() else p[i - 1]
			var d := nxt - q
			var l := maxf(d.length(), 0.0001)
			var nrm := Vector2(-d.y / l, d.x / l)
			for o in range(-4, 5):
				if o != 0:
					_px(img, q + nrm * o + d / l * o * 0.35, col)
			i += 10
	elif st == OPEN:
		for q in p:
			_px(img, q, Pal.FLESH_DARK)
		var k := 4
		while k < p.size() - 4:
			var q := p[k]
			var nxt := p[k + 1] if k + 1 < p.size() else p[k - 1]
			var e := nxt - q
			var l := maxf(e.length(), 0.0001)
			for o in [-2, -1, 1, 2]:
				_px(img, q + Vector2(-e.y / l, e.x / l) * o, Pal.FLESH_DARK)
			k += 9
	else:
		for m in p.size():
			if m % 6 < 2:
				_px(img, p[m], Pal.PANEL)


## Zaokrąglenie jak Math.round w makiecie (połówki w górę).
static func _r(v: Vector2) -> Vector2i:
	return Vector2i(floori(v.x + 0.5), floori(v.y + 0.5))


static func _px(img: Image, v: Vector2, c: Color) -> void:
	var p := _r(v)
	if p.x >= 0 and p.y >= 0 and p.x < img.get_width() and p.y < img.get_height():
		img.set_pixelv(p, c)


## Koło jak disc() makiety: i² + j² ≤ r² + r/2 – wierszami (fill_rect przycina do obrazu).
static func _disc(img: Image, c: Vector2i, r: int, col: Color) -> void:
	for j in range(-r, r + 1):
		var w := floori(sqrt(maxf(0.0, r * r + r * 0.5 - j * j)))
		img.fill_rect(Rect2i(c.x - w, c.y + j, w * 2 + 1, 1), col)
