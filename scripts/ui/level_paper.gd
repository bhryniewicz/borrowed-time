# LevelPaper – wspólne klocki druków firmy: napis tuszem na papierze, ilustracja
# po `id`, pomniejszenie bez migotania (Lanczos, pamięć podręczna), prostokąty stanu. Tylko wygląd.
class_name LevelPaper
extends RefCounted

const PATH_NAME_FMT := "UI_FLOOR_NAME_%s_%d"  # własne nazwy pięter ścieżki (floor_name)

static var _scaled: Dictionary = {}
static var _stamps: Dictionary = {}  # id → odcisk (Image) przycięty do ramki


## Grafika manifestu pomniejszona do `px` – liczona raz; podmiana pliku (np. docelowe logo) działa bez zmian w kodzie.
static func scaled(id: StringName, px: Vector2i) -> Texture2D:
	var key := "%s@%dx%d" % [id, px.x, px.y]
	if _scaled.has(key):
		return _scaled[key]
	var src := UiAssets.texture(id, px)
	var img := src.get_image()
	var out: Texture2D = src
	if img != null and not img.is_empty():
		if img.is_compressed():
			img.decompress()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(px.x, px.y, Image.INTERPOLATE_LANCZOS)
		out = ImageTexture.create_from_image(img)
	_scaled[key] = out
	return out


## Odcisk (`id`, domyślnie znak firmy) wpisany w `box`, obrócony; proporcje samego odcisku – puste brzegi pliku są
## przycinane.
static func stamp(box: Rect2, deg: float, id := &"undevil_stamp") -> TextureRect:
	if not _stamps.has(id):
		var full := UiAssets.texture(id, Vector2i(480, 480)).get_image()
		if full.is_compressed():
			full.decompress()
		full.convert(Image.FORMAT_RGBA8)
		var used := full.get_used_rect()
		_stamps[id] = full.get_region(used) if used.has_area() else full
	var print_img: Image = _stamps[id]
	var src := Vector2(print_img.get_size())
	var px := (src * minf(box.size.x / src.x, box.size.y / src.y)).round()
	var key := "stamp:%s@%dx%d" % [id, px.x, px.y]
	if not _scaled.has(key):
		var img := print_img.duplicate() as Image
		img.resize(int(px.x), int(px.y), Image.INTERPOLATE_LANCZOS)
		_scaled[key] = ImageTexture.create_from_image(img)
	var t := art(_scaled[key], Rect2((box.get_center() - px * 0.5).round(), px))
	t.pivot_offset = px * 0.5
	t.rotation_degrees = deg
	return t


## Przyciemnienie papieru (`modulate`): 0 – pełne światło, 1 – `void`.
static func shade(dim: float) -> Color:
	return Color.WHITE.lerp(Pal.VOID, dim)


static func art(tex: Texture2D, r: Rect2) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_SCALE
	t.position = r.position
	t.size = r.size
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


## Napis BT Elite w polu `r` – bez cienia (tusz na papierze).
static func ink(text: String, px: int, col: Color, r: Rect2, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := UiBits.label(text, &"LabelPlaque", col)
	l.add_theme_font_size_override(&"font_size", px)
	l.uppercase = true
	return _plain(l, r, align)


## Zdanie BT Elite w polu `r` (zawijane, od góry).
static func body(text: String, col: Color, r: Rect2) -> Label:
	var l := UiBits.label(text, &"LabelBody", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	return _plain(l, r, HORIZONTAL_ALIGNMENT_LEFT)


static func _plain(l: Label, r: Rect2, align: HorizontalAlignment) -> Label:
	l.add_theme_constant_override(&"shadow_offset_x", 0)
	l.add_theme_constant_override(&"shadow_offset_y", 0)
	l.add_theme_color_override(&"font_shadow_color", Color(Pal.INK, 0.0))
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.position = r.position
	l.size = r.size
	return l


static func rect(r: Rect2, col: Color) -> ColorRect:
	var c := ColorRect.new()
	c.color = col
	c.position = r.position
	c.size = r.size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return c


## Sama nazwa Kręgu z napisu `CIRCLE I · LIMBO` (bez numeru; nazwa bez kropki – cała).
static func circle_name(name_key: String) -> String:
	var parts := String(TranslationServer.translate(name_key)).split(" · ")
	return parts[parts.size() - 1]


## Nazwa piętra `depth` dla gracza. Ścieżka pięter z własnymi nazwami (NIMB: UI_FLOOR_NAME_NIMBUS_<n>, n = które
## piętro pod piętrem base; głębiej niż lista = ostatnia) pokazuje je zamiast zwykłych. Tylko napis: salę i układ
## piętra dalej wybiera klucz `name_key` (FloorMoves.name_key).
static func floor_name(depth: int, name_key := "") -> String:
	var path := Run.phase.paths.current() if Run.phase != null else ""
	var n := depth - PhaseSystem.Depth.base()
	while path != "" and n > 0:
		var own := PATH_NAME_FMT % [path.to_upper(), n]
		var said := String(TranslationServer.translate(own))
		if said != own:
			return said
		n -= 1
	return circle_name(PhaseSystem.Moves.name_key(depth) if name_key == "" else name_key)


## Warunek blokady {key, args} jako zdanie: tekst w `args` to klucz tłumaczenia, `n` – numer Kręgu (rzymski).
static func why(w: Dictionary) -> String:
	var fmt: Dictionary = (w.get("args", {}) as Dictionary).duplicate()
	for k: String in fmt:
		if fmt[k] is String:
			fmt[k] = String(TranslationServer.translate(fmt[k]))
		elif k == "n":
			fmt[k] = CharBits.to_roman(int(fmt[k]))
	return String(TranslationServer.translate(str(w.get("key", "")))).format(fmt)


## Krótkie szarpnięcie w bok (odmowa: kłódka trzyma); „Ogranicz ruch” – bez ruchu.
static func jolt(c: Control) -> void:
	AudioHub.play("ui_error")
	if Settings.reduce_motion or c.has_meta(&"jolt"):
		return
	c.set_meta(&"jolt", true)
	var x := c.position.x
	var tw := c.create_tween()
	for d: float in [-8.0, 7.0, -5.0, 3.0, 0.0]:
		tw.tween_property(c, "position:x", x + d, 0.04)
	tw.tween_callback(c.remove_meta.bind(&"jolt"))
