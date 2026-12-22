# LevelPaper – wspólne klocki druków i teczek ekranu wyboru poziomu: napis tuszem na papierze, ilustracja
# po `id`, pomniejszenie bez migotania (Lanczos, pamięć podręczna), prostokąty stanu. Tylko wygląd.
class_name LevelPaper
extends RefCounted

const TEX_M := 12.0  # margines grafik teczki i druku na cień (gen_level_orders.py)

static var _scaled: Dictionary = {}
static var _stamp: Image  # odcisk przycięty do ramki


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


## Kadr ilustracji `[środek x, środek y (ułamki obrazu), zbliżenie]` w proporcjach i rozmiarze `px`.
static func cropped(id: StringName, crop: Array, px: Vector2i) -> Texture2D:
	var key := "%s%s@%dx%d" % [id, crop, px.x, px.y]
	if _scaled.has(key):
		return _scaled[key]
	var img := UiAssets.texture(id, Vector2i(960, 540)).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	var src := Vector2(img.get_size())
	var part := Vector2(px) * minf(src.x / px.x, src.y / px.y) / maxf(1.0, float(crop[2]))
	var at := (Vector2(crop[0], crop[1]) * src - part * 0.5).clamp(Vector2.ZERO, src - part)
	img = img.get_region(Rect2i(at.round(), part.round()))
	img.resize(px.x, px.y, Image.INTERPOLATE_LANCZOS)
	_scaled[key] = ImageTexture.create_from_image(img)
	return _scaled[key]


## Odcisk `undevil_stamp` wpisany w `box` (proporcje samego odcisku – puste brzegi pliku są przycinane), obrócony.
static func stamp(box: Rect2, deg: float) -> TextureRect:
	if _stamp == null:
		_stamp = UiAssets.texture(&"undevil_stamp", Vector2i(480, 480)).get_image()
		if _stamp.is_compressed():
			_stamp.decompress()
		_stamp.convert(Image.FORMAT_RGBA8)
		var used := _stamp.get_used_rect()
		if used.has_area():
			_stamp = _stamp.get_region(used)
	var src := Vector2(_stamp.get_size())
	var px := (src * minf(box.size.x / src.x, box.size.y / src.y)).round()
	var key := "stamp@%dx%d" % [px.x, px.y]
	if not _scaled.has(key):
		var img := _stamp.duplicate() as Image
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


## Podkład (teczka / druk) z marginesem na cień: pole papieru zaczyna się w (0, 0) rodzica.
static func backing(id: StringName, px: Vector2) -> TextureRect:
	var m := Vector2(TEX_M, TEX_M)
	return art(UiAssets.texture(id, Vector2i(px + m * 2.0)), Rect2(-m, px + m * 2.0))


## Napis Silkscreen w polu `r` – bez cienia (tusz na papierze).
static func ink(text: String, px: int, col: Color, r: Rect2, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := UiBits.label(text, &"LabelPlaque", col)
	l.add_theme_font_size_override(&"font_size", px)
	l.uppercase = true
	return _plain(l, r, align)


## Zdanie Pixelify w polu `r` (zawijane, od góry).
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


## Obrys zaznaczenia z twardym cieniem `ink` (rysowany w sygnale `draw` węzła `ci`).
static func outline(ci: CanvasItem, r: Rect2, col: Color, w: float) -> void:
	ci.draw_rect(Rect2(r.position + Vector2(4, 4), r.size), Pal.INK, false, w)
	ci.draw_rect(r, col, false, w)


## Sama nazwa Kręgu z napisu `CIRCLE I · LIMBO` (bez numeru; nazwa bez kropki – cała).
static func circle_name(name_key: String) -> String:
	var parts := String(TranslationServer.translate(name_key)).split(" · ")
	return parts[parts.size() - 1]


## Warunek blokady {key, args} jako zdanie: tekst w `args` to klucz tłumaczenia, `n` – numer Kręgu (rzymski).
static func why(w: Dictionary) -> String:
	var fmt: Dictionary = (w.get("args", {}) as Dictionary).duplicate()
	for k: String in fmt:
		if fmt[k] is String:
			fmt[k] = String(TranslationServer.translate(fmt[k]))
		elif k == "n":
			fmt[k] = CharBits.to_roman(int(fmt[k]))
	return String(TranslationServer.translate(str(w.get("key", "")))).format(fmt)


## Dymek z warunkiem blokady (szerokość `w`) – ukryty, dopóki ktoś nie wskaże kłódki.
static func tip(text: String, w: float) -> Control:
	var l := ink(text, 16, Pal.BONE, Rect2(0, 0, w - 32, 0), HORIZONTAL_ALIGNMENT_CENTER)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = w - 32
	var m := MarginContainer.new()
	for side: String in ["left", "right", "top", "bottom"]:
		m.add_theme_constant_override("margin_" + side, 12)
	m.add_child(l)
	var p := PanelContainer.new()
	p.name = "Tip"
	p.theme_type_variation = &"PanelTooltip"
	p.custom_minimum_size.x = w
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	m.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.z_index = 5
	p.visible = false
	p.add_child(m)
	return p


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
