# TabBackdrop – wspólne tło zakładek pola gry (MASZYNY / Warsztat, SKLEP, ALEMBIK, WKRÓTCE; 17.12.2026, uwaga autora:
# „malowane w palecie jak główny ekran – tło takie, a przedmioty przed nim jakoś inaczej”).
#
# DWA PLANY
# 1. Tło-pomieszczenie (cofnięte w głąb): ta sama ilustracja co Piwnica (`cellar_floor_v4` – łuki, chorągwie,
#    świece, kamienna posadzka), ale w innym kadrze (przybliżenie + punkt skupienia) i świetle wariantu. Shader
#    `tab_backdrop` robi je miękkim (rozmycie), ciemniejszym, przytłumionym (odbarwienie + ton pomieszczenia),
#    z mgłą od podłogi i winietą. Nad nim – plamy światła świec (addytywne, kolor z `Pal`), migoczą skokowo
#    (6 kl./s), przy „Ogranicz ruch” stoją.
# 2. Pierwszy plan (przedmioty: lady, półki, stół, Maszyny, towary, krata, łańcuch, kłódka) – ostry i wyraźny:
#    shader `prop_ink` na CanvasGroup przedmiotu daje obrys `void` (3 px), światło krawędzi od lewej-góry (kolor
#    `rim` wariantu – np. `bone-shade` / `flesh`), twardy cień rzucony w prawo-dół (`ink`, 8 px), lekkie podbicie
#    kontrastu; pod stopami miękki cień kontaktowy (elipsa `void-deep`) na plamie światła `flesh-dark` – przedmiot
#    „stoi na scenie”, odcięty od tła.
#
# API (dla ekranów zakładek)
#   var bd := TabBackdrop.make(&"workshop")       # albo TabBackdrop.new() + variant = &"shop" przed add_child
#   add_child(bd)                                 # wypełnia rodzica (PRESET_FULL_RECT) – rodzic = pole gry
#   bd.add_prop(item, at, opts) -> TabBackdrop.Prop   # posadź przedmiot na warstwie Props (nad tłem)
#   TabBackdrop.make_prop(item, opts) -> Prop     # sam przedmiot w stylu pierwszego planu (np. do kontenera)
#   bd.floor_y() -> float                         # y linii posadzki w kadrze (px lokalne) – gdzie stawiać stopy
#   bd.tex_to_local(p) -> Vector2                 # punkt ilustracji tła (px pliku) → px lokalne kadru
#   bd.props() -> Control                         # warstwa przedmiotów (UI ekranu dokładaj nad backdropem)
#   item: StringName (id z data/assets.json – rozmiar z display_scale, filtr z manifestu), Texture2D albo Control
#         (rysowany kodem – jego `size` / `custom_minimum_size`).
#   at:   punkt zaczepienia w px lokalnych backdropu; `opts.anchor` mówi, który punkt przedmiotu to jest:
#         &"bottom" (domyślnie – środek podstawy, stoi na posadzce), &"top" (wisi), &"center".
#   opts: height: float (wysokość na ekranie; szerokość z proporcji), size: Vector2, flip: bool,
#         outline: float (px, 0 = bez; dom. 3), outline_color: Color (dom. Pal.VOID),
#         rim: bool (dom. true), rim_color: Color (dom. z wariantu), rim_px: float (4), rim_alpha: float (0,8),
#         drop: Vector2 (cień rzucony, dom. (8,8); ZERO = bez), drop_alpha: float (0,55),
#         shadow: bool (cień kontaktowy, dom. true dla &"bottom"), shadow_w: float (szer. elipsy / szer. rzeczy, 0,9),
#         pool: bool (plama światła `flesh-dark` na posadzce pod przedmiotem, dom. = shadow),
#         lift: float (podbicie kontrastu, 0,12), mouse: bool (przedmiot klikalny – dom. false = IGNORE).
#   Kolory tylko `Pal.*`. Nic nie liczy i nie czyta stanu gry.
class_name TabBackdrop
extends Control

