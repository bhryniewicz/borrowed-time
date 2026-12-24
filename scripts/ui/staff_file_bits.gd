# StaffFileBits – klocki druków firmy (Kurs udziałów, menu): etykiety pismem maszynowym, papier z cieniem, pasek.
class_name StaffFileBits
extends RefCounted

const SHADOW_A := 0.6  # cień jak pod drukami poziomów
const BODY_WEIGHT := 0.32  # opisy odbite mocniej niż w DocFont – czytelne z daleka

static var _body_font: FontVariation


static func silk(text: String, px: int, col: Color) -> Label:
	var l := UiBits.label(text, &"LabelPlaque", col)
	l.add_theme_font_size_override(&"font_size", px)
	l.uppercase = true
	return l


## Pismo maszynowe druków firmy (DocFont); `bold` – nazwy i liczby.
static func typed(text: String, px: int, col: Color, bold := false) -> Label:
	var l := UiBits.label(text, &"LabelBody", col)
	typeset(l, px, bold)
	return l


## Krój i rozmiar etykiety: `bold` – tytuły i liczby, inaczej opis.
static func typeset(l: Label, px: int, bold := false) -> void:
	DocFont.apply(l, px, bold)
	if not bold:
		l.add_theme_font_override(&"font", body_font())


static func body_font() -> Font:
	if _body_font == null:
		_body_font = DocFont.REGULAR.duplicate() as FontVariation
		_body_font.variation_embolden = BODY_WEIGHT
	return _body_font


## Napis w polu druku, wyśrodkowany w pionie.
static func put(parent: Control, l: Label, r: Rect2, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	l.position = r.position
	l.size = r.size
	l.horizontal_alignment = align
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(l)
	return l


## Papier druku: ilustracja `id` z miękkim cieniem jak pod innymi drukami firmy.
static func paper(id: StringName, px: Vector2, shadow := true) -> Control:
	var c := Control.new()
	c.name = "Paper"
	c.size = px
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	c.draw.connect(func() -> void:
		var tex := UiAssets.texture(id, Vector2i(px))
		if shadow:
			c.draw_texture_rect(tex, Rect2(WorkForm.SHADOW, px), false, Color(Pal.VOID, SHADOW_A))
		c.draw_texture_rect(tex, Rect2(Vector2.ZERO, px), false))
	return c


## Bordowy pasek druku o szerokości `w`: firma po lewej (od `x`), symbol dokumentu po prawej.
static func band(parent: Control, w: float, form_no: String, x := WorkForm.TEXT_X) -> void:
	var r := Rect2(x, 23, w - x - WorkForm.TEXT_PAD_R, 24)
	put(parent, silk(TranslationServer.translate("UI_FORM_COMPANY"), 16, Pal.BONE), r)
	put(parent, silk(form_no, 16, Pal.BONE), r, HORIZONTAL_ALIGNMENT_RIGHT).name = "FormNo"
