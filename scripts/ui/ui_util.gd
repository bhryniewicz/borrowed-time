# Wspolne pomocniki UI (bez stanu gry): format czasu, ramki w kolorach Pal, sylwetki sprite'ow.
# Tylko kolory z Pal; bez antyaliasingu.
class_name UiUtil
extends RefCounted

const SILK := preload("res://assets/fonts/silkscreen.tres")
## Tekst ciagly: Pixelify Sans 11 px (rozmiar natywny: 1 piksel fontu = 1 px gry) + spacja +2 px –
## od P-031 ustawione globalnie w Theme (default_font = pixelify_body.tres, default_font_size = 11).


## 75.2 -> "1:16" (ceil, jak HUD). Do kosztow i nagrod w sekundach piasku.
static func format_time(seconds: float) -> String:
	var total := int(ceil(maxf(seconds, 0.0)))
	return "%d:%02d" % [floori(total / 60.0), total % 60]


## StyleBoxFlat w kolorach palety (bez AA, bez zaokraglen).
static func box(bg: Color, border: Color = Pal.VOID, border_width: int = 1, margin: int = 0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_width)
	sb.set_content_margin_all(margin)
	sb.anti_aliasing = false
	return sb


## Sama ramka (przezroczyste wnetrze).
static func frame(border: Color, border_width: int = 1) -> StyleBoxFlat:
	var sb := box(Color(0, 0, 0, 0), border, border_width)
	sb.draw_center = false
	return sb


## Label Silkscreen 8 (etykieta) w danym kolorze.
static func caption(text: String, color: Color = Pal.SAND) -> Label:
	var l := Label.new()
	l.theme_type_variation = &"Caption"
	l.text = text
	l.add_theme_color_override(&"font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Label Pixelify 11 (tekst ciagly, font i rozmiar z Theme) w danym kolorze.
static func body(text: String, color: Color = Pal.SAND) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_color_override(&"font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Tekst ciagly w ciasnym bloku (opisy kart): jak body(), interlinia -1 px.
static func body_native(text: String, color: Color = Pal.SAND) -> Label:
	var l := body(text, color)
	use_native_body(l)
	return l


static func use_native_body(l: Label) -> void:
	l.add_theme_constant_override(&"line_spacing", -1)


## TextureRect sprite'a w calkowitej skali (filtr Nearest z projektu).
static func sprite(tex: Texture2D, scale: int = 1) -> TextureRect:
	var r := TextureRect.new()
	r.texture = tex
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.stretch_mode = TextureRect.STRETCH_SCALE
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if tex != null:
		r.custom_minimum_size = tex.get_size() * scale
		r.size = tex.get_size() * scale
	return r


## Sylwetka sprite'a w 2 kolorach palety (placeholder blueprintu na ekranie Budowy):
## piksele VOID (kontur, linie) -> line, pozostale nieprzezroczyste -> color, przezroczyste zostaja.
static func silhouette(tex: Texture2D, color: Color, line: Color = Pal.ASH) -> Texture2D:
	if tex == null:
		return null
	var img := tex.get_image()
	if img == null:
		return null
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	for y in img.get_height():
		for x in img.get_width():
			var c := img.get_pixel(x, y)
			if c.a > 0.5:
				img.set_pixel(x, y, line if c.is_equal_approx(Pal.VOID) else color)
			else:
				img.set_pixel(x, y, Color(0, 0, 0, 0))
	return ImageTexture.create_from_image(img)


## Tabliczka grzechu (STYL §7, plansza 03/08): Silkscreen 8, ramka 1 px. Zwykla: VOID-2 + ramka ASH-LIGHT,
## tekst BONE. SIN MATCH: tlo BLOOD + obrys ALARM, tekst BONE. Pusty tekst -> null (ofiara bez grzechu).
static func sin_plate(text: String, matched: bool = false) -> PanelContainer:
	if text.is_empty():
		return null
	var p := PanelContainer.new()
	p.name = "SinPlate"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := box(Pal.BLOOD if matched else Pal.VOID_2, Pal.ALARM if matched else Pal.ASH_LIGHT, 1)
	sb.content_margin_left = 3
	sb.content_margin_right = 2
	sb.content_margin_top = 0
	sb.content_margin_bottom = 0
	p.add_theme_stylebox_override(&"panel", sb)
	var l := caption(text, Pal.BONE)
	l.add_theme_constant_override(&"line_spacing", 0)
	p.add_child(l)
	return p


## Nazwa grzechu ofiary do tabliczki: tr(VictimSystem.sin_def(v).name_key) albo "" (D-016: zawsze widoczna).
static func sin_name(victim: Dictionary) -> String:
	if victim.is_empty():
		return ""
	var s := VictimSystem.sin_def(victim)
	return TranslationServer.translate(s.name_key) if s != null else ""


## Szerokosc napisu Silkscreen 8 w px (do mieszczenia tabliczek w waskich slotach).
static func caption_width(text: String) -> int:
	return int(SILK.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, 8).x)
