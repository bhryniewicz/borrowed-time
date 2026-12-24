# ReelSkillStorm – część „NA MAPIE” umiejętności „Burza” (PROPOZYCJA, 23.12.2026): plan uderzeń i ich rysowanie.
# 37 piorunów w seriach (jeden → sześć → dziewięć → … → finał), miejsca z haszu ziarna (bez losowania): każdy
# kolejny daleko od ostatnich i obok przeszkód (`avoid`, px ekranu – np. Maszyny). Klatki: art/v3/three/skill_bolt/.
# Czysty pokaz: niczego nie zabija i nie zna stanu gry. Czas `t` = sekundy od początku burzy; rysuje ReelSkillStormShow.
class_name ReelSkillStorm
extends RefCounted

## serie: [początek, ile piorunów, przez ile sekund, ile z nich wielkich]
const VOLLEYS := [[0.0, 1, 0.0, 1], [0.38, 6, 0.26, 0], [0.88, 9, 0.34, 1], [1.40, 6, 0.22, 0], [1.74, 1, 0.0, 1],
	[2.12, 12, 0.24, 3], [2.56, 2, 0.14, 0]]
const DUR: Array[int] = [1, 1, 2, 2, 2, 2, 2, 2, 3, 3, 3, 3]  # klatki pioruna w 1/60 s
const HIT_AT := 2.0 / 60.0  # lider dochodzi do posadzki
const HIT_FPS := 30.0
const HIT_N := 14
const LIGHT_TAU := 0.17
const SMOKE_S := 1.9
const SMOKE_PX := Vector2(290, 400)
const HEAT_S := 1.5
const BOLT_CELL := Vector2(512, 1024)
const BOLT_FOOT := Vector2(256, 1000)
const HIT_FOOT := Vector2(256, 208)
const MAX_LIGHTS := 12  # = N w skill_storm_light.gdshader
const TRIES := 14

var strikes: Array[Dictionary] = []  # {t, pos, k (0…3), flip, sc, tilt, big, i}
var end_s := 0.0  # ostatni piorun zgasł


## Plan na polu `field` (px ekranu – posadzka, gdzie może uderzyć).
func plan(field: Rect2, avoid: Array[Rect2], salt: int) -> void:
	strikes.clear()
	var n := 0
	for v: Array in VOLLEYS:
		for j in int(v[1]):
			var step := float(v[2]) / maxf(1.0, float(int(v[1]) - 1))
			var big := j < int(v[3])
			var pos := _spot(field, avoid, salt, n)
			var depth := clampf((pos.y - field.position.y) / field.size.y, 0.0, 1.0)
			strikes.append({
				"t": float(v[0]) + step * (float(j) + 0.55 * (_h(n, salt + 5) - 0.5)),
				"pos": pos, "k": (n + int(_h(n, salt + 1) * 3.0)) % 4, "flip": _h(n, salt + 2) < 0.5,
				"sc": lerpf(0.80, 1.06, depth) * (1.30 if big else 0.92), "tilt": (_h(n, salt + 3) - 0.5) * 0.16,
				"big": big, "i": n})
			n += 1
	end_s = float(strikes[-1]["t"]) + 26.0 / 60.0


static func _h(a: int, b: int) -> float:
	return ReelWinFxKit.hash01(a + 11, b + 7)


## Najlepsze z kilku miejsc: daleko od ośmiu ostatnich uderzeń i nie na przeszkodzie.
func _spot(field: Rect2, avoid: Array[Rect2], salt: int, n: int) -> Vector2:
	var best := field.get_center()
	var best_v := -INF
	for c in TRIES:
		var p := field.position + field.size * Vector2(_h(n * 31 + c, salt + 17), _h(n * 31 + c, salt + 43))
		var v := 900.0
		for s in strikes.slice(maxi(0, strikes.size() - 8)):
			v = minf(v, ((s["pos"] as Vector2) - p).length() * (1.0 if p.y > 0.0 else 0.0))
		for r in avoid:
			if r.grow(26.0).has_point(p):
				v -= 500.0
		if v > best_v:
			best_v = v
			best = p
	return best.round()


## Klatka pioruna `s` w chwili `t` albo −1.
static func frame(s: Dictionary, t: float) -> int:
	var k := (t - float(s["t"])) * 60.0
	if k < 0.0:
		return -1
	for f in DUR.size():
		k -= DUR[f]
		if k < 0.0:
			return f
	return -1


## Światło uderzenia: jeden błysk z wykładniczym zanikiem (bez powtórnych mrugnięć – bezpieczne dla oczu).
static func light(s: Dictionary, t: float) -> float:
	var u := t - float(s["t"]) - HIT_AT
	return 0.0 if u < 0.0 else exp(-u / LIGHT_TAU) * (1.7 if bool(s["big"]) else 1.0)


## Rozproszone światło z chmury – tylko na początku co drugiej serii.
func sheet(t: float) -> float:
	var out := 0.0
	for i in range(0, VOLLEYS.size(), 2):
		var u := t - float(VOLLEYS[i][0]) - HIT_AT
		if u >= 0.0:
			out = maxf(out, 0.42 * exp(-u / 0.26))
	return out