const ROOM_ID := &"cellar_floor_v4"
const ROOM_SHADER := preload("res://shaders/tab_backdrop.gdshader")
const PROP_SHADER := preload("res://shaders/prop_ink.gdshader")
const FLICKER_FPS := 6.0
## Linia posadzki w ilustracji tła (px pliku `cellar_floor_v4` – pod łukami).
const ROOM_FLOOR_TEX_Y := 340.0

## Warianty pomieszczeń: kadr ilustracji (`focus` px pliku, `zoom` względem „cover”), shader (rozmycie,
## przyciemnienie, odbarwienie, ton `tint` = nazwa stałej Pal), światła (`tex` px pliku albo `rel` 0..1 kadru,
## `r` promień px ekranu, `c` stała Pal, `a` siła) i kolor światła krawędzi przedmiotów (`rim`).
const VARIANTS := {
	&"workshop": {
		"focus": Vector2(700, 300), "zoom": 1.55, "blur": 1.3, "darken": 0.18, "desat": 0.15,
		"tint": &"SCAB_DARK", "tint_amt": 0.25, "vig": 0.75, "fog": 0.5, "rim": &"FLESH",
		"lights": [
			{"tex": Vector2(680, 262), "r": 300.0, "c": &"BLOOD", "a": 0.55},
			{"rel": Vector2(0.5, 1.05), "r": 620.0, "c": &"SCAB", "a": 0.35},
		],
	},
	&"shop": {
		"focus": Vector2(1300, 280), "zoom": 1.5, "blur": 1.3, "darken": 0.2, "desat": 0.15,
		"tint": &"SCAB", "tint_amt": 0.2, "vig": 0.75, "fog": 0.5, "rim": &"BONE_SHADE",
		"lights": [
			{"tex": Vector2(1255, 165), "r": 340.0, "c": &"BLOOD", "a": 0.6},
			{"tex": Vector2(1385, 255), "r": 240.0, "c": &"BLOOD", "a": 0.5},
			{"rel": Vector2(0.5, 0.0), "r": 520.0, "c": &"FLESH_DARK", "a": 0.25},
		],
	},
	&"alembic": {  # Alembik – bordowy żar kotłów z dołu, gęsta mgła, ciemny łuk (zieleń tylko łaska – tu bez niej)
		"focus": Vector2(560, 290), "zoom": 1.7, "blur": 1.6, "darken": 0.24, "desat": 0.25,
		"tint": &"SCAB_DEEP", "tint_amt": 0.35, "vig": 0.85, "fog": 0.75, "rim": &"FLESH",
		"lights": [
			{"rel": Vector2(0.27, 0.42), "r": 520.0, "c": &"SCAB", "a": 0.45},
			{"rel": Vector2(0.75, 0.3), "r": 420.0, "c": &"FLESH_DARK", "a": 0.25},
			{"rel": Vector2(0.5, 1.05), "r": 680.0, "c": &"BLOOD", "a": 0.3},
		],
	},
	&"soon": {
		"focus": Vector2(910, 250), "zoom": 1.6, "blur": 1.6, "darken": 0.22, "desat": 0.4,
		"tint": &"VOID_DEEP", "tint_amt": 0.2, "vig": 0.85, "fog": 0.6, "rim": &"BONE_SHADE",
		"lights": [
			{"rel": Vector2(0.5, -0.05), "r": 560.0, "c": &"FLESH_DARK", "a": 0.35},
			{"rel": Vector2(0.12, 0.55), "r": 260.0, "c": &"SCAB", "a": 0.4},
		],
	},
}

@export var variant: StringName = &"workshop"

var _room: _Room
var _lights: _Lights
var _props: Control


static func make(p_variant: StringName) -> TabBackdrop:
	var b := TabBackdrop.new()
	b.variant = p_variant
	return b


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	clip_contents = true


func _ready() -> void:
	name = "Backdrop"
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var base := ColorRect.new()
	base.color = Pal.VOID
	base.mouse_filter = Control.MOUSE_FILTER_IGNORE
	base.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(base)
	_room = _Room.new(_cfg())
	_room.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_room)
	_lights = _Lights.new(self)
	_lights.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_lights)
	_props = Control.new()
	_props.name = "Props"
	_props.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_props.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_props)


func _cfg() -> Dictionary:
	return VARIANTS.get(variant, VARIANTS[&"workshop"])


