# Klocki samouczka (26.12.2026): grafiki `tut_*` z manifestu (prostokąty pól z wpisu), zmniejszone portrety, dymek
# 9-patch. Ilustracje z filtrem liniowym, 1:1. Tylko wygląd.
extends RefCounted

const LINE_GAP := 3

static var _shots := {}


## Pole z wpisu manifestu (`rects`).
static func field(id: StringName, key: String) -> Rect2:
	return rect(UiAssets.entry(id)["rects"][key])


static func rect(a: Array) -> Rect2:
	return Rect2(float(a[0]), float(a[1]), float(a[2]), float(a[3]))


static func vec(a: Array) -> Vector2:
	return Vector2(float(a[0]), float(a[1]))


## Rozmiar jednej klatki z wpisu.
static func frame_px(id: StringName) -> Vector2:
	return vec(UiAssets.entry(id)["size"])


static func pic(id: StringName, at: Vector2) -> TextureRect:
	var t := UiAssets.texture(id)
	return LevelPaper.art(t, Rect2(at, t.get_size()))


## Klatka taśmy ułożonej w poziomie.
static func cell(id: StringName, i: int) -> AtlasTexture:
	var e := UiAssets.entry(id)
	var px := Vector2(float(e["size"][0]), float(e["size"][1]))
	var a := AtlasTexture.new()
	a.atlas = UiAssets.texture(id)
	a.region = Rect2(Vector2(px.x * i, 0), px)
	return a


## Klatka `i` taśmy pomniejszona do `px` (raz, potem z pamięci); `alone` – osobna tekstura także
## w pełnym rozmiarze (maska liczy UV całego obrazka).
static func shot(id: StringName, i: int, px: Vector2i, alone := false) -> Texture2D:
	var cut := cell(id, i)
	if Vector2i(cut.region.size) == px and not alone:
		return cut
	var key := "%s|%d|%s" % [id, i, px]
	if not _shots.has(key):
		var img := cut.atlas.get_image()
		if img.is_compressed():
			img.decompress()
		img = img.get_region(Rect2i(cut.region))
		if img.get_size() != px:
			img.resize(px.x, px.y, Image.INTERPOLATE_LANCZOS)
		_shots[key] = ImageTexture.create_from_image(img)
	return _shots[key]


## Tło dymka; rozmiar ustawia dymek.
static func bubble(id: StringName) -> NinePatchRect:
	var m: Dictionary = UiAssets.entry(id)["patch_margin"]
	var n := NinePatchRect.new()
	n.texture = UiAssets.texture(id)
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.patch_margin_left = int(m["left"])
	n.patch_margin_top = int(m["top"])
	n.patch_margin_right = int(m["right"])
	n.patch_margin_bottom = int(m["bottom"])
	return n


## Napis krojem druków (jedna linia albo zawijany).
static func typed(text: String, px: int, col: Color, r: Rect2, bold := false, wrap := false) -> Label:
	var l := LevelPaper.body(text, col, r) if wrap else LevelPaper.ink(text, px, col, r)
	l.uppercase = false
	DocFont.apply(l, px, bold)
	l.add_theme_constant_override(&"line_spacing", LINE_GAP)
	return l


## Rozmiar kroju, przy którym `text` mieści się w `w` px.
static func fit(font: Font, text: String, px: int, w: float, least := 12) -> int:
	while px > least and font.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > w:
		px -= 1
	return px


## Tytuł okna rozmowy krojem sztandarów (Grenze Gotisch), w pionie na środku.
static func title(text: String, px: int, r: Rect2) -> Label:
	var l := MenuBits.gothic(text, px, Pal.BONE)
	l.add_theme_constant_override(&"outline_size", 0)
	l.uppercase = false
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	l.clip_text = true
	var h := ScreenBanner.title_font().get_height(px)  # wyższy od pola wychodzi po równo w górę i w dół
	l.position = r.position - Vector2(0, roundf(maxf(0.0, h - r.size.y) * 0.5))
	l.size = Vector2(r.size.x, maxf(h, r.size.y))
	return l
