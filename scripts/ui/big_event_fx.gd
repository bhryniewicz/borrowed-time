# BigEventFx – wzorzec „duże wydarzenie” (Grafik, 19.12.2026; autor: „przy większych eventach takie coś się dzieje –
# napis jak przy Ostatecznej Próbie, wow, dopingowo + światło jak przy Ostatecznej Próbie”).
# Dwie części, które wywołujący podpina w swoich warstwach:
# * `light` (Node2D, blend add) – POD przedmiotem wydarzenia: halo, gęste ostre promienie i szerokie miękkie
#   (obrót w przeciwne strony), jasny środek, iskry, rozbłysk w chwili uderzenia tytułu, poświata pod tytułem;
#   barwy z `light_colors` (domyślnie białe/kościane – jak promień przywołania Maszyn Próby);
# * `text` (Node2D) – NAD przedmiotem: tytuł (styl `big` – jak „PRÓBA”) i podpis (styl `small` – jak „OSTATECZNA”).
# Napisy składane z atlasu glifów (art/v3/gen_big_event.py → assets/ui/big_event/, wpisy `big_event_*`): krój i
# warstwy 1:1 z tytułu komunikatu v6 (InterDisplay Black Italic, lico kość, obwódka krwi, obrys, wytłoczka) – działa
# dla dowolnego tekstu (nazwy Maszyn, przyszłe eventy); znak spoza atlasu → zapas krojem BTSilkscreenPL.
# Ruch jak tytuł komunikatu v6: nalot z 2,7× ciemną sylwetką → uderzenie z błyskiem kości, sprężyna (squash),
# echo konturu w krwi, przelot światła co 2 s; podpis wjeżdża z lewej ze smugą; wyjście – lekki wzrost i zanik.
# Oś: wywołujący podaje czasy względem uderzenia tytułu i startu światła (`update`). Barwy tylko Pal.*.
# „Ogranicz ruch”: bez nalotu, sprężyny, echa, smugi, przelotu i obrotu promieni – całość nieruchoma, tylko alfa.
class_name BigEventFx
extends RefCounted

const META_JSON := "res://assets/ui/big_event/glyphs.json"
const ID_GLYPHS := "big_event_glyphs_%s"
const ID_RAYS := &"big_event_rays"
const ID_GLOW := &"big_event_glow"
const ID_DENSE := &"big_event_rays_dense"
const FLASH_SHADER := preload("res://shaders/reel_banner_flash.gdshader")
const SWEEP_SHADER := preload("res://shaders/big_event_sweep.gdshader")
const SIL_SHADER := preload("res://shaders/reel_silhouette.gdshader")
## tytuł: nalot (s przed uderzeniem) i skala startowa, sprężyna (Hz, tłumienie), echo, przelot światła
const APPROACH_S := 0.11
const APPROACH_K := 2.7
const SPRING := Vector2(3.0, 10.0)
const ECHO_S := 0.34
const SWEEP_AT := 0.32
const SWEEP_EVERY := 2.0
const SWEEP_S := 0.30
## podpis: wjazd (od, do – s po uderzeniu), przesunięcie startowe (px)
const SUB_IN := Vector2(0.06, 0.24)
const SUB_SLIDE := -280.0
## wyjście (część exit_u): wzrost
const EXIT_GROW := 0.12
## światło: promień (px ekranu), krycie warstw, obrót (°/s), narastanie (s od startu światła)
const LIGHT_IN_S := 0.30
## (19.12.2026, makieta Ostatecznej Próby: „mocniejsze światło, białe – pasuje do schematów”)
const RAYS_DENSE := Vector3(0.85, 5.0, 1.25)  # krycie, °/s, skala promienia (gęste, ostre)
const RAYS_WIDE := Vector3(0.55, -4.0, 1.1)  # szerokie, miękkie
const LIGHT_A := Vector3(0.50, 0.85, 0.22)  # krycie: halo, jasny środek, poświata pod tytułem
const SPARKS := 40
const RM_LIGHT := 0.7
const HIT_BOOST := 0.6
const HIT_BOOST_S := 0.5
const HIT_FLASH := Vector2(0.40, 0.13)  # krycie, s

## środki (w układzie rodzica węzłów): światło, tytuł, podpis; promień światła; maks. szerokość tytułu/podpisu
var light_at := Vector2.ZERO
var title_at := Vector2.ZERO
var sub_at := Vector2.ZERO
var light_r := 560.0
var max_w := Vector2(1040.0, 900.0)
## kąt napisów (°) – np. zgrany z przechyłem przedmiotu
var rot := -4.0
## barwy światła (tokeny Pal): domyślnie białe/kościane – jak promień przywołania Maszyn Próby
var light_colors := {"halo": Pal.BONE_SHADE, "rays": Pal.BONE_SHADE, "dense": Pal.BONE, "core": Pal.BONE,
	"spark": Pal.BONE_SHADE, "title": Pal.BONE_SHADE}