## Warstwa przedmiotów pierwszego planu.
func props() -> Control:
	return _props


## Punkt ilustracji tła (px pliku `cellar_floor_v4`) → px lokalne kadru (po przybliżeniu i przesunięciu).
func tex_to_local(p: Vector2) -> Vector2:
	var src := _Room.src_rect(_cfg(), size)
	return (p - src.position) * (size.x / maxf(1.0, src.size.x))


## Linia posadzki w kadrze (px lokalne) – stopy przedmiotów stawiaj na niej albo niżej.
func floor_y() -> float:
	return tex_to_local(Vector2(0, ROOM_FLOOR_TEX_Y)).y


## Posadź przedmiot pierwszego planu w punkcie `at` (opis opcji w nagłówku). Zwraca Prop (pozycja ustalona).
func add_prop(item: Variant, at: Vector2, opts := {}) -> Prop:
	var o := opts.duplicate()
	if not o.has("rim_color"):
		o["rim_color"] = tok(_cfg().get("rim", &"BONE_SHADE"))
	var p := make_prop(item, o)
	var sz := p.custom_minimum_size
	match StringName(o.get("anchor", &"bottom")):
		&"top":
			p.position = (at - Vector2(sz.x * 0.5, 0)).round()
		&"center":
			p.position = (at - sz * 0.5).round()
		_:
			p.position = (at - Vector2(sz.x * 0.5, sz.y)).round()
	_props.add_child(p)
	return p


## Kolor tokenu palety po nazwie stałej `Pal` (np. &"SCAB") – warianty trzymają nazwy, nie wartości.
static func tok(token: Variant) -> Color:
	var m: Dictionary = (Pal.get_script() as Script).get_script_constant_map()
	var v: Variant = m.get(String(token), Pal.VOID)
	return v if v is Color else Pal.VOID


## Przedmiot w stylu pierwszego planu (bez pozycji) – do kontenerów albo własnego układu ekranu.
static func make_prop(item: Variant, opts := {}) -> Prop:
	return Prop.new(item, opts)


# --- tło -----------------------------------------------------------------------------------------------------------

## Kadr ilustracji Piwnicy z shaderem cofającym w głąb.
class _Room:
	extends Control

	var _cfg: Dictionary
	var _tex: Texture2D
	var _mat: ShaderMaterial

	func _init(cfg: Dictionary) -> void:
		_cfg = cfg
		name = "Room"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		_tex = UiAssets.texture(ROOM_ID)
		texture_filter = _filter(cfg)
		_mat = ShaderMaterial.new()
		_mat.shader = ROOM_SHADER
		_mat.set_shader_parameter(&"blur_px", float(cfg.get("blur", 1.5)))
		_mat.set_shader_parameter(&"darken", float(cfg.get("darken", 0.4)))
		_mat.set_shader_parameter(&"desat", float(cfg.get("desat", 0.2)))
		_mat.set_shader_parameter(&"tint_color", TabBackdrop.tok(cfg.get("tint", &"VOID_DEEP")))
		_mat.set_shader_parameter(&"tint_amount", float(cfg.get("tint_amt", 0.2)))
		_mat.set_shader_parameter(&"vignette_color", Pal.VOID_DEEP)
		_mat.set_shader_parameter(&"vignette_strength", float(cfg.get("vig", 0.8)))
		_mat.set_shader_parameter(&"fog_amount", float(cfg.get("fog", 0.55)))
		material = _mat
		resized.connect(func() -> void:
			_mat.set_shader_parameter(&"rect_size", size)
			queue_redraw())

	## Filtr wg manifestu (`filter` wpisu ROOM_ID); kadr jest przybliżony o ułamkowy `zoom` i rozmyty, więc
	## Nearest z manifestu (rysunek 1:1 w Piwnicy) zamienia się tu na liniowy – inaczej schodki pikseli w tle.
	static func _filter(cfg: Dictionary) -> CanvasItem.TextureFilter:
		var f := UiAssets.texture_filter(ROOM_ID)
		var z := float(cfg.get("zoom", 1.0))
		var nearest := f == CanvasItem.TEXTURE_FILTER_NEAREST or f == CanvasItem.TEXTURE_FILTER_PARENT_NODE
		if nearest and not is_equal_approx(z, roundf(z)):
			return CanvasItem.TEXTURE_FILTER_LINEAR
		return f

	## Wycinek pliku (px) dla kadru `view`: „cover” × zoom, wyśrodkowany na `focus`, w granicach pliku.
	static func src_rect(cfg: Dictionary, view: Vector2) -> Rect2:
		var ts := Vector2(UiAssets.texture(ROOM_ID).get_size())
		if view.x <= 0.0 or view.y <= 0.0 or ts.x <= 0.0:
			return Rect2(Vector2.ZERO, ts)
		var k := maxf(view.x / ts.x, view.y / ts.y) * float(cfg.get("zoom", 1.0))
		var src := view / k
		var org: Vector2 = Vector2(cfg.get("focus", ts * 0.5)) - src * 0.5
		org = org.clamp(Vector2.ZERO, (ts - src).max(Vector2.ZERO))
		return Rect2(org, src)

	func _draw() -> void:
		if _tex == null:
			return
		draw_texture_rect_region(_tex, Rect2(Vector2.ZERO, size), src_rect(_cfg, size))


