# HourglassRain – tło ekranu Koniec życia (makieta ScreenLifeSummary, system designu D56): na siatce 640×360 (×3)
# klepsydry lecą w górę w 3 warstwach (far: małe sylwetki `scab` ×3, mid: duże czarne ×3, near: duże kolorowe ×6)
# i koziołkują taśmami Animatora `hourglass_rain_tumble_*` (obrót = podmiana klatek, 12 fps); 40 ziaren
# `flesh`/`bone-shade`. Ruch skokowy co 1/12 s na pikselach siatki. „Ogranicz ruch” – wszystko stoi (klatka 0).
# Losowość czysto kosmetyczna, deterministyczna (własne LCG z ziarna – nie Rng: nie zaburza strumieni gry).
class_name HourglassRain
extends Control

const GRID := Vector2(640, 360)
const K := 3
const STEP := 1.0 / 12.0
## warstwa: [liczba, prędkość px/s, wahanie px, skala na siatce, id taśmy]
const LAYERS := [
	["far", 14, 5.0, 3.0, 1, &"hourglass_rain_tumble_small_far"],
	["mid", 9, 10.0, 3.0, 1, &"hourglass_rain_tumble_big_mid"],
	["near", 5, 18.0, 6.0, 2, &"hourglass_rain_tumble_big_near"],
]
const GRAINS := 40

var _seed := 11
var _parts: Array[Dictionary] = []
var _grains: Array[Dictionary] = []
var _acc := 0.0


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in GRAINS:
		var g := ColorRect.new()
		g.color = Pal.FLESH if _rnd() < 0.5 else Pal.BONE_SHADE
		g.size = Vector2(K, K)
		g.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(g)
		_grains.append({"node": g, "x": _rnd() * GRID.x, "y": _rnd() * GRID.y, "sp": 8.0 + _rnd() * 14.0})
	for l: Array in LAYERS:
		for i in int(l[1]):
			var r := UiAssets.sprite(StringName(str(l[5]).replace("tumble_", "")), 1)
			var a := UiAnim.new(r)
			add_child(r)
			add_child(a)
			var sc := int(l[4]) * K
			var old_h := r.texture.get_size().y * sc  # wysokość na ekranie jak w pixel arcie (siatka ×3/×6)
			if a.play(l[5]):
				a.show_frame(floori(_rnd() * 4.0))
			# v3 (A1/G5): klatki 115×172 / 64×96 (zamiast 18×18) – proporcje kadru taśmy przy dawnej wysokości
			# ekranowej, filtr liniowy; stara taśma pixel art – rozmiar klatki × skala jak dawniej
			var f0 := CellarArt.frame0(l[5])
			if f0 != null and f0.get_width() > 18:
				r.custom_minimum_size = Vector2(roundf(old_h * 1.6 * f0.get_width() / f0.get_height()), roundf(old_h * 1.6))
				r.size = r.custom_minimum_size
				UiAssets.linear(r)
			else:
				r.size = r.texture.get_size() * sc
			var p := {"node": r, "anim": a, "sp": float(l[2]), "sw": float(l[3]), "x": _rnd() * GRID.x,
				"y": _rnd() * GRID.y, "ph": _rnd() * TAU}
			_parts.append(p)
	_place()


func _rnd() -> float:
	_seed = (_seed * 1103515245 + 12345) & 0x7fffffff
	return float(_seed) / float(0x7fffffff)


func _process(delta: float) -> void:
	if Settings.reduce_motion:
		return
	_acc += minf(delta, 0.25)
	var moved := false
	while _acc >= STEP:
		_acc -= STEP
		moved = true
		for p in _parts:
			p["y"] = float(p["y"]) - float(p["sp"]) * STEP
			p["ph"] = float(p["ph"]) + STEP * 0.9
			if float(p["y"]) < -60.0:
				p["y"] = GRID.y + 20.0 + _rnd() * 40.0
				p["x"] = _rnd() * GRID.x
		for g in _grains:
			g["y"] = float(g["y"]) - float(g["sp"]) * STEP
			g["x"] = float(g["x"]) + sin((float(g["y"]) + float(g["sp"])) * 0.05) * 0.3
			if float(g["y"]) < -4.0:
				g["y"] = GRID.y + 4.0
				g["x"] = _rnd() * GRID.x
	if moved:
		_place()


## Pozycje na siatce 640×360 → ekran (×3, całe piksele siatki), wyśrodkowane w obszarze kontrolki.
func _place() -> void:
	var off := ((size - GRID * K) * 0.5).floor()
	for g in _grains:
		(g["node"] as Control).position = off + Vector2(roundf(float(g["x"])), roundf(float(g["y"]))) * K
	for p in _parts:
		var x := float(p["x"]) + sin(float(p["ph"])) * float(p["sw"])
		(p["node"] as Control).position = off + Vector2(roundf(x), roundf(float(p["y"]))) * K
