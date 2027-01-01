# Kształt drogi stworów: jedno miejsce, z którego bierze go i rysunek trasy (path_glow.gd), i pozycje figur
# (wall_view.gd). Sam obraz – logika (czas, kolejność, zasięg) zawsze liczy po łamanej z RoomLayout.
# `shape` w danych: „sharp” (decyzja autora 01.01.2027) – kanciasta, ta sama łamana co w logice; wejście, które pod sam
# koniec biegnie tuż obok obchodu (do `snap_px`), kładzie się na nim, żeby nie było dwóch linii. „round” – zaokrąglona,
# jak wcześniej; punkt na łuku to średnia ważona łamanej w oknie ±`smooth_px` wokół tej samej przebytej drogi: proste
# zostają co do piksela, naroża robią się okrągłe, a wejście wpływa w obchód po stycznej, w stronę marszu.
# Liczby: balance.json `ui.path_glow.curve`.
extends RefCounted

const LAYOUT := preload("res://scripts/systems/room_layout.gd")
const CONFIG := "ui.path_glow.curve"
const SHARP := "sharp"

static var _for: Dictionary = {}  # układ, z którego policzono tabele
static var _sharp := false
static var _smooth := 0.0
static var _step := 8.0
static var _ring: Dictionary = {}  # obchód: points, at, len
static var _loop: PackedVector2Array = []  # łuk obchodu co `_loop_h` px drogi, od punktu 0
static var _loop_h := 1.0
static var _entries: Dictionary = {}  # id wejścia -> {len, join, h, arc}: łuk wejścia aż do zlania z obchodem


## Droga kanciasta (dokładnie łamana), nie zaokrąglona.
static func sharp() -> bool:
	_prepare()
	return _sharp


## Miejsce po przebyciu `dist` px od wejścia – odpowiednik LAYOUT.point_at.
static func point_at(path_id: StringName, dist: float) -> Vector2:
	var e := _entry(path_id)
	if _sharp:
		var total := float(e["len"])
		return _along(e["line"], maxf(dist, 0.0)) if dist <= total else loop_at(float(e["join"]) + dist - total)
	var arc: PackedVector2Array = e["arc"]
	if dist <= 0.0:
		return arc[0]
	var u := dist / float(e["h"])
	if u < arc.size() - 1:
		return arc[int(u)].lerp(arc[int(u) + 1], fposmod(u, 1.0))
	return loop_at(float(e["join"]) + dist - float(e["len"]))


## Miejsce na obchodzie, `s` px od jego pierwszego punktu.
static func loop_at(s: float) -> Vector2:
	_prepare()
	if _sharp:
		return _along(_ring, fposmod(s, float(_ring["len"])))
	var u := fposmod(s, float(_ring["len"])) / _loop_h
	var i := int(u)
	return _loop[i % _loop.size()].lerp(_loop[(i + 1) % _loop.size()], u - i)


static func loop_len() -> float:
	_prepare()
	return float(_ring["len"])


## Tyle px drogi od wejścia droga ma już wspólny przebieg z obchodem.
static func merge_len(path_id: StringName) -> float:
	return float(_entry(path_id)["len"]) + (0.0 if _sharp else _smooth)


## Miejsca (px drogi), przez które trzeba poprowadzić rysunek obchodu: naroża albo próbki łuku, od 0 do końca.
static func loop_marks() -> PackedFloat32Array:
	_prepare()
	return _ring["at"] if _sharp else _even(float(_ring["len"]))


## To samo dla wejścia, aż do zlania z obchodem.
static func entry_marks(path_id: StringName) -> PackedFloat32Array:
	var e := _entry(path_id)
	return e["line"]["at"] if _sharp else _even(merge_len(path_id))


## Miejsce obchodu (px od jego pierwszego punktu), w którym kończy się wejście.
static func join_at(path_id: StringName) -> float:
	return float(_entry(path_id)["join"])


# --- wewnętrzne ------------------------------------------------------------------------------------------------

static func _prepare() -> void:
	var cfg: Dictionary = DB.balance.get_value(CONFIG, {})
	var smooth := maxf(1.0, float(cfg.get("smooth_px", 1.0)))
	var step := maxf(1.0, float(cfg.get("sample_px", 8.0)))
	var hard := str(cfg.get("shape", "")) == SHARP
	if is_same(_for, LAYOUT.layout()) and hard == _sharp and smooth == _smooth and step == _step:
		return
	_for = LAYOUT.layout()
	_sharp = hard
	_smooth = smooth
	_step = step
	_entries.clear()
	var raw := LAYOUT.loop()
	_ring = _line(raw + [raw[0]])
	if _sharp:
		return
	var n := maxi(3, ceili(float(_ring["len"]) / step))
	_loop_h = float(_ring["len"]) / n
	var side := _side(_loop_h)
	var base := PackedVector2Array()
	for i in n + 2 * side:
		base.append(_along(_ring, fposmod((i - side) * _loop_h, float(_ring["len"]))))
	_loop = _smoothed(base, side)


