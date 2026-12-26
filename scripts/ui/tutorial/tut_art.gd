# Klocki samouczka (26.12.2026): grafiki `tut_*` z manifestu (prostokąty pól z wpisu), zmniejszone portrety, dymek
# 9-patch. Ilustracje z filtrem liniowym, 1:1. Tylko wygląd.
extends RefCounted

const FACE := "tut_hr_%s"
const TALK := &"tut_hr_talk"
const TALK_FRAMES := 4
const HEAD_X := 344  # środek głowy w pliku portretu

const LINE_GAP := 3

static var _faces := {}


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


## Portret miny `name` (klatka `i` taśmy mówienia, gdy ≥ 0) pomniejszony do `px`; `head` – sama postać, w proporcjach
## `px`.
static func face(name: String, px: Vector2i, i := -1, head := false) -> Texture2D:
	var key := "%s|%d|%s|%s" % [name, i, px, head]
	if _faces.has(key):
		return _faces[key]
	var id := TALK if i >= 0 else StringName(FACE % name)
	var img := UiAssets.texture(id, Vector2i(640, 480)).get_image()
	if img.is_compressed():
		img.decompress()
	img.convert(Image.FORMAT_RGBA8)
	if i >= 0:
		var w := img.get_width() / TALK_FRAMES
		img = img.get_region(Rect2i(w * i, 0, w, img.get_height()))
	if head:
		var hw := mini(img.get_width(), roundi(float(img.get_height()) * px.x / px.y))
		img = img.get_region(Rect2i(clampi(int(HEAD_X - hw * 0.5), 0, img.get_width() - hw), 0, hw, img.get_height()))
	if img.get_size() != px:
		img.resize(px.x, px.y, Image.INTERPOLATE_LANCZOS)
	_faces[key] = ImageTexture.create_from_image(img)
	return _faces[key]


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
