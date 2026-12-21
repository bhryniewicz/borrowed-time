# BigEventDiagTitle – napis dużego wydarzenia w układzie C1 (Grafik, 21.12.2026; autor wybrał wariant C1 z makiet
# art/v3/makiety/uklad_grenze.py `schemat_C1`): dwa słowa po przekątnej ANGLE (−8°) krojem Grenze Gotisch Black,
# litery rosną w prawo (perspektywa): małe słowo (np. „ZDOBYTO”) nad linią, wielkie („SCHEMAT!”) na linii.
# Podział tekstu: ostatnie słowo = wielkie, reszta = małe (PL „ZDOBYTO / SCHEMAT!”, EN „SCHEMATIC / FOUND!”).
# Glify z atlasu art/v3/gen_big_event_grenze_white.py (assets/ui/big_event/grenze/, wpisy `big_event_grenze_*`):
# lico `bone` (kość z cieniem – domyślne, czytelniejszy gotyk) albo `pure` (czysta biel jak makieta). Każda litera
# ma własny rozmiar (perspektywa) – rysowana z atlasu wypieczonego w największym rozmiarze (bez powiększania).
# Ruch 1:1 jak tytuł BigEventFx (nalot 2,7× ciemną sylwetką → uderzenie z błyskiem kości, sprężyna, echo konturu,
# przelot światła, błyski-gwiazdki, wyjście wzrostem i zanikiem) – stałe i krzywe z BigEventFx. Węzeł obrócony
# o ANGLE, litery w jego układzie wzdłuż osi x; środek węzła = środek prostokąta napisu (skok i sprężyna wokół niego).
# CanvasGroup – całość gaśnie jako jeden obraz (bez prześwitywania warstw liter przy zaniku).
# Barwy tylko Pal.*. „Ogranicz ruch”: nieruchomo, tylko alfa.
class_name BigEventDiagTitle
extends CanvasGroup

const META_JSON := "res://assets/ui/big_event/grenze/glyphs.json"
const ID_ATLAS := "big_event_grenze_%s_%s"
## kąt linii (°) i rozmiary kroju (px) pierwszej / ostatniej litery (makieta C1: wersalik 88 → 118 i 40 → 46)
const ANGLE := -8.0
const BIG_SIZES := Vector2(140.0, 187.0)
const SMALL_SIZES := Vector2(63.0, 73.0)
## rozstaw (px przy rozmiarze 100), małe słowo: odsunięcie nad linię (px) i przesunięcie wzdłuż linii (px)
const BIG_TRACK := 4.0
const SMALL_TRACK := 9.0
const SMALL_NORMAL := 140.0
const SMALL_DS := 4.0
## środek wielkiego słowa na linii (px od początku linii; = połowa „SCHEMAT!” z makiety) i jego maks. szerokość
const BIG_CENTER_S := 390.0
const MAX_W := 900.0
## cień pod napisem (ekran: przesunięcie px, krycie, rozmycie – kopie w promieniu px)
const SHADOW_OFF := Vector2(8, 14)
const SHADOW_A := 0.55
const SHADOW_BLUR := 5.0

## domyślne lico (sonda może przełączyć na `pure` – alternatywa czystej bieli)
static var face_default := "bone"

## środek napisu (w układzie rodzica) – ustawia wywołujący: początek linii + anchor_offset
var title_at := Vector2.ZERO
## przesunięcie środka napisu względem początku linii (ekran, z obrotem) – po set_words
var anchor_offset := Vector2.ZERO
var accents := {"echo": Pal.BONE, "approach": Pal.INK}
var sweep_every := 1.3
var sweep_k := 1.0
var glints := true

var _face := "bone"
## [słowo 0 małe / 1 wielkie, lewy-górny róg (lokalnie), skala, Rect2 warstwy 0, krok]
var _runs: Array = []
var _atlas := {}  # "small"/"big" → Texture2D
var _box := Rect2()
var _hit := -1.0
var _exit := 0.0
var _alpha := 1.0
var _echo_v := -1.0
var _glint_t := -1.0
var _shadow: Node2D
var _echo: Node2D
var _body: Node2D
var _sweep: Node2D
var _glint: Node2D
var _body_mat: ShaderMaterial
var _sweep_mat: ShaderMaterial
var _glow: Texture2D