func shake(t: float) -> float:
	var out := 0.0
	for s in strikes:
		out = maxf(out, light(s, t) * 0.5)
	return minf(1.0, out)


## Parametry świateł dla shadera: [światła uderzeń, światła kanałów].
func lights(t: float, k := 1.0) -> Array[PackedVector4Array]:
	var a := PackedVector4Array()
	var b := PackedVector4Array()
	for i in range(strikes.size() - 1, -1, -1):
		var s := strikes[i]
		var v := light(s, t) * k
		if v < 0.02 or a.size() >= MAX_LIGHTS:
			continue
		var p: Vector2 = s["pos"]
		a.append(Vector4(p.x, p.y, v * 2.7, 230.0 if bool(s["big"]) else 160.0))
		b.append(Vector4(p.x + float(s["tilt"]) * p.y, p.x, p.y, v * 1.15))
	while a.size() < MAX_LIGHTS:
		a.append(Vector4.ZERO)
		b.append(Vector4.ZERO)
	return [a, b]


# --- rysowanie (węzły ReelSkillFx) ---

## Pioruny i uderzenia (warstwa dodawana, skill_bolt.gdshader).
func draw_bolts(ci: CanvasItem, tapes: Dictionary, t: float) -> void:
	for s in strikes:
		var at: Vector2 = s["pos"]
		var u := t - float(s["t"]) - HIT_AT
		if u >= 0.0 and u * HIT_FPS < float(HIT_N):
			var k := float(s["sc"]) * (0.86 if bool(s["big"]) else 0.72)
			ci.draw_set_transform(at, 0.0, Vector2(-k if bool(s["flip"]) else k, k))
			ReelSkillTape.draw(ci, tapes, &"skill_bolt_hit", int(s["i"]) % 3 * HIT_N + int(u * HIT_FPS), -HIT_FOOT, 1.15)
		var f := frame(s, t)
		if f >= 0:
			_bolt(ci, tapes, s, f, 1.25 if bool(s["big"]) else 0.95)
	ci.draw_set_transform(Vector2.ZERO)


static func _bolt(ci: CanvasItem, tapes: Dictionary, s: Dictionary, f: int, power: float) -> void:
	var at: Vector2 = s["pos"]
	var k := float(s["sc"])
	var ky := maxf(k, (at.y + 60.0) / BOLT_FOOT.y)  # kanał zawsze sięga ponad górną krawędź ekranu
	ci.draw_set_transform(at, float(s["tilt"]), Vector2(-k if bool(s["flip"]) else k, ky))
	ReelSkillTape.draw(ci, tapes, StringName("skill_bolt_%d" % int(s["k"])), f, -BOLT_FOOT, power)


## „Ogranicz ruch”: nieruchome pioruny z najjaśniejszą klatką bez odnóg w ruchu – co czwarty z planu.
func draw_still(ci: CanvasItem, tapes: Dictionary, a: float) -> void:
	for s in strikes:
		if int(s["i"]) % 4 == 0:
			_bolt(ci, tapes, s, 4, a)
	ci.draw_set_transform(Vector2.ZERO)


## Osmalenia na posadzce (pod Maszynami, skill_scorch.gdshader); `fade` 1 → 0 przy końcu pokazu.
func draw_scorch(ci: CanvasItem, tapes: Dictionary, t: float, fade: float, still := false) -> void:
	var inv := ci.get_global_transform_with_canvas().affine_inverse()
	for s in strikes:
		var u := t - float(s["t"]) - HIT_AT
		if u < 0.0 or (still and int(s["i"]) % 4 != 0):
			continue
		var k := float(s["sc"]) * (0.80 if bool(s["big"]) else 0.62)
		ci.draw_set_transform(inv * (s["pos"] as Vector2), 0.0, Vector2(-k if bool(s["flip"]) else k, k))
		var heat := 0.25 if still else pow(1.0 - clampf(u / HEAT_S, 0.0, 1.0), 1.4)
		ReelSkillTape.draw_col(ci, tapes, &"skill_bolt_scorch", int(s["i"]) % 4, Vector2(-192, -112),
			Color(heat, 0, 0, fade))
	ci.draw_set_transform(Vector2.ZERO)


## Dym nad co drugim i każdym wielkim uderzeniem (skill_smoke.gdshader).
func draw_smoke(ci: CanvasItem, tapes: Dictionary, t: float) -> void:
	var lit := minf(1.0, shake(t) * 0.7)
	for s in strikes:
		var u := (t - float(s["t"]) - 0.06) / SMOKE_S
		if u <= 0.0 or u >= 1.0 or (int(s["i"]) % 2 == 0 and not bool(s["big"])):
			continue
		var sz := SMOKE_PX * float(s["sc"])
		var at: Vector2 = s["pos"]
		ci.draw_texture_rect(tapes[&"white"], Rect2(at - Vector2(sz.x * 0.5, sz.y * 0.96), sz), false,
			Color(u, _h(int(s["i"]), 91), lit, 0.95))
