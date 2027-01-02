# Kadr intra (01.01.2027): warstwy `intro_*` z manifestu na wspólnym płótnie, kamera z paralaksą, łuny, żar i wstrząsy.
# Ujęcia (shot_*.gd) dziedziczą i w `apply(t)` ustawiają WSZYSTKO z czasu t – bez Tweenów, więc każdą chwilę da się
# pokazać od razu (testy, „Ogranicz ruch”: jeden stojący kadr `still`). Współrzędne: px płótna warstwy (pola `at`,
# `points` w data/assets.json), na ekran przelicza `spot()`.
extends Node2D

const CENTER := Vector2(960, 540)
const SCREEN := Vector2(1920, 1080)

## Długość ujęcia [s] (data/balance.json → ui.intro.shots).
var seconds := 1.0
var shift := Vector2.ZERO
var zoom := 1.0

var _canvas := Vector2(2112, 1188)
var _last := -1.0
var _cued: Array[String] = []
var _layers: Array[Dictionary] = []  # {node, base, depth}


## Ujęcie buduje swoje warstwy.
func build() -> void:
	pass


## Ustawia kadr na chwilę `t`.
func apply(_t: float) -> void:
	pass


## Chwila pokazywana przy „Ogranicz ruch”.
func still() -> float:
	return seconds * 0.5


func step(t: float) -> void:
	apply(t)
	_last = t


## Dźwięk w chwili `at` (raz; brak wpisu w data/audio.json = cisza).
func cue(t: float, at: float, id: String, opts: Dictionary = {}) -> void:
	if _last < at and t >= at and not Settings.reduce_motion:
		AudioHub.play(id, opts)
		_cued.append(id)


## Ucina dźwięki ujęcia (pominięcie intra).
func hush() -> void:
	for id in _cued:
		AudioHub.stop(id)
	_cued.clear()


static func tex(id: StringName) -> Texture2D:
	var path := "res://" + String(UiAssets.entry(id).get("file", ""))
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func vec(v: Variant) -> Vector2:
	return Vector2(float(v[0]), float(v[1])) if v is Array and (v as Array).size() == 2 else Vector2.ZERO


func point(id: StringName, key: String) -> Vector2:
	return vec((UiAssets.entry(id).get("points", {}) as Dictionary).get(key, [0, 0]))


## Warstwa ujęcia; `depth` – ile ruchu kamery dostaje (0 = stoi, 1 = plan główny, > 1 = blisko widza).
func layer(id: StringName, depth := 1.0) -> Sprite2D:
	var e := UiAssets.entry(id)
	var s := Sprite2D.new()
	s.name = String(id)
	s.centered = false
	s.texture = tex(id)
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var n := int(e.get("frames", 1))
	s.hframes = mini(4, n)
	s.vframes = ceili(n / 4.0)
	if depth == 1.0:
		_canvas = vec(e.get("canvas", [2112, 1188]))
	add_child(s)
	_layers.append({"node": s, "base": vec(e.get("at", [0, 0])), "depth": depth})
	return s


## Oś obrotu warstwy w punkcie płótna.
func pivot(s: Sprite2D, at: Vector2) -> void:
	for l in _layers:
		if l["node"] == s:
			s.offset = (l["base"] as Vector2) - at
			l["base"] = at


## Przesunięcie jednej warstwy względem jej miejsca.
func nudge(s: Node2D, by: Vector2) -> void:
	for l in _layers:
		if l["node"] == s:
			s.position = spot((l["base"] as Vector2) + by, l["depth"])


func spot(p: Vector2, depth := 1.0) -> Vector2:
	return CENTER + (p - _canvas * 0.5) * mag(depth) + shift * depth


func mag(depth := 1.0) -> float:
	return 1.0 + (zoom - 1.0) * depth


func cam(to: Vector2, z := 1.0) -> void:
	shift = to
	zoom = z
	for l in _layers:
		var n: Node2D = l["node"]
		n.position = spot(l["base"], l["depth"])
		n.scale = Vector2.ONE * mag(l["depth"])


## Miękka łuna (dodawana do obrazu). Rozmiar = średnica [px].
func glow(color: Color, px: float) -> Sprite2D:
	var g := Gradient.new()
	g.set_color(0, color)
	g.set_color(1, Color(color, 0.0))
	g.add_point(0.35, Color(color, color.a * 0.45))
	g.add_point(0.7, Color(color, color.a * 0.1))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 256
	t.height = 256
	var s := Sprite2D.new()
	s.texture = t
	s.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	s.scale = Vector2.ONE * px / 256.0
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	s.material = m
	add_child(s)
	return s


## Drobinki żaru unoszące się w kadrze; rysowane z czasu `t`.
func embers(n: int, color: Color) -> Node2D:
	var e := Node2D.new()
	e.set_meta(&"t", 0.0)
	e.draw.connect(func() -> void:
		var t := float(e.get_meta(&"t"))
		for i in n:
			var v := 40.0 + 90.0 * rnd(i, 1)
			var y := fposmod(SCREEN.y * rnd(i, 2) - v * t, SCREEN.y)
			var x := SCREEN.x * rnd(i, 3) + 34.0 * sin(t * (0.8 + rnd(i, 4)) + i)
			var a := (0.35 + 0.65 * rnd(i, 5)) * (0.6 + 0.4 * sin(t * 7.0 + i * 2.0)) * smoothstep(0.0, 260.0, y)
			e.draw_circle(Vector2(x, y), 1.4 + 2.2 * rnd(i, 6), Color(color, color.a * a), true, -1.0, true))
	add_child(e)
	return e


static func show_embers(e: Node2D, t: float) -> void:
	e.set_meta(&"t", t)
	e.queue_redraw()


# --- krzywe -------------------------------------------------------------------------------------------------------

static func seg(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0)


static func soft(t: float, a: float, b: float) -> float:
	return smoothstep(0.0, 1.0, seg(t, a, b))


static func out_c(u: float) -> float:
	return 1.0 - pow(1.0 - u, 3.0)


static func rnd(i: int, k: int) -> float:
	return fposmod(sin(i * 127.1 + k * 311.7) * 43758.5453, 1.0)


## Gasnący wstrząs po uderzeniu w chwili `at`.
static func shake(t: float, at: float, px: float, len_s := 0.4) -> Vector2:
	if t < at or t > at + len_s:
		return Vector2.ZERO
	var k := 1.0 - (t - at) / len_s
	return Vector2(sin((t - at) * 71.0) * 0.6, cos((t - at) * 83.0)) * px * k * k