static var _meta: Dictionary = {}


## Czy jest atlas lica (`bone` / `pure`) w obu rozmiarach i metadane.
static func available(face := "") -> bool:
	var f := face if face != "" else face_default
	return UiAssets.has_file(StringName(ID_ATLAS % [f, "big"])) \
		and UiAssets.has_file(StringName(ID_ATLAS % [f, "small"])) and not _meta_of(f + "_big").is_empty()


static func _meta_of(key: String) -> Dictionary:
	if _meta.is_empty() and FileAccess.file_exists(META_JSON):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(META_JSON))
		if d is Dictionary:
			_meta = d
	return _meta.get(key, {})


func _init() -> void:
	name = "BigEventDiagTitle"
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	visible = false
	_shadow = _child("Shadow", _draw_shadow, null)
	_echo = _child("Echo", _draw_echo, BigEventFx.SIL_SHADER)
	_body = _child("Body", _draw_body, BigEventFx.FLASH_SHADER)
	_sweep = _child("Sweep", _draw_sweep, BigEventFx.SWEEP_SHADER)
	_body_mat = _body.material
	_sweep_mat = _sweep.material
	_glint = _child("Glint", _draw_glint, null)
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_glint.material = add


func _child(n: String, f: Callable, sh: Shader) -> Node2D:
	var c := Node2D.new()
	c.name = n
	if sh != null:
		var m := ShaderMaterial.new()
		m.shader = sh
		c.material = m
	c.draw.connect(f)
	add_child(c)
	return c


## Napis (już przetłumaczony): ostatnie słowo wielkie, reszta małe. Zwraca false, gdy brak atlasu lub znaku.
func set_text(s: String, face := "") -> bool:
	_face = face if face != "" else face_default
	var t := s.strip_edges().to_upper()
	var cut := t.rfind(" ")
	var small := t.substr(0, cut).strip_edges() if cut > 0 else ""
	var big := t.substr(cut + 1) if cut > 0 else t
	_runs = []
	_glow = UiAssets.texture(BigEventFx.ID_GLOW) if UiAssets.has_file(BigEventFx.ID_GLOW) else null
	for w in ["small", "big"]:
		_atlas[w] = UiAssets.texture(StringName(ID_ATLAS % [_face, w]))
	var mb := _meta_of(_face + "_big")
	var ms := _meta_of(_face + "_small")
	if mb.is_empty() or ms.is_empty() or not _covers(mb, big) or not _covers(ms, small):
		return false
	var bw := _word(mb, big, BIG_SIZES, BIG_TRACK)
	var k := minf(1.0, MAX_W / maxf(1.0, float(bw["w"])))
	if k < 1.0:
		bw = _word(mb, big, BIG_SIZES * k, BIG_TRACK)
	var s0 := BIG_CENTER_S - float(bw["w"]) * 0.5
	_emit(bw, 1, Vector2(s0, 0.0))
	if small != "":
		_emit(_word(ms, small, SMALL_SIZES * k, SMALL_TRACK), 0, Vector2(s0 + SMALL_DS, -SMALL_NORMAL * k))
	# środek węzła = środek prostokąta napisu
	_box = Rect2()
	for i in _runs.size():
		var r: Array = _runs[i]
		var rr := Rect2(r[1] as Vector2, (r[3] as Rect2).size * float(r[2]))
		_box = rr if i == 0 else _box.merge(rr)
	var c := _box.get_center()
	for r: Array in _runs:
		r[1] = (r[1] as Vector2) - c
	_box.position -= c
	anchor_offset = c.rotated(deg_to_rad(ANGLE))
	for n: CanvasItem in [_shadow, _echo, _body, _sweep]:
		n.queue_redraw()
	return true


func _covers(m: Dictionary, s: String) -> bool:
	var gl: Dictionary = m.get("glyphs", {})
	for ch in s:
		if not gl.has(ch):
			return false
	return true