## Plamy światła świec / lamp – addytywnie, skokowe migotanie; „Ogranicz ruch” – stałe.
class _Lights:
	extends Control

	var _bd: TabBackdrop
	var _glow: Texture2D
	var _t := 0.0
	var _step := 0

	func _init(bd: TabBackdrop) -> void:
		_bd = bd
		name = "Lights"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var m := CanvasItemMaterial.new()
		m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
		material = m
		_glow = TabBackdrop.soft_disc()
		resized.connect(queue_redraw)

	func _process(delta: float) -> void:
		if Settings.reduce_motion:
			return
		_t += delta
		var s := int(_t * FLICKER_FPS)
		if s != _step:
			_step = s
			queue_redraw()

	func _draw() -> void:
		for l: Dictionary in _bd._cfg().get("lights", []):
			var at: Vector2 = _bd.tex_to_local(l["tex"]) if l.has("tex") else Vector2(l["rel"]) * size
			var r := float(l.get("r", 200.0))
			var a := float(l.get("a", 0.4))
			if not Settings.reduce_motion:
				# skokowe migotanie: deterministyczne z numeru kroku i pozycji (bez Rng – czysto wizualne)
				var h := absf(sin(float(_step) * 12.9898 + at.x * 0.0781))
				a *= 0.86 + 0.14 * h
				r *= 0.97 + 0.03 * h
			var c := TabBackdrop.tok(l.get("c", &"BLOOD"))
			c.a = a
			draw_texture_rect(_glow, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), false, c)


## Miękka tarcza (biel → przezroczystość) – światła i cień kontaktowy; kolor przez modulate z Pal.
static var _disc: Texture2D


static func soft_disc() -> Texture2D:
	if _disc == null:
		var g := Gradient.new()
		g.set_color(0, Color.WHITE)
		g.set_color(1, Color(Color.WHITE, 0.0))
		g.add_point(0.45, Color(Color.WHITE, 0.45))
		var t := GradientTexture2D.new()
		t.gradient = g
		t.fill = GradientTexture2D.FILL_RADIAL
		t.fill_from = Vector2(0.5, 0.5)
		t.fill_to = Vector2(0.5, 0.0)
		t.width = 128
		t.height = 128
		_disc = t
	return _disc


# --- pierwszy plan ---------------------------------------------------------------------------------------------------