var light: Node2D
var text: Node2D

var _title: Text
var _sub: Text
var _hit := -1.0  # s od uderzenia tytułu (< 0 – przed)
var _lt := -1.0  # s od startu światła
var _exit := 0.0
var _alpha := 1.0
var _rays: Texture2D
var _glow: Texture2D
var _dense: Texture2D

static var _meta: Dictionary = {}


## Czy są części wzorca (atlas `big`, `small`, promienie).
static func available() -> bool:
	return UiAssets.has_file(StringName(ID_GLYPHS % "big")) and UiAssets.has_file(StringName(ID_GLYPHS % "small")) \
		and UiAssets.has_file(ID_RAYS) and not _meta_of("big").is_empty()


static func _meta_of(style: String) -> Dictionary:
	if _meta.is_empty() and FileAccess.file_exists(META_JSON):
		var d: Variant = JSON.parse_string(FileAccess.get_file_as_string(META_JSON))
		if d is Dictionary:
			_meta = d
	return _meta.get(style, {})


## Tworzy węzły: światło w `light_parent`, napisy w `text_parent` (oba z filtrem liniowym).
func attach(light_parent: Node, text_parent: Node) -> void:
	light = Node2D.new()
	light.name = "BigEventLight"
	light.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var add := CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	light.material = add
	light.draw.connect(_draw_light)
	light.visible = false
	light_parent.add_child(light)
	text = Node2D.new()
	text.name = "BigEventText"
	text.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	text.visible = false
	text_parent.add_child(text)
	_title = Text.new("big")
	_sub = Text.new("small")
	text.add_child(_title)
	text.add_child(_sub)


## Napisy (już przetłumaczone): tytuł i podpis (pusty – bez podpisu).
func set_texts(title: String, sub: String) -> void:
	if _title == null:
		return
	_title.set_text(title.to_upper(), max_w.x)
	_sub.set_text(sub.to_upper(), max_w.y)
	_rays = UiAssets.texture(ID_RAYS) if UiAssets.has_file(ID_RAYS) else null
	_glow = UiAssets.texture(ID_GLOW) if UiAssets.has_file(ID_GLOW) else null
	_dense = UiAssets.texture(ID_DENSE) if UiAssets.has_file(ID_DENSE) else null


## Chwila pokazu: `hit_dt` – s od uderzenia tytułu (ujemne – przed), `light_dt` – s od startu światła,
## `exit_u` – postęp wyjścia 0…1, `alpha` – krycie całości (np. zanik przy „Ogranicz ruch”).
func update(hit_dt: float, light_dt: float, exit_u: float, alpha := 1.0) -> void:
	_hit = hit_dt
	_lt = light_dt
	_exit = clampf(exit_u, 0.0, 1.0)
	_alpha = alpha
	if light == null:
		return
	var rm := Settings.reduce_motion
	light.visible = (rm or light_dt >= 0.0) and alpha > 0.0 and _exit < 1.0
	text.visible = (rm or hit_dt >= -APPROACH_S) and alpha > 0.0 and _exit < 1.0
	if light.visible:
		light.queue_redraw()
	if text.visible:
		_place_title(rm)
		_place_sub(rm)


func hide() -> void:
	if light != null:
		light.visible = false
		text.visible = false


# --- tytuł i podpis ---

func _place_title(rm: bool) -> void:
	var t := _hit
	_title.position = title_at
	_title.rotation_degrees = rot
	var ex := 1.0 + EXIT_GROW * _exit
	var fade := (1.0 - _exit * _exit) * _alpha
	if rm:
		_title.scale = Vector2.ONE
		_title.look(1.0 * fade, Pal.BONE, 0.0, -1.0, -1.0)
		return
	var u := seg(t, -APPROACH_S, 0.0)
	var s0 := APPROACH_K - (APPROACH_K - 1.0) * u * u * u
	var sp := spring(t, SPRING.x, SPRING.y)
	_title.scale = Vector2(s0 * (1.0 + 0.07 * sp), s0 * (1.0 - 0.11 * sp)) * ex
	var su := seg(fposmod(t - SWEEP_AT, SWEEP_EVERY), 0.0, SWEEP_S) if t >= SWEEP_AT and _exit <= 0.0 else -1.0
	var echo := seg(t, 0.0, ECHO_S) if t >= 0.0 else -1.0
	if t < 0.0:  # ciemna sylwetka pędząca w kamerę
		_title.look(minf(1.0, u * 4.0) * fade, Pal.SCAB_DARK, 0.75 * (1.0 - u * 0.5), su, echo)
	else:  # uderzenie: krótki błysk kości
		_title.look(fade, Pal.BONE, 0.9 * (1.0 - seg(t, 0.0, 0.07)), su, echo)


