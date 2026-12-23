# ReelMotion – ruch taśmy jednej kolumny bębna w jednym pociągnięciu (makieta mock/reels/layer.py: _Motion).
# Prędkość z kluczy (cofnięcie w górę, rozpęd, pełna prędkość, hamowanie do V_END w chwili zatrzymania), wygładzona
# (okno ok. 25 ms), scałkowana do tabeli przesunięcia. Pełna prędkość dobrana tak, żeby taśma przejechała dokładnie
# N wierszy (+ przeskok); N – wielokrotność 3 (płytka w oknie po spinie = ta sama co przed). Po zatrzymaniu powrót
# z przeskoku z gasnącym drganiem (T_SETTLE). Bez losowania.
# „Prawie trafione” (make_near): długie hamowanie coraz wolniej, przy pudle inny przeskok i szarpnięcie (ReelNearMiss).
class_name ReelMotion
extends RefCounted

const DT := 1.0 / 600.0
const SMOOTH_N := 15  # próbek okna wygładzania

var n := 0  # przejechane wiersze
var t0 := 0.0  # start kolumny
var t1 := 0.0  # zatrzymanie kolumny
var near := false  # długie hamowanie (ReelNearMiss.DEC_S)
var over := ReelPlay.OVERSHOOT
var settle := ReelPlay.T_SETTLE
var jerk := 0.0  # szarpnięcie wstecz w czasie ustania (wiersze)
var _o: PackedFloat32Array
var _v: PackedFloat32Array


static func make(col: int) -> ReelMotion:
	var m := ReelMotion.new()
	m.t0 = float(col) * ReelPlay.COL_STAGGER_S
	m.t1 = ReelPlay.STOPS_S[col]
	m._solve()
	return m


## Ostatni bęben „prawie trafione”: zatrzymanie i ustanie z pokazu `p`; pudło – wychylenie w stronę linii (symbolowi
## zabrakło pola) albo cofnięcie (symbol przejechał).
static func make_near(col: int, p: ReelPlay) -> ReelMotion:
	var m := ReelMotion.new()
	m.t0 = float(col) * ReelPlay.COL_STAGGER_S
	m.t1 = p.last_stop()
	m.near = true
	m.settle = p.settle_s
	if not bool(p.near["hit"]):
		var side := int(p.near["near"])
		m.jerk = ReelNearMiss.JERK_PASSED if side < 0 else ReelNearMiss.JERK
		if side > 0:
			m.over = ReelNearMiss.OVER_SHORT
	m._solve()
	return m


func _solve() -> void:
	var a: PackedFloat32Array = _integrate(0.0)[0]
	var a1: PackedFloat32Array = _integrate(1.0)[0]
	var o1 := a1[a1.size() - 1]
	var a_end := a[a.size() - 1]
	var b := o1 - a_end  # przesunięcie = a + b·vmax
	var raw := a_end + b * ReelPlay.VREF - over
	n = maxi(3, roundi(raw / 3.0) * 3)
	var vmax := (float(n) + over - a_end) / b
	var res := _integrate(vmax)
	_o = res[0]
	_v = res[1]
	var err := float(n) + over - _o[_o.size() - 1]
	for i in _o.size():  # domknięcie błędu numerycznego, liniowo
		_o[i] += err * float(i) / float(_o.size() - 1)


func _integrate(vmax: float) -> Array:
	var dur := t1 - t0
	var keys: Array[Vector2] = [Vector2(0.0, 0.0),
		Vector2(ReelPlay.T_ANT * 0.45, -2.0 * ReelPlay.ANT_ROWS / ReelPlay.T_ANT),
		Vector2(ReelPlay.T_ANT, 0.0), Vector2(ReelPlay.T_ANT + ReelPlay.T_ACC, vmax)]
	if near:  # coraz wolniej, płynnie do V_END
		for i in ReelNearMiss.DEC_KEYS + 1:
			var u := float(i) / float(ReelNearMiss.DEC_KEYS)
			keys.append(Vector2(dur - ReelNearMiss.DEC_S * (1.0 - u),
				lerpf(ReelNearMiss.V_END, vmax, pow(1.0 - u, ReelNearMiss.DEC_POW))))
	else:
		keys.append_array([Vector2(dur - ReelPlay.T_DEC, vmax), Vector2(dur - ReelPlay.T_DEC * 0.45, vmax * 0.52),
			Vector2(dur, ReelPlay.V_END)])
	var cnt := int(round(dur / DT)) + 1
	var v := PackedFloat32Array()
	v.resize(cnt)
	var k := 0
	for i in cnt:
		var t := float(i) * DT
		while k < keys.size() - 2 and t > keys[k + 1].x:
			k += 1
		var a := keys[k]
		var b := keys[k + 1]
		var x := clampf((t - a.x) / maxf(b.x - a.x, 1e-6), 0.0, 1.0)
		v[i] = lerpf(a.y, b.y, x)
	# wygładzenie (średnia ruchoma, krawędzie powielone)
	var sm := PackedFloat32Array()
	sm.resize(cnt)
	var h := SMOOTH_N / 2
	for i in cnt:
		var s := 0.0
		for j in range(i - h, i + h + 1):
			s += v[clampi(j, 0, cnt - 1)]
		sm[i] = s / float(2 * h + 1)
	var o := PackedFloat32Array()
	o.resize(cnt)
	o[0] = 0.0
	for i in range(1, cnt):
		o[i] = o[i - 1] + (sm[i] + sm[i - 1]) * 0.5 * DT
	return [o, sm]


## Przesunięcie taśmy (wiersze) w chwili t od zdarzenia.
func offset(t: float) -> float:
	if t <= t0:
		return 0.0
	if t < t1:
		return _sample(_o, t - t0)
	var x := (t - t1) / settle
	if x >= 1.0:
		return float(n)
	return float(n) + over * exp(-4.2 * x) * cos(1.5 * PI * x) * (1.0 - x) - jerk * sin(PI * x) * (1.0 - x)


## Prędkość (wiersze/s) w chwili t.
func speed(t: float) -> float:
	if t <= t0 or t >= t1:
		return 0.0
	return _sample(_v, t - t0)


func done(t: float) -> bool:
	return t >= t1 + settle


static func _sample(arr: PackedFloat32Array, t: float) -> float:
	var f := t / DT
	var i := clampi(floori(f), 0, arr.size() - 1)
	var j := mini(i + 1, arr.size() - 1)
	return lerpf(arr[i], arr[j], clampf(f - float(i), 0.0, 1.0))
