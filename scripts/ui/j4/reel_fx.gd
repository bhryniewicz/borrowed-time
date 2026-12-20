# ReelFx – efekty łączące trafioną linię automatu (natywnie w Godocie; makieta v3: art/anim_v3/reels_src/symbols/kits
# – efekty z flagą LINE_FX – oraz mock/fx/layer.py: cięcie `_slash`, nici Pieczęci `_scatter_links`). Uproszczone
# wersje wektorowe (antyaliasing – to efekt ilustracji, nie UI): krew – żyła z kapiącymi kroplami, dusza – dwie
# splecione wstęgi, czaszka – pęknięcie, klucz – łańcuch, który pęka, korona – szyna z błyskiem, klepsydra –
# struga ziaren, pieczęć – trójkąt (wielokąt) nici z okiem demona, ocalony – smuga łaski z aureolami nad
# polami i drobinami światła ulatującymi w górę (`grace` – zieleń łaski, tu właściwa). Kolor = barwa przewodnia
# symbolu (`accent` w data/assets.json – token palety); jaśniejszy / ciemniejszy odcień – sąsiedni token rampy
# (`lit` / `shade`), bez barw spoza 21 tokenów.
# Funkcje statyczne: rysują na podanym CanvasItem; `tau` – sekundy od startu pokazu, `dur` – długość pokazu.
class_name ReelFx
extends RefCounted

const SLASH_S := 0.24
const SLASH_BIG_S := 0.30
const SLASH_EXT := 0.22  # wysunięcie cięcia poza skrajne pola (część rozstawu)
const GROW_S := 0.28  # narastanie efektu linii
const FADE := 0.14  # część pokazu na wygaszenie
const BREAK_U := 0.62  # łańcuch pęka
## rampy tokenów: [ciemniejszy, barwa, jaśniejszy]
const RAMP := [
	[Pal.SCAB, Pal.BLOOD, Pal.ALARM], [Pal.BLOOD, Pal.ALARM, Pal.BONE], [Pal.SCAB_DARK, Pal.SCAB, Pal.BLOOD],
	[Pal.FLESH_DARK, Pal.FLESH, Pal.BONE_SHADE], [Pal.PANEL, Pal.FLESH_DARK, Pal.FLESH],
	[Pal.FLESH_DARK, Pal.BONE_SHADE, Pal.BONE], [Pal.FLESH, Pal.BONE, Pal.BONE],
	[Pal.PANEL, Pal.ASH_LIGHT, Pal.BONE_SHADE],
	[Pal.GRACE_DARK, Pal.GRACE, Pal.BONE], [Pal.SCAB_DEEP, Pal.GRACE_DARK, Pal.GRACE],
]


## Efekt linii symbolu `sym` przez środki pól `pts` (kolejność z payloadu). `line` < 0 – rozrzut (Pieczęć).
static func draw_line_fx(ci: CanvasItem, sym: String, pts: Array[Vector2], line: int, tau: float, dur: float,
		acc: Color, big: bool) -> void:
	if pts.size() < 2 or tau < 0.0 or tau >= dur:
		return
	var u := tau / dur
	var k := clampf((1.0 - u) / FADE, 0.0, 1.0)  # wygaszanie
	var g := clampf((tau - 0.08) / GROW_S, 0.0, 1.0)  # narastanie
	if g <= 0.0:
		return
	var path := _ordered(pts) if line < 0 else pts
	match sym:
		"blood":
			_vein(ci, path, tau, g, k, acc, big)
		"soul":
			_ribbon(ci, path, tau, g, k, acc, big)
		"skull":
			_crack(ci, path, tau, g, k, acc, big)
		"key":
			_chain(ci, path, tau, u, g, k, acc, big)
		"crown":
			_rail(ci, path, tau, g, k, acc, big)
		"hourglass":
			_sand(ci, path, tau, g, k, acc, big)
		"seal":
			_seal(ci, path, tau, k, acc, big)
		"survivor":
			_halo(ci, path, tau, g, k, acc, big)
		_:
			_rail(ci, path, tau, g, k, acc, big)