## Przedmiot pierwszego planu: cień kontaktowy (rysowany przez Prop pod dziećmi) + CanvasGroup z shaderem
## `prop_ink` (obrys, światło krawędzi, cień rzucony, kontrast) + sam przedmiot. Rozmiar = rozmiar przedmiotu.
class Prop:
	extends Control

	const MARGIN := 24.0

	var item: Control
	var group: CanvasGroup
	var _shadow := true
	var _pool := true
	var _shadow_w := 0.9
	var _mat: ShaderMaterial
	var _outline := 3.0
	var _rim_px := 3.0
	var _drop := Vector2(8, 8)

	func _init(p_item: Variant, opts: Dictionary) -> void:
		name = "Prop"
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		item = _as_control(p_item, opts)
		var sz := item.custom_minimum_size if item.custom_minimum_size != Vector2.ZERO else item.size
		item.position = Vector2.ZERO
		item.size = sz
		custom_minimum_size = sz
		size = sz
		if not bool(opts.get("mouse", false)):
			item.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_shadow = bool(opts.get("shadow", StringName(opts.get("anchor", &"bottom")) == &"bottom"))
		_pool = bool(opts.get("pool", _shadow))
		_shadow_w = float(opts.get("shadow_w", 0.9))
		_outline = float(opts.get("outline", 3.0))
		_rim_px = float(opts.get("rim_px", 4.0)) if bool(opts.get("rim", true)) else 0.0
		_drop = Vector2(opts.get("drop", Vector2(8, 8)))
		_mat = ShaderMaterial.new()
		_mat.shader = PROP_SHADER
		_mat.set_shader_parameter(&"outline_color", Color(opts.get("outline_color", Pal.VOID)))
		_mat.set_shader_parameter(&"rim_color", Color(opts.get("rim_color", Pal.BONE_SHADE)))
		_mat.set_shader_parameter(&"rim_alpha", float(opts.get("rim_alpha", 0.8)))
		var dc := Pal.INK
		dc.a = float(opts.get("drop_alpha", 0.55)) if _drop != Vector2.ZERO else 0.0
		_mat.set_shader_parameter(&"drop_color", dc)
		_mat.set_shader_parameter(&"lift", float(opts.get("lift", 0.12)))
		group = CanvasGroup.new()
		group.name = "Ink"
		group.fit_margin = MARGIN + maxf(_outline, maxf(absf(_drop.x), absf(_drop.y)))
		group.clear_margin = group.fit_margin
		group.material = _mat
		group.add_child(item)
		add_child(group)

	func _ready() -> void:
		_rescale()
		get_viewport().size_changed.connect(_rescale)

	## Grubości w px ekranu 1920×1080 → px okna (shader czyta bufor ekranu).
	func _rescale() -> void:
		var k := get_global_transform_with_canvas().get_scale().x
		_mat.set_shader_parameter(&"px_scale", 1.0)
		_mat.set_shader_parameter(&"outline_px", _outline * k)
		_mat.set_shader_parameter(&"rim_px", _rim_px * k)
		_mat.set_shader_parameter(&"drop_px", _drop * k)

	func _draw() -> void:
		var disc := TabBackdrop.soft_disc()
		var w := size.x * _shadow_w
		if _pool:
			# plama światła na posadzce – przedmiot „stoi na scenie”, odcięty od tła
			var pw := w * 1.9
			var ph := maxf(40.0, pw * 0.28)
			var pc := Pal.FLESH_DARK
			pc.a = 0.38
			draw_texture_rect(disc, Rect2(Vector2((size.x - pw) * 0.5, size.y - ph * 0.5), Vector2(pw, ph)), false, pc)
		if _shadow:
			var h := maxf(18.0, w * 0.22)
			var c := Pal.VOID_DEEP
			c.a = 1.0
			draw_texture_rect(disc, Rect2(Vector2((size.x - w) * 0.5, size.y - h * 0.55), Vector2(w, h)), false, c)

	static func _as_control(p_item: Variant, opts: Dictionary) -> Control:
		if p_item is Control:
			return p_item
		var r := TextureRect.new()
		r.mouse_filter = Control.MOUSE_FILTER_IGNORE
		r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		r.stretch_mode = TextureRect.STRETCH_SCALE
		var sz := Vector2.ZERO
		if p_item is Texture2D:
			r.texture = p_item
			UiAssets.linear(r)
			sz = Vector2((p_item as Texture2D).get_size())
		else:
			var id := StringName(p_item)
			UiAssets.set_sprite(r, id)
			sz = r.custom_minimum_size
		if opts.has("size"):
			sz = Vector2(opts["size"])
		elif opts.has("height") and sz.y > 0.0:
			sz = (sz * float(opts["height"]) / sz.y).round()
		r.flip_h = bool(opts.get("flip", false))
		r.custom_minimum_size = sz
		r.size = sz
		return r
