# Ruch ożywionej ilustracji (LivingArt) z danych: fale, zdarzenia rzadkie i krzywe. Wszystko zależy od zegara pętli
# (`clock`), a okresy są wyrównane do całkowitej liczby razy na pętlę, więc pętla nie ma szwu. Obroty ciągłe (spin,
# tick) liczą się od wejścia na ekran (`age`), żeby wskazówka ruszała z namalowanego miejsca.
# Opis pól ruchu: art/v3/living_art/README.md.
extends RefCounted

const TICK_S := 0.28  # tyle trwa skok wskazówki
const ROAM: Array[Vector2] = [Vector2(1.0, 0.5), Vector2(1.7, 0.3), Vector2(2.9, 0.2)]  # przyspieszenie, udział
const AXIS := 0.29  # przesunięcie fazy osi y względem x

var clock := 0.0
var age := 0.0
var loop_s := 60.0
var events: Dictionary
var curves: Dictionary


func _init(values: Dictionary) -> void:
	loop_s = float(values["loop_s"])
	events = values.get("events", {})
	curves = values.get("curves", {})


## Okres wyrównany tak, by mieścił się w pętli całą liczbę razy.
func every(s: float) -> float:
	return loop_s / maxf(roundf(loop_s / s), 1.0)


## Sekundy od początku zdarzenia (`every_s` + `at_s` albo lista `times_s` w pętli).
func since(event: String) -> float:
	var e: Dictionary = events[event]
	if not e.has("times_s"):
		return fposmod(clock - float(e.get("at_s", 0.0)), every(float(e["every_s"])))
	var out := INF
	for t: float in e["times_s"]:
		out = minf(out, fposmod(clock - t, loop_s))
	return out


## Sekundy od ostatniego uderzenia zdarzenia; ujemne = jeszcze przed pierwszym.
func since_hit(event: String) -> float:
	var s := since(event)
	var out := -1.0
	for h: float in events[event].get("hits_s", []):
		if s >= h:
			out = s - h
	return out


## Krzywa [[s, wartość], …] (albo jej nazwa z `curves`), między punktami gładko.
func curve(keys: Variant, s: float) -> float:
	var points: Array = curves[keys] if keys is String else keys
	var out := float(points[0][1])
	for i in range(1, points.size()):
		out = lerpf(out, float(points[i][1]), smoothstep(float(points[i - 1][0]), float(points[i][0]), s))
	return out


## Wartość ruchu w tej chwili: fala × bramka zdarzenia × przygaszenie innym zdarzeniem.
func value(m: Dictionary, late := 0.0, axis := 0) -> float:
	var gate := 1.0
	if m.has("event"):
		gate = curve(m["keys"], since(m["event"]))
	var hush: Array = m.get("hush", [])
	if not hush.is_empty():
		gate *= 1.0 - curve(hush[1], since(hush[0]))
	if is_zero_approx(gate):
		return 0.0
	var power := float(m.get("pow", 1.0))
	var kind := str(m.get("do", "hold"))
	if kind == "hold":
		return gate if power == 1.0 else signf(gate) * pow(absf(gate), power)
	return _wave(kind, m, late, axis, power) * gate


func _wave(kind: String, m: Dictionary, late: float, axis: int, power: float) -> float:
	var period := float(m["every_s"])
	var shift := float(m.get("phase", 0.0)) - late * float(m.get("late", 1.0))
	var at := clock / every(period) + shift
	match kind:
		"sway":
			return sin(TAU * at)
		"rise":
			return pow(0.5 - 0.5 * cos(TAU * at), power)
		"roam":
			var out := 0.0
			for r in ROAM:
				out += r.y * sin(TAU * (clock / every(period / r.x) + shift * r.x + axis * AXIS * r.x))
			return out
		"spin":
			return fposmod(age / period, 1.0)
		"tick":
			var steps := float(m.get("steps", 60))
			var step := age / period * steps
			var u := clampf((step - floorf(step)) * period / steps / TICK_S, 0.0, 1.0)
			return (floorf(step) - 1.0 + _snap(u)) / steps if step >= 1.0 else 0.0
	push_warning("LivingArt: nieznany ruch '%s'" % kind)
	return 0.0


## Skok wskazówki: przelatuje za cel i wraca.
static func _snap(u: float) -> float:
	return 1.0 - pow(1.0 - u, 2.0) * cos(u * PI * 2.5)