func _place_sub(rm: bool) -> void:
	_sub.visible = not _sub.empty()
	if not _sub.visible:
		return
	_sub.rotation_degrees = rot
	var fade := (1.0 - _exit * _exit) * _alpha
	if rm:
		_sub.position = sub_at
		_sub.scale = Vector2.ONE
		_sub.ghosts = []
		_sub.look(fade, Pal.BONE, 0.0, -1.0, -1.0)
		return
	var us := oquint(seg(_hit, SUB_IN.x, SUB_IN.y))
	_sub.position = sub_at + Vector2(SUB_SLIDE * (1.0 - us), 0)
	var ex := 1.0 + EXIT_GROW * _exit
	_sub.scale = Vector2(1.0 + 0.25 * (1.0 - us), 1.0 - 0.15 * (1.0 - us)) * ex
	var gh: Array = []
	for k in range(3, 0, -1):  # smuga: sylwetki krwi za wjeżdżającym podpisem
		var uk := oquint(seg(_hit - 0.014 * k, SUB_IN.x, SUB_IN.y))
		if uk > 0.0 and uk < 0.98:
			gh.append({"dx": SUB_SLIDE * (uk - us), "a": 0.35 * float(k) / 3.0 * fade})
	_sub.ghosts = gh
	_sub.look(maxf(us, 0.001) * fade, Pal.BONE, 0.0, -1.0, -1.0)


# --- światło ---

func _draw_light() -> void:
	var rm := Settings.reduce_motion
	var base := (1.0 - _exit) * _alpha
	var k := (RM_LIGHT if rm else back_out(seg(_lt, 0.0, LIGHT_IN_S), 1.1)) * base
	if k <= 0.0:
		return
	var boost := 0.0
	if not rm and _hit >= 0.0:
		boost = HIT_BOOST * (1.0 - out_cubic(seg(_hit, 0.0, HIT_BOOST_S)))
	var t := 0.0 if rm else _lt
	var pulse := 0.0 if rm else 0.06 * sin(t * 4.2)
	var c := light_at
	var col_a: Color = light_colors["halo"]
	var col_r: Color = light_colors["rays"]
	var col_d: Color = light_colors["dense"]
	var col_c: Color = light_colors["core"]
	_soft(c, Vector2.ONE * light_r * 1.05 * (1.0 + boost * 0.3), Color(col_a, (LIGHT_A.x + pulse) * k))
	if _rays != null:
		_spin(_rays, c, light_r * RAYS_WIDE.z * (1.0 + boost * 0.25), RAYS_WIDE.y * t + 11.0,
			Color(col_r, minf(1.0, RAYS_WIDE.x * k * (1.0 + boost))))
	if _dense != null:
		_spin(_dense, c, light_r * RAYS_DENSE.z * (1.0 + boost * 0.35), RAYS_DENSE.y * t,
			Color(col_d, minf(1.0, RAYS_DENSE.x * k * (1.0 + boost))))
	_soft(c, Vector2.ONE * light_r * 0.5 * (1.0 + boost * 0.4), Color(col_c, (LIGHT_A.y + pulse) * k))
	if not rm:
		_sparks(c, t, k)
	# poświata pod tytułem
	if rm or _hit >= 0.0:
		var sz := _title.size_px() * Vector2(0.62, 0.55)
		_soft(title_at, sz, Color(light_colors["title"], LIGHT_A.z * base * (1.0 if rm else seg(_hit, 0.0, 0.1))))
	# rozbłysk uderzenia
	if not rm and _hit >= 0.0:
		var f := HIT_FLASH.x * (1.0 - seg(_hit, 0.03, HIT_FLASH.y))
		if f > 0.0:
			_soft(c, Vector2.ONE * light_r * 0.9, Color(Pal.BONE, f * _alpha))