## Cięcie wzdłuż linii na starcie pokazu: jasna głowa, zwężający się ogon (mock `_slash`).
static func draw_slash(ci: CanvasItem, pts: Array[Vector2], tau: float, acc: Color, big: bool) -> void:
	var dur := SLASH_BIG_S if big else SLASH_S
	if pts.size() < 2 or tau < 0.0 or tau > dur + 0.12:
		return
	var a := pts[0]
	var b := pts[pts.size() - 1]
	var ext := (b - a) * SLASH_EXT
	a -= ext
	b += ext
	var head := minf(1.0, (1.0 - pow(1.0 - clampf(tau / dur, 0.0, 1.0), 3.0)) * 1.06)
	var shrink := 1.0 if tau < dur else maxf(0.0, 1.0 - (tau - dur) / 0.12)
	var tail := maxf(0.0, head - (0.70 if big else 0.55) * shrink)
	if head <= tail:
		return
	var n := 12
	var wmax := 9.0 if big else 7.0
	var light := lit(acc)
	for i in n:
		var s0 := lerpf(tail, head, float(i) / n)
		var s1 := lerpf(tail, head, float(i + 1) / n)
		var w := maxf(1.5, wmax * pow(float(i + 1) / n, 1.5))
		var p0 := a.lerp(b, s0)
		var p1 := a.lerp(b, s1)
		ci.draw_line(p0, p1, Pal.INK, w + 3.0, true)
		ci.draw_line(p0, p1, acc if i < n / 2 else light, w, true)


# --- pomocnicze ---

## Punkty łamanej na odcinku [0, g] długości (do narastania efektu).
static func _partial(path: Array[Vector2], g: float) -> PackedVector2Array:
	var total := _length(path)
	var want := total * g
	var out := PackedVector2Array([path[0]])
	var acc_len := 0.0
	for i in range(1, path.size()):
		var seg := path[i].distance_to(path[i - 1])
		if acc_len + seg >= want:
			out.append(path[i - 1].lerp(path[i], (want - acc_len) / maxf(seg, 0.001)))
			return out
		acc_len += seg
		out.append(path[i])
	return out


static func _length(path: Array[Vector2]) -> float:
	var s := 0.0
	for i in range(1, path.size()):
		s += path[i].distance_to(path[i - 1])
	return s


## Punkt i kierunek łamanej w odległości `d` od początku.
static func _at(path: Array[Vector2], d: float) -> Array:
	var acc_len := 0.0
	for i in range(1, path.size()):
		var seg := path[i].distance_to(path[i - 1])
		if acc_len + seg >= d or i == path.size() - 1:
			var x := clampf((d - acc_len) / maxf(seg, 0.001), 0.0, 1.0)
			return [path[i - 1].lerp(path[i], x), (path[i] - path[i - 1]).normalized()]
		acc_len += seg
	return [path[0], Vector2.RIGHT]


## Gęsto próbkowana łamana z przesunięciem prostopadłym f(d) → px.
static func _wavy(path: Array[Vector2], g: float, step: float, f: Callable) -> PackedVector2Array:
	var out := PackedVector2Array()
	var total := _length(path) * g
	var d := 0.0
	while d <= total:
		var a: Array = _at(path, d)
		var p: Vector2 = a[0]
		var dir: Vector2 = a[1]
		out.append(p + Vector2(-dir.y, dir.x) * float(f.call(d)))
		d += step
	return out