## Słowo z perspektywą: rozmiar liter liniowo sizes.x → sizes.y; litery względem pióra na linii bazowej.
func _word(m: Dictionary, s: String, sizes: Vector2, track: float) -> Dictionary:
	var gl: Dictionary = m["glyphs"]
	var kern: Dictionary = m.get("kern", {})
	var fs := float(m["font_size"])
	var n := s.length()
	var pen := 0.0
	var out: Array = []
	var last_track := 0.0
	for i in n:
		var ch := s[i]
		var sz := roundf(lerpf(sizes.x, sizes.y, float(i) / float(maxi(1, n - 1))))
		var k := sz / fs
		if i > 0:
			pen += float(kern.get(s[i - 1] + ch, 0.0)) * k
		var g: Dictionary = gl[ch]
		var r: Array = g["rect"]
		if float(r[2]) > 0.0:
			var off: Array = g["off"]
			out.append([Vector2(pen + float(off[0]) * k, float(off[1]) * k), k,
				Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])), float(g["step"])])
		last_track = track * sz / 100.0
		pen += float(g["adv"]) * k + last_track
	return {"runs": out, "w": pen - last_track}


func _emit(w: Dictionary, word: int, at: Vector2) -> void:
	for r: Array in w["runs"]:
		_runs.append([word, at + (r[0] as Vector2), r[1], r[2], r[3]])


## Chwila: `hit_dt` – s od uderzenia (ujemne – przed), `exit_u` – postęp wyjścia 0…1, `alpha` – krycie całości.
func update(hit_dt: float, exit_u: float, alpha := 1.0) -> void:
	_hit = hit_dt
	_exit = clampf(exit_u, 0.0, 1.0)
	_alpha = alpha
	var rm := Settings.reduce_motion
	visible = not _runs.is_empty() and (rm or hit_dt >= -BigEventFx.APPROACH_S) and alpha > 0.0 and _exit < 1.0
	if not visible:
		return
	position = title_at
	rotation_degrees = ANGLE
	var ex := 1.0 + BigEventFx.EXIT_GROW * _exit
	var fade := (1.0 - _exit * _exit) * _alpha
	if rm:
		scale = Vector2.ONE
		_look(fade, Pal.BONE, 0.0, -1.0, -1.0)
		_glint_t = -1.0
		return
	var t := _hit
	var u := BigEventFx.seg(t, -BigEventFx.APPROACH_S, 0.0)
	var s0 := BigEventFx.APPROACH_K - (BigEventFx.APPROACH_K - 1.0) * u * u * u
	var sp := BigEventFx.spring(t, BigEventFx.SPRING.x, BigEventFx.SPRING.y)
	scale = Vector2(s0 * (1.0 + 0.07 * sp), s0 * (1.0 - 0.11 * sp)) * ex
	var su := BigEventFx.seg(fposmod(t - BigEventFx.SWEEP_AT, sweep_every), 0.0, BigEventFx.SWEEP_S) \
		if t >= BigEventFx.SWEEP_AT and _exit <= 0.0 else -1.0
	_glint_t = t if glints and t >= 0.0 else -1.0
	var echo := BigEventFx.seg(t, 0.0, BigEventFx.ECHO_S) if t >= 0.0 else -1.0
	if t < 0.0:  # ciemna sylwetka pędząca w kamerę
		_look(minf(1.0, u * 4.0) * fade, accents["approach"], 0.75 * (1.0 - u * 0.5), su, echo)
	else:  # uderzenie: krótki błysk kości
		_look(fade, Pal.BONE, 0.9 * (1.0 - BigEventFx.seg(t, 0.0, 0.07)), su, echo)


func _look(alpha: float, flash_col: Color, flash: float, sweep_u: float, echo_v: float) -> void:
	modulate.a = alpha
	_body_mat.set_shader_parameter(&"flash_color", flash_col)
	_body_mat.set_shader_parameter(&"amount", flash)
	_shadow.visible = _hit >= 0.0 or Settings.reduce_motion
	var span := _box.size.x * 0.5 + 40.0
	_sweep.visible = sweep_u >= 0.0 and sweep_u < 1.0
	if _sweep.visible:
		_sweep_mat.set_shader_parameter(&"sweep_x", lerpf(-span, span, sweep_u))
		_sweep_mat.set_shader_parameter(&"sweep_w", _box.size.x * 0.12)
		_sweep_mat.set_shader_parameter(&"slope", 0.45)
		_sweep_mat.set_shader_parameter(&"k", sweep_k)
	_glint.visible = _glint_t >= 0.0
	if _glint.visible:
		_glint.queue_redraw()
	_echo_v = echo_v
	_echo.visible = echo_v >= 0.0 and echo_v < 1.0
	if _echo.visible:
		_echo.queue_redraw()