## Iskry/pył: punkty lecące od środka na zewnątrz (kąt, prędkość, faza z haszu – deterministycznie).
func _sparks(c: Vector2, t: float, k: float) -> void:
	var col: Color = light_colors["spark"]
	for i in SPARKS:
		var life := 1.2 + 0.8 * hash01(i, 3)
		var u := fposmod(t / life + hash01(i, 7), 1.0)
		var ang := hash01(i, 11) * TAU
		var r0 := light_r * (0.18 + 0.12 * hash01(i, 13))
		var d := r0 + light_r * 0.75 * (0.4 + 0.6 * hash01(i, 17)) * out_cubic(u)
		var p := c + Vector2(cos(ang), sin(ang) * 0.85) * d + Vector2(0, -30.0 * u)
		var a := k * sin(PI * u) * (0.5 + 0.5 * hash01(i, 19))
		var sz := 3.0 + 5.0 * hash01(i, 23)
		_soft(p, Vector2.ONE * sz * 2.2, Color(col, a * 0.5))
		_soft(p, Vector2.ONE * sz * 0.8, Color(Pal.BONE, a))


static func hash01(i: int, s: int) -> float:
	var h := (i * 374761393 + s * 668265263) & 0x7fffffff
	h = ((h ^ (h >> 13)) * 1274126177) & 0x7fffffff
	return float(h % 10007) / 10007.0


func _soft(at: Vector2, r: Vector2, col: Color) -> void:
	if _glow == null or col.a <= 0.0:
		return
	light.draw_texture_rect(_glow, Rect2(at - r, r * 2.0), false, col)


func _spin(tex: Texture2D, at: Vector2, r: float, deg: float, col: Color) -> void:
	light.draw_set_transform(at, deg_to_rad(deg), Vector2.ONE)
	light.draw_texture_rect(tex, Rect2(-Vector2.ONE * r, Vector2.ONE * r * 2.0), false, col)
	light.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


# --- krzywe ---

static func seg(t: float, a: float, b: float) -> float:
	return clampf((t - a) / (b - a), 0.0, 1.0) if b > a else (1.0 if t >= a else 0.0)


static func out_cubic(u: float) -> float:
	return 1.0 - pow(1.0 - u, 3.0)


static func oquint(u: float) -> float:
	return 1.0 - pow(1.0 - u, 5.0)


static func back_out(u: float, s := 1.4) -> float:
	var v := u - 1.0
	return v * v * ((s + 1.0) * v + s) + 1.0


static func spring(t: float, freq: float, damp: float) -> float:
	return 0.0 if t < 0.0 else exp(-damp * t) * cos(TAU * freq * t)