static func _hash(a: int, b: int) -> float:
	var h := (a * 73856093) ^ (b * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float(posmod(h, 10007)) / 10007.0


static func _ordered(pts: Array[Vector2]) -> Array[Vector2]:
	var c := Vector2.ZERO
	for p in pts:
		c += p
	c /= float(pts.size())
	var out: Array[Vector2] = pts.duplicate()
	out.sort_custom(func(p: Vector2, q: Vector2) -> bool: return (p - c).angle() < (q - c).angle())
	out.append(out[0])
	return out


static func _poly(ci: CanvasItem, pts: PackedVector2Array, col: Color, w: float, aa := true) -> void:
	if pts.size() >= 2:
		ci.draw_polyline(pts, col, w, aa)


## Jaśniejszy token rampy barwy `c` (światło efektu); nieznana barwa → `bone`.
static func lit(c: Color) -> Color:
	for r: Array in RAMP:
		if (r[1] as Color).is_equal_approx(Color(c, 1.0)):
			return Color(r[2] as Color, c.a)
	return Color(Pal.BONE, c.a)


## Ciemniejszy token rampy barwy `c` (obrys, cień efektu); nieznana barwa → `scab-dark`.
static func shade(c: Color) -> Color:
	for r: Array in RAMP:
		if (r[1] as Color).is_equal_approx(Color(c, 1.0)):
			return Color(r[0] as Color, c.a)
	return Color(Pal.SCAB_DARK, c.a)


static func _a(c: Color, k: float) -> Color:
	return Color(c, c.a * k)


# --- efekty ---

static func _vein(ci: CanvasItem, path: Array[Vector2], tau: float, g: float, k: float, acc: Color, big: bool) -> void:
	var w := 6.0 if big else 4.5
	var line := _wavy(path, g, 3.0, func(d: float) -> float: return sin(d / 11.0 + tau * 7.0) * 2.5)
	if line.size() < 2:
		return
	var pulse := 1.0 + 0.25 * sin(tau * 14.0)
	_poly(ci, line, _a(Pal.INK, k), w * pulse + 4.0, true)
	_poly(ci, line, _a(shade(acc), k), w * pulse + 1.0, true)
	_poly(ci, line, _a(acc, k), w * pulse * 0.6, true)
	_poly(ci, line, _a(lit(acc), k * 0.8), 1.2, true)
	# krople spadające z żyły
	var total := _length(path)
	var n := 9 if big else 6
	for i in n:
		var t0 := GROW_S + 0.1 + _hash(i, 1) * 0.6
		var a := tau - t0
		if a < 0.0 or a > 0.7:
			continue
		var p: Vector2 = _at(path, total * (float(i) + _hash(i, 2)) / n)[0]
		var y := 260.0 * a * a
		var r := 2.6 * (1.0 - a / 0.7) + 0.8
		ci.draw_circle(p + Vector2(0, 3 + y), r + 1.0, _a(Pal.INK, k))
		ci.draw_circle(p + Vector2(0, 3 + y), r, _a(acc, k))


static func _ribbon(ci: CanvasItem, path: Array[Vector2], tau: float, g: float, k: float, acc: Color,
		big: bool) -> void:
	var amp := 8.0 if big else 6.0
	for ph: float in [0.0, PI]:
		var line := _wavy(path, g, 3.0, func(d: float) -> float: return sin(d / 13.0 - tau * 9.0 + ph) * amp)
		if line.size() < 2:
			continue
		_poly(ci, line, _a(shade(acc), 0.7 * k), 5.0, true)
		_poly(ci, line, _a(acc, 0.85 * k), 2.6, true)
		_poly(ci, line, _a(lit(acc), 0.7 * k), 1.0, true)
	# iskierki dusz płynące wzdłuż linii
	var total := _length(path) * g
	for i in 7:
		var d := fposmod(_hash(i, 3) * total + tau * 120.0, maxf(total, 1.0))
		var a: Array = _at(path, d)
		var dir: Vector2 = a[1]
		var p: Vector2 = a[0] + Vector2(-dir.y, dir.x) * sin(d / 13.0 - tau * 9.0) * amp
		ci.draw_circle(p, 2.6, _a(lit(acc), k))


static func _crack(ci: CanvasItem, path: Array[Vector2], tau: float, g: float, k: float, acc: Color, big: bool) -> void:
	var total := _length(path)
	var line := PackedVector2Array()
	var i := 0
	var d := 0.0
	while d <= total * g:
		var a: Array = _at(path, d)
		var dir: Vector2 = a[1]
		var j := (_hash(i, 5) - 0.5) * (9.0 if big else 7.0)
		line.append((a[0] as Vector2) + Vector2(-dir.y, dir.x) * j)
		d += 8.0
		i += 1
	if line.size() < 2:
		return
	_poly(ci, line, _a(Pal.INK, k), 5.0, true)
	_poly(ci, line, _a(acc, k), 2.2, true)
	# odgałęzienia
	for b in range(2, line.size() - 1, 4):
		var p := line[b]
		var dirb := Vector2.from_angle(_hash(b, 6) * TAU) * (6.0 + 6.0 * _hash(b, 7))
		ci.draw_line(p, p + dirb, _a(Pal.INK, k), 3.0, true)
		ci.draw_line(p, p + dirb, _a(acc, k), 1.2, true)
	# odpryski kości po pęknięciu
	for q in 6:
		var a := tau - GROW_S - _hash(q, 8) * 0.2
		if a < 0.0 or a > 0.6:
			continue
		var p0: Vector2 = _at(path, total * _hash(q, 9))[0]
		var v := Vector2((_hash(q, 10) - 0.5) * 160.0, -90.0 - 60.0 * _hash(q, 11))
		var p := p0 + v * a + Vector2(0, 300.0 * a * a)
		ci.draw_rect(Rect2(p - Vector2(2, 2), Vector2(4, 3)), _a(acc, k * (1.0 - a / 0.6)))


static func _chain(ci: CanvasItem, path: Array[Vector2], tau: float, u: float, g: float, k: float, acc: Color,
		big: bool) -> void:
	var total := _length(path)
	var step := 11.0
	var n := int(total * g / step)
	var broken := u >= BREAK_U
	var tb := (u - BREAK_U) * (tau / maxf(u, 0.001))  # s od pęknięcia
	var dark := shade(acc)
	for i in n:
		var a: Array = _at(path, (float(i) + 0.5) * step)
		var p: Vector2 = a[0]
		var dir: Vector2 = a[1]
		var rot := dir.angle()
		if broken:
			if tb > 0.5:
				continue
			var side := -1.0 if _hash(i, 12) < 0.5 else 1.0
			p += Vector2(side * 60.0 * tb * _hash(i, 13), -40.0 * tb + 420.0 * tb * tb)
			rot += side * tb * 6.0
		var kk := k * (1.0 - (tb / 0.5 if broken else 0.0))
		ci.draw_set_transform(p, rot + (PI * 0.5 if i % 2 else 0.0))
		var w := 9.0 if big else 8.0
		var r := Rect2(Vector2(-w * 0.5, -2.6), Vector2(w, 5.2))
		ci.draw_rect(r.grow(1.2), _a(Pal.INK, kk), false, 2.0)
		ci.draw_rect(r, _a(dark, kk), false, 2.2)
		ci.draw_line(Vector2(-w * 0.4, -2.0), Vector2(w * 0.4, -2.0), _a(lit(acc), kk), 1.0)
	ci.draw_set_transform(Vector2.ZERO)
	if broken and tb < 0.12:  # błysk pęknięcia
		var c: Vector2 = _at(path, total * 0.5)[0]
		ci.draw_circle(c, 10.0 + 60.0 * tb, _a(lit(acc), k * (1.0 - tb / 0.12)))


static func _rail(ci: CanvasItem, path: Array[Vector2], tau: float, g: float, k: float, acc: Color, big: bool) -> void:
	var pts := _partial(path, g)
	if pts.size() < 2:
		return
	var off := 3.5 if big else 3.0
	var dark := shade(acc)
	for s: float in [-1.0, 1.0]:
		var line := _wavy(path, g, 6.0, func(_d: float) -> float: return off * s)
		_poly(ci, line, _a(Pal.INK, k), 4.0, true)
		_poly(ci, line, _a(dark, k), 2.4, true)
		_poly(ci, line, _a(acc, k), 1.2, true)
	# podkłady szyny
	var total := _length(path) * g
	var d := 6.0
	while d < total:
		var a: Array = _at(path, d)
		var dir: Vector2 = a[1]
		var nrm := Vector2(-dir.y, dir.x) * (off + 2.0)
		ci.draw_line((a[0] as Vector2) - nrm, (a[0] as Vector2) + nrm, _a(dark, k), 2.0, true)
		d += 14.0
	# błysk biegnący po szynie
	var gl := fposmod(tau * 1.6, 1.0) * total
	var head: Vector2 = _at(path, gl)[0]
	ci.draw_circle(head, 4.0, _a(lit(acc), k))
	ci.draw_circle(head, 7.0, _a(lit(acc), 0.35 * k))


static func _sand(ci: CanvasItem, path: Array[Vector2], tau: float, g: float, k: float, acc: Color, big: bool) -> void:
	var total := _length(path)
	var n := 34 if big else 24
	var light := lit(acc)
	for i in n:
		var d := fposmod(_hash(i, 14) * total + tau * (90.0 + 50.0 * _hash(i, 15)), total)
		if d > total * g:
			continue
		var a: Array = _at(path, d)
		var dir: Vector2 = a[1]
		var w := sin(d / 9.0 + tau * 5.0 + float(i)) * 3.0
		var p: Vector2 = (a[0] as Vector2) + Vector2(-dir.y, dir.x) * w
		var sz := 2.0 if i % 3 else 3.0
		ci.draw_rect(Rect2(p - Vector2(sz, sz) * 0.5 - Vector2.ONE, Vector2(sz + 2, sz + 2)), _a(Pal.INK, 0.7 * k))
		ci.draw_rect(Rect2(p - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), _a(light if i % 2 else acc, k))


static func _seal(ci: CanvasItem, poly: Array[Vector2], tau: float, k: float, acc: Color, big: bool) -> void:
	var edges := poly.size() - 1
	for j in edges:
		var a := poly[j]
		var b := poly[j + 1]
		var up := clampf((tau - 0.12 - j * 0.10) / 0.22, 0.0, 1.0)
		if up <= 0.0:
			continue
		var e := a.lerp(b, up)
		ci.draw_line(a, e, _a(Pal.INK, k), 5.0, true)
		ci.draw_line(a, e, _a(shade(acc), k), 3.0, true)
		# biegnące „nici” (przerywana jasna linia)
		var len_e := a.distance_to(e)
		var s := fposmod(tau * 40.0, 12.0)
		while s < len_e:
			var p0 := a + (e - a).normalized() * s
			var p1 := a + (e - a).normalized() * minf(s + 5.0, len_e)
			ci.draw_line(p0, p1, _a(lit(acc), k), 1.4, true)
			s += 12.0
	# oko demona w środku wielokąta
	var t_eye := tau - 0.12 - edges * 0.10 - 0.1
	if t_eye <= 0.0:
		return
	var c := Vector2.ZERO
	for i in edges:
		c += poly[i]
	c /= float(edges)
	var open := clampf(t_eye / 0.25, 0.0, 1.0)
	var blink := 1.0 if fposmod(t_eye, 1.1) > 0.08 else 0.2
	var w := 22.0 if big else 18.0
	var h := 9.0 * open * blink
	var eye := PackedVector2Array()
	for i in 17:
		var x := -1.0 + 2.0 * float(i) / 16.0
		eye.append(c + Vector2(x * w, -h * (1.0 - x * x)))
	for i in range(15, 0, -1):
		var x := -1.0 + 2.0 * float(i) / 16.0
		eye.append(c + Vector2(x * w, h * (1.0 - x * x)))
	var glow := 0.35 + 0.15 * sin(tau * 8.0)
	ci.draw_circle(c, w * 1.4, _a(acc, glow * k * open))
	if h > 0.8:
		ci.draw_colored_polygon(eye, _a(Pal.VOID_DEEP, k))
		ci.draw_circle(c, minf(h, 7.0), _a(lit(acc), k))
		ci.draw_rect(Rect2(c - Vector2(1.2, minf(h, 7.0) * 0.8), Vector2(2.4, minf(h, 7.0) * 1.6)), _a(Pal.VOID_DEEP, k))
	var outline := eye.duplicate()
	outline.append(eye[0])
	_poly(ci, outline, _a(lit(acc), k), 1.6, true)


## Ocalony: miękka smuga światła wzdłuż linii, aureole rozchodzące się nad polami, drobiny unoszące się w górę.
static func _halo(ci: CanvasItem, path: Array[Vector2], tau: float, g: float, k: float, acc: Color, big: bool) -> void:
	var line := _partial(path, g)
	if line.size() < 2:
		return
	var light := lit(acc)
	var w := 7.0 if big else 5.0
	var breath := 1.0 + 0.2 * sin(tau * 6.0)
	_poly(ci, line, _a(shade(acc), 0.35 * k), w * 3.2 * breath, true)
	_poly(ci, line, _a(acc, 0.55 * k), w * 1.6 * breath, true)
	_poly(ci, line, _a(light, 0.9 * k), w * 0.5, true)
	# aureole nad polami – po kolei, gdy smuga do nich dojdzie
	for i in path.size():
		var a := tau - 0.08 - GROW_S * float(i) / maxf(1.0, float(path.size() - 1))
		if a < 0.0:
			continue
		var c := path[i] + Vector2(0, -34.0 if big else -30.0)
		var rx := (15.0 if big else 13.0) * minf(1.0, a / 0.18)
		var ring := PackedVector2Array()
		for j in 25:
			var ang := TAU * float(j) / 24.0
			ring.append(c + Vector2(cos(ang) * rx, sin(ang) * rx * 0.32))
		_poly(ci, ring, _a(Pal.INK, 0.6 * k), 4.0, true)
		_poly(ci, ring, _a(light, k), 2.0, true)
		# rozchodząca się fala światła od pola
		var wave := fposmod(a, 0.7) / 0.7
		ci.draw_arc(path[i], 18.0 + 30.0 * wave, 0.0, TAU, 32, _a(acc, 0.5 * k * (1.0 - wave)), 2.0, true)
	# drobiny łaski unoszące się z linii
	var total := _length(path) * g
	var n := 22 if big else 14
	for i in n:
		var life := 0.9 + 0.5 * _hash(i, 21)
		var a := fposmod(tau + _hash(i, 22) * life, life)
		var base: Vector2 = _at(path, _hash(i, 23) * total)[0]
		var p := base + Vector2(sin(a * 5.0 + float(i)) * 5.0, -70.0 * a)
		var al := k * (1.0 - a / life)
		var sz := 2.0 if i % 3 else 3.0
		ci.draw_rect(Rect2(p - Vector2(sz, sz) * 0.5, Vector2(sz, sz)), _a(light if i % 2 else acc, al))
