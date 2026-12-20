# ReelBigShotParts – cząstki „WIELKIEGO STRZAŁU” (krople krwi z rozpryskiem; monety usunięte 17.12.2026) wg README
# szkicu (art/anim_v3/reels_bonus_src/strzal/README.md, „Elementy do zrobienia w silniku” 1–2; liczby v2 – strzal_v2).
# Bez węzłów: lista cząstek z chwilą startu, położenie liczone z czasu pokazu (deterministycznie – „los” z haszu
# numeru pociągnięcia, bez Rng: to tylko wygląd). Współrzędne: układ Piwnicy (ekran 1920×1080, panel przy prawej
# krawędzi).
# Rysuje ReelBigShot: lecące nad panelem (warstwa „nad”), rozpryski na posadzce (warstwa „pod”).
class_name ReelBigShotParts
extends RefCounted

const G := 2600.0  # px/s²
const T_MIN := 0.55
const T_PER_PX := 1.0 / 2400.0
const T_RAND := 0.25
const T_MAX := 1.25
const FLOOR_X_MAX := 1345.0  # ekran szkicu (panel od x 1401) – przesuwane o położenie panelu
const FLOOR_X_MIN := 170.0
const FLOOR_X_SIGMA := 430.0
const FLOOR_Y := Vector2(560, 1000)  # v2: krople nie lądują pod tabliczką kwoty
const DROP_FALL_VY := 500.0  # klatka 1 kropli (opadanie) powyżej tej prędkości w dół
const TAIL_DT := [0.033, 0.066]
const TAIL_PX := [6.0, 3.0]
const SPLAT_FPS := 20.0
const SPLAT_HOLD_S := 1.0
const SPLAT_FADE_S := 0.3
const SNAP := 3.0

var ox := 0.0  # przesunięcie panelu względem szkicu (px)
var _parts: Array[Dictionary] = []
var _salt := 0


func clear(salt: int) -> void:
	_parts.clear()
	_salt = salt


func is_empty() -> bool:
	return _parts.is_empty()


## Chwila (s), w której znika ostatnia cząstka.
func end_s() -> float:
	var out := 0.0
	for p in _parts:
		out = maxf(out, float(p["t0"]) + float(p["T"]) + SPLAT_HOLD_S + SPLAT_FADE_S)
	return out


## Kropla krwi z punktu `from` w chwili `t0` (numer cząstki – hasz).
func spawn(from: Vector2, t0: float) -> void:
	var n := _parts.size()
	var tx := FLOOR_X_MAX - absf(_gauss(n, 1) * FLOOR_X_SIGMA)
	var to := Vector2(clampf(tx, FLOOR_X_MIN, FLOOR_X_MAX) + ox, lerpf(FLOOR_Y.x, FLOOR_Y.y, _h(n, 3)))
	var d := to - from
	var tt := minf(T_MAX, T_MIN + absf(d.x) * T_PER_PX + T_RAND * _h(n, 4))
	_parts.append({"t0": t0, "p0": from, "p1": to, "T": tt, "vx": d.x / tt, "vy": (d.y - 0.5 * G * tt * tt) / tt,
		"n": n})


## Rysuje cząstki: `flying` – tylko lecące (warstwa nad panelem), inaczej rozpryski.
func draw(ci: CanvasItem, t: float, flying: bool, look: Dictionary) -> void:
	for p in _parts:
		var a := t - float(p["t0"])
		if a < 0.0:
			continue
		var tt := float(p["T"])
		if a < tt:
			if flying:
				_draw_flying(ci, p, a, look)
			continue
		if flying:
			continue
		_draw_splat(ci, p, a - tt, look)


func _pos(p: Dictionary, a: float) -> Vector2:
	var p0: Vector2 = p["p0"]
	return p0 + Vector2(float(p["vx"]) * a, float(p["vy"]) * a + 0.5 * G * a * a)


static func _snap(v: Vector2) -> Vector2:
	return (v / SNAP).round() * SNAP


func _draw_flying(ci: CanvasItem, p: Dictionary, a: float, look: Dictionary) -> void:
	var pos := _snap(_pos(p, a))
	var col: Color = look["drop_col"]
	for k in TAIL_DT.size():
		var ta := a - float(TAIL_DT[k])
		if ta > 0.0:
			var q := _snap(_pos(p, ta))
			var s := float(TAIL_PX[k])
			ci.draw_rect(Rect2(q - Vector2(s, s) * 0.5, Vector2(s, s)), col)
	var vy := float(p["vy"]) + G * a
	_blit(ci, look.get("drop", []), 1 if vy > DROP_FALL_VY else 0, pos, look["drop_anchor"], look["drop_scale"])


func _draw_splat(ci: CanvasItem, p: Dictionary, b: float, look: Dictionary) -> void:
	if b > SPLAT_HOLD_S + SPLAT_FADE_S:
		return
	var al := 1.0 if b < SPLAT_HOLD_S else 1.0 - (b - SPLAT_HOLD_S) / SPLAT_FADE_S
	var fr := mini(int(b * SPLAT_FPS), 5)
	_blit(ci, look.get("splat", []), fr, _snap(p["p1"]), look["splat_anchor"], look["splat_scale"], al)


static func _blit(ci: CanvasItem, frames: Array, i: int, at: Vector2, anchor: Vector2, sc: float, al := 1.0) -> void:
	if frames.is_empty():
		return
	var tex := frames[clampi(i, 0, frames.size() - 1)] as Texture2D
	if tex == null:
		return
	ci.draw_texture_rect(tex, Rect2((at - anchor * sc).round(), tex.get_size() * sc), false, Color(Color.WHITE, al))


func _gauss(n: int, k: int) -> float:
	var u1 := maxf(_h(n, k * 2 + 11), 0.0001)
	var u2 := _h(n, k * 2 + 12)
	return sqrt(-2.0 * log(u1)) * cos(TAU * u2)


func _h(a: int, b: int) -> float:
	return ReelBigShotParts.hash01(a + _salt * 977, b)


static func hash01(a: int, b: int) -> float:
	var h := (a * 73856093) ^ (b * 19349663)
	h = (h ^ (h >> 13)) * 1274126177
	return float(posmod(h, 10007)) / 10007.0
