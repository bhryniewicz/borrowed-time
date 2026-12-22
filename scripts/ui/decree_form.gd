# DecreeForm – jeden druk ROZPORZĄDZENIA (dawna karta Kajdan; autor 23.12.2026: „nie kajdany, tylko rozporządzenia, że
# przesadzamy z naszą pracą”). Ten sam papier i ruch co druk losu Ocalonego (SurvivorForm): pasek UNDEVIL INC. /
# ROZPORZĄDZENIE 13-n, nazwa, zdjęcie, skutek liczbami, PRZYJĘTO DO WIADOMOŚCI i pole na pieczątkę.
# Zdjęcie = wycinek ikony z danych (ShackleDef.icon, bez jej czerwonej ramki) pod odbitką `form_photo_decree_frame`.
# Opcja: {key, no, name, desc, icon, enabled, why, why_text}.
class_name DecreeForm
extends SurvivorForm

const FIELD_SIZE := Vector2(196, 124)  # pole pieczątki (art/v3/gen_decree_forms.py: DecreeForm.FIELD)
const PHOTO_EDGE := 7.0
## Okno zdjęcia w ikonie (ułamek boku): bez ramki kafla, na wysokość obiektu.
const ICON_CUT := Rect2(0.07, 0.14, 0.86, 0.715)
const DESC_ROW := PHOTO_ROWS  # skutek zaraz pod zdjęciem (bez małego tytułu)


func _init(option: Dictionary = {}) -> void:
	super(option)
	_foot = UiAssets.texture(&"form_decree_foot", Vector2i(430, 160))
	_resize()


func _build(no: int) -> void:
	set_head(tr("UI_DECREE_NO_FMT").format({"n": no}), str(opt.get("name", "")))
	var at := Vector2(_photo_x(PHOTO.x), row_y(0) + 8.0)
	var tex := UiAssets.texture(StringName(str(opt.get("icon", ""))), Vector2i(96, 96))
	var cut := AtlasTexture.new()
	cut.atlas = tex
	cut.region = Rect2(ICON_CUT.position * tex.get_size(), ICON_CUT.size * tex.get_size())
	var pic := TextureRect.new()
	pic.name = "Picture"
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.texture = cut
	pic.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
	pic.position = at + Vector2.ONE * PHOTO_EDGE
	pic.size = PHOTO - Vector2.ONE * PHOTO_EDGE * 2.0
	_sheet.add_child(pic)
	var frame := UiAssets.boxed(&"form_photo_decree_frame", PHOTO)
	frame.position = at
	frame.size = PHOTO
	_sheet.add_child(frame)
	_desc = _wrapped(str(opt.get("desc", "")), &"LabelBody", Pal.SCAB_DEEP,
		Rect2(TEXT_X, row_y(DESC_ROW), text_w(), ROW * 3))


func lay_out(desc_n: int) -> void:
	rows = DESC_ROW + desc_n
	_desc.size.y = ROW * float(desc_n)
	var r := seal_rect()
	var ack := _wrapped(tr("UI_DECREE_ACK"), &"LabelLabel", Pal.SCAB,
		Rect2(TEXT_X, r.position.y, r.position.x - TEXT_X - 4.0, r.size.y))
	ack.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_ghost = LevelPaper.stamp(r.grow_individual(-STAMP_PAD.x, -STAMP_PAD.y, -STAMP_PAD.x, -STAMP_PAD.y), STAMP_DEG)
	_ghost.name = "Stamp"
	_sheet.add_child(_ghost)
	if not available():
		_why_plate()
	_clip.size = size + SHADOW
	_apply()


func seal_rect() -> Rect2:
	return Rect2(Vector2(size.x - PRINT_R - FIELD_SIZE.x, foot_y() + 20.0), FIELD_SIZE)


## Tekst łamany na linijkach druku (co ROW px).
func _wrapped(s: String, variation: StringName, col: Color, r: Rect2) -> Label:
	var l := text(s, variation, col, r)
	l.clip_text = false
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var f := l.get_theme_font(&"font")
	if f != null:
		l.add_theme_constant_override(&"line_spacing",
			int(ROW - f.get_height(l.get_theme_font_size(&"font_size"))))
	l.size = r.size
	return l