static func _entry(path_id: StringName) -> Dictionary:
	_prepare()
	if _entries.has(path_id):
		return _entries[path_id]
	var def: Dictionary = _for["entries"][String(path_id)]
	var line := _line(def["points"])
	var total := float(line["len"])
	var join := float((_ring["at"] as PackedFloat32Array)[int(def["join"])])
	if _sharp:
		_entries[path_id] = {"len": total, "join": join, "line": _snapped(line)}
		return _entries[path_id]
	var n := maxi(1, ceili((total + _smooth) / _step))
	var h := (total + _smooth) / n
	var side := _side(h)
	var start: Vector2 = line["points"][0]
	var base := PackedVector2Array()
	for i in n + 1 + 2 * side:
		var s := absf(i - side) * h
		var at := _along(line, s) if s <= total else _along(_ring, fposmod(join + s - total, float(_ring["len"])))
		base.append(at if i >= side else 2.0 * start - at)  # przed wejściem odbicie: łuk zaczyna się w wylocie
	_entries[path_id] = {"len": total, "join": join, "h": h, "arc": _smoothed(base, side)}
	return _entries[path_id]


static func _even(total: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	for i in ceili(total / _step) + 1:
		out.append(minf(i * _step, total))
	return out


## Ostatni odcinek wejścia, który od pewnego miejsca biegnie tuż obok obchodu (do `snap_px`), wchodzi na obchód w tym
## miejscu i dalej leży na nim. Długość drogi zostaje ta sama, więc figury nie gubią kroku.
static func _snapped(line: Dictionary) -> Dictionary:
	var near := float(DB.balance.get_value(CONFIG + ".snap_px", 0.0))
	var points: PackedVector2Array = line["points"]
	var at: PackedFloat32Array = line["at"]
	var total := float(line["len"])
	var s := total
	while s - _step > at[-2] and _ring_point(_along(line, s - _step)).distance_to(_along(line, s - _step)) < near:
		s -= _step
	if total - s < near * 4.0:  # zwykłe dojście pod kątem
		return line
	points.insert(points.size() - 1, _ring_point(_along(line, s)))
	at.insert(at.size() - 1, s)
	return {"points": points, "at": at, "len": total}


## Najbliższe miejsce obchodu.
static func _ring_point(p: Vector2) -> Vector2:
	var points: PackedVector2Array = _ring["points"]
	var best := points[0]
	for i in range(1, points.size()):
		var q := Geometry2D.get_closest_point_to_segment(p, points[i - 1], points[i])
		if p.distance_squared_to(q) < p.distance_squared_to(best):
			best = q
	return best


static func _side(h: float) -> int:
	return maxi(1, roundi(_smooth / h))


## Średnia w oknie ±`side` próbek, wagi (1 − u²)² – gasną do zera bez skoku. Wynik krótszy o okno z obu stron.
static func _smoothed(base: PackedVector2Array, side: int) -> PackedVector2Array:
	var weights := PackedFloat32Array()
	var sum := 0.0
	for i in 2 * side + 1:
		var u := float(i - side) / (side + 1)
		weights.append((1.0 - u * u) * (1.0 - u * u))
		sum += weights[i]
	var out := PackedVector2Array()
	for i in base.size() - 2 * side:
		var p := Vector2.ZERO
		for k in weights.size():
			p += base[i + k] * weights[k]
		out.append(p / sum)
	return out


static func _line(raw: Array) -> Dictionary:
	var points := PackedVector2Array()
	var at := PackedFloat32Array()
	var total := 0.0
	for p: Array in raw:
		var here := Vector2(float(p[0]), float(p[1]))
		if not points.is_empty():
			total += points[-1].distance_to(here)
		points.append(here)
		at.append(total)
	return {"points": points, "at": at, "len": total}


static func _along(line: Dictionary, s: float) -> Vector2:
	var points: PackedVector2Array = line["points"]
	var at: PackedFloat32Array = line["at"]
	for i in range(1, points.size()):
		if s <= at[i] and at[i] > at[i - 1]:
			return points[i - 1].lerp(points[i], (s - at[i - 1]) / (at[i] - at[i - 1]))
	return points[-1]