# --- rysowanie ---

## Warstwa `k` (0 back, 1 inner, 2 face) słowa `word` (−1 – oba), przesunięcie `at`, skala wokół środka `sc`.
func _layer(ci: CanvasItem, k: int, word: int, at: Vector2, sc: float, col: Color) -> void:
	for r: Array in _runs:
		if word >= 0 and int(r[0]) != word:
			continue
		var tex: Texture2D = _atlas["small" if int(r[0]) == 0 else "big"]
		var rr: Rect2 = r[3]
		var src := Rect2(rr.position + Vector2(float(r[4]) * k, 0.0), rr.size)
		ci.draw_texture_rect_region(tex, Rect2(at + (r[1] as Vector2) * sc, rr.size * float(r[2]) * sc), src, col)


func _draw_shadow() -> void:
	if _runs.is_empty():
		return
	var off := SHADOW_OFF.rotated(-deg_to_rad(ANGLE))
	for i in 5:
		var d := Vector2.ZERO if i == 0 else Vector2.from_angle(float(i) * TAU / 4.0) * SHADOW_BLUR
		_layer(_shadow, 0, -1, off + d, 1.0, Color(Pal.INK, SHADOW_A * (0.4 if i == 0 else 0.15)))


func _draw_body() -> void:
	for word in 2:  # słowo po słowie (wielkie nad małym), w słowie 3 przejścia
		for k in 3:
			_layer(_body, k, word, Vector2.ZERO, 1.0, Color.WHITE)


func _draw_sweep() -> void:
	_layer(_sweep, 2, -1, Vector2.ZERO, 1.0, Pal.BONE)


func _draw_echo() -> void:
	if _echo_v < 0.0 or _echo_v >= 1.0:
		return
	for kk: float in [0.0, 0.5]:
		var vv := clampf(_echo_v * 1.4 - kk * 0.4, 0.0, 1.0)
		var s0 := 1.0 + 0.32 * BigEventFx.out_cubic(vv)
		_layer(_echo, 0, -1, Vector2.ZERO, s0, Color(accents["echo"], 0.55 * (1.0 - vv)))


## Błyski-gwiazdki (lśnienie) na górnej krawędzi liter – jak BigEventFx.Text.
func _draw_glint() -> void:
	if _glow == null or _runs.is_empty():
		return
	for i in BigEventFx.GLINTS:
		var ph := _glint_t - BigEventFx.GLINT_EVERY * float(i) / float(BigEventFx.GLINTS)
		if ph < 0.0:
			continue
		var cyc := floori(ph / BigEventFx.GLINT_EVERY)
		var u := (ph - float(cyc) * BigEventFx.GLINT_EVERY) / BigEventFx.GLINT_S
		if u >= 1.0:
			continue
		var run: Array = _runs[int(BigEventFx.hash01(cyc * 7 + i, 61) * float(_runs.size())) % _runs.size()]
		var r: Rect2 = run[3]
		var sz := r.size * float(run[2])
		var p := (run[1] as Vector2) + Vector2(sz.x * (0.3 + 0.4 * BigEventFx.hash01(cyc, 67 + i)), sz.y * 0.22)
		var a := sin(PI * u)
		var ln := BigEventFx.GLINT_LEN * (0.6 + 0.4 * a)
		_glint.draw_set_transform(p, PI * 0.25 * u, Vector2.ONE)
		for d: Vector2 in [Vector2(ln, 3.0), Vector2(3.0, ln)]:
			_glint.draw_texture_rect(_glow, Rect2(-d, d * 2.0), false, Color(Pal.BONE, a))
		_glint.draw_texture_rect(_glow, Rect2(-Vector2.ONE * 10.0, Vector2.ONE * 20.0), false, Color(Pal.BONE, a))
		_glint.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