## Napis z atlasu glifów (3 przejścia: back, inner, face) + echo konturu, przelot światła, smuga; środek = zaczep
## (linia środka wersalika). Skala dopasowania do szerokości wliczona w rysowanie.
class Text:
	extends Node2D

	var ghosts: Array = []  # [{dx, a}] – sylwetki krwi (smuga wjazdu)
	var _style := ""
	var _m: Dictionary = {}
	var _atlas: Texture2D
	var _runs: Array = []  # [[pozycja (px atlasu, względem środka), Rect2 warstwy 0, krok]]
	var _fit := 1.0
	var _w := 0.0
	var _text := ""
	var _fallback := false
	var _body: Node2D
	var _echo: Node2D
	var _sweep: Node2D
	var _body_mat: ShaderMaterial
	var _sweep_mat: ShaderMaterial
	var _echo_v := -1.0

	func _init(style: String) -> void:
		_style = style
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		_echo = _child("Echo", _draw_echo, BigEventFx.SIL_SHADER)
		_body = _child("Body", _draw_body, BigEventFx.FLASH_SHADER)
		_sweep = _child("Sweep", _draw_sweep, BigEventFx.SWEEP_SHADER)
		_body_mat = _body.material
		_sweep_mat = _sweep.material

	func _child(n: String, f: Callable, sh: Shader) -> Node2D:
		var c := Node2D.new()
		c.name = n
		var m := ShaderMaterial.new()
		m.shader = sh
		c.material = m
		c.draw.connect(f)
		add_child(c)
		return c

	func empty() -> bool:
		return _text == ""

	## Rozmiar napisu na ekranie (px, bez skali węzła).
	func size_px() -> Vector2:
		return Vector2(_w, float(_m.get("cap", 60.0)) * 1.5) * _fit

	func set_text(s: String, max_w: float) -> void:
		_text = s
		_m = BigEventFx._meta_of(_style)
		_runs = []
		_fallback = false
		if s == "" or _m.is_empty():
			_fallback = s != ""
			_w = 0.0
			_queue()
			return
		var gl: Dictionary = _m["glyphs"]
		var kern: Dictionary = _m.get("kern", {})
		for ch in s:
			if not gl.has(ch):
				_fallback = true
		_atlas = UiAssets.texture(StringName(BigEventFx.ID_GLYPHS % _style))
		if _fallback or _atlas == null:
			_fallback = true
			_w = float(_fb_font().get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, _fb_size()).x)
			_fit = minf(1.0, max_w / maxf(1.0, _w))
			_queue()
			return
		var pen := 0.0
		var prev := ""
		for ch in s:
			if prev != "":
				pen += float(kern.get(prev + ch, 0.0))
			var g: Dictionary = gl[ch]
			var r: Array = g["rect"]
			if float(r[2]) > 0.0:
				var off: Array = g["off"]
				_runs.append([Vector2(pen + float(off[0]), float(off[1])),
					Rect2(float(r[0]), float(r[1]), float(r[2]), float(r[3])), float(g["step"])])
			pen += float(g["adv"])
			prev = ch
		_w = pen
		_fit = minf(1.0, max_w / maxf(1.0, _w))
		# środek: poziomo połowa szerokości, pionowo środek wersalika (linia bazowa = +cap/2)
		var c := Vector2(_w * 0.5, -float(_m["cap"]) * 0.5)
		for run: Array in _runs:
			run[0] = (run[0] as Vector2) - c
		_queue()

	func _queue() -> void:
		_body.queue_redraw()
		_sweep.queue_redraw()
		_echo.queue_redraw()

	## Wygląd: krycie, błysk (kolor, siła), przelot światła (postęp 0…1, < 0 – brak), echo (postęp, < 0 – brak).
	func look(alpha: float, flash_col: Color, flash: float, sweep_u: float, echo_v: float) -> void:
		modulate.a = alpha
		_body_mat.set_shader_parameter(&"flash_color", flash_col)
		_body_mat.set_shader_parameter(&"amount", flash)
		var span := _w * 0.5 + 40.0
		_sweep.visible = sweep_u >= 0.0 and sweep_u < 1.0 and not _fallback
		if _sweep.visible:
			_sweep_mat.set_shader_parameter(&"sweep_x", lerpf(-span, span, sweep_u) * _fit)
			_sweep_mat.set_shader_parameter(&"sweep_w", _w * 0.12 * _fit)
			_sweep_mat.set_shader_parameter(&"slope", 0.45)
			_sweep_mat.set_shader_parameter(&"k", 0.85)
		_echo_v = echo_v
		_echo.visible = (echo_v >= 0.0 and echo_v < 1.0 or not ghosts.is_empty()) and not _fallback
		if _echo.visible:
			_echo.queue_redraw()

	func _layer(ci: CanvasItem, k: int, at: Vector2, sc: float, col: Color) -> void:
		for run: Array in _runs:
			var r: Rect2 = run[1]
			var src := Rect2(r.position + Vector2(float(run[2]) * k, 0.0), r.size)
			ci.draw_texture_rect_region(_atlas, Rect2(at + (run[0] as Vector2) * sc, r.size * sc), src, col)

	func _draw_body() -> void:
		if _text == "":
			return
		if _fallback:
			var f := _fb_font()
			var fs := _fb_size()
			var p := Vector2(-_w * 0.5, f.get_ascent(fs) * 0.5) * _fit
			_body.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE * _fit)
			_body.draw_string_outline(f, p / _fit, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, 10, Pal.INK)
			_body.draw_string(f, p / _fit, _text, HORIZONTAL_ALIGNMENT_LEFT, -1, fs, Pal.BONE)
			_body.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)
			return
		for k in 3:
			_layer(_body, k, Vector2.ZERO, _fit, Color.WHITE)

	func _draw_sweep() -> void:
		if not _fallback and _text != "":
			_layer(_sweep, 2, Vector2.ZERO, _fit, Pal.BONE)

	func _draw_echo() -> void:
		if _fallback or _text == "":
			return
		for g: Dictionary in ghosts:
			_layer(_echo, 0, Vector2(float(g["dx"]), 0.0), _fit, Color(Pal.BLOOD, float(g["a"])))
		if _echo_v < 0.0 or _echo_v >= 1.0:
			return
		for kk: float in [0.0, 0.5]:
			var vv := clampf(_echo_v * 1.4 - kk * 0.4, 0.0, 1.0)
			var s0 := 1.0 + 0.32 * BigEventFx.out_cubic(vv)
			_layer(_echo, 0, Vector2.ZERO, _fit * s0, Color(Pal.BLOOD, 0.55 * (1.0 - vv)))

	func _fb_font() -> Font:
		return ReelWinFxKit.font()

	func _fb_size() -> int:
		return 96 if _style == "big" else 48
