# FamilyRowJ4 (Piwnica J4 – lista BUILD, pakiet J4-P, 09.11.2026): wiersz rodziny Maszyn 312×175 + cień 6 (rama
# panelu 19.11.2026: lista w obszarze kart 320 px – dawniej 322).
# Wzorzec: Screens/cellar-j4/flow-02-cellar-build.webp (VERDICT / TRIAL / PENANCE) i states.webp
# (1 „BUILD OPEN · THREE FAMILIES”). Chrome UI: ink 4, ramka 3 (bone-shade; wybrany/najechany – blood), ink 2,
# wnętrze void; kadr ilustracji 94×95 (ink 2 + ramka panel 2) z Maszyną v3 rodziny (id z assets.json, filtr
# liniowy), nazwa Silkscreen 24 bone, podpis 16, opis Pixelify 18, `n BUILT` 16 i szewron ›.
# Klik → `open_build` (Warsztat z pauzą, podgląd pierwszej Maszyny rodziny z akcji `build_machine`).
# Wiersz tylko pokazuje dane podane przez rodzica.
class_name FamilyRowJ4
extends Control

signal pressed(family: StringName)

const ROW := Vector2(312, 175)
const SHADOW := 6
const ART := Rect2(14, 40, 94, 95)
const TEXT_X := 122

var family: StringName = &""
var _art: TextureRect
var _art_id: StringName = &""
var _name: Label
var _sub: Label
var _desc: Label
var _built: Label
var _hover := false
## Wybrana rodzina (ostatnio otwarta; domyślnie VERDICT – wzorzec): ramka blood jak przy najechaniu.
var selected := false:
	set(v):
		selected = v
		_sync()


func _init() -> void:
	custom_minimum_size = Vector2(ROW.x, ROW.y + SHADOW)  # cień z prawej rysowany poza kadrem
	size = custom_minimum_size
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_art = TextureRect.new()
	_art.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_art.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_art.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	_art.position = ART.position + Vector2(4, 4)
	_art.size = ART.size - Vector2(8, 8)
	add_child(_art)
	var col := UiBits.vbox(7)
	col.position = Vector2(TEXT_X, 34)
	col.size = Vector2(ROW.x - TEXT_X - 26, ROW.y - 60)
	add_child(col)
	_name = UiBits.label("", &"LabelTitle", Pal.BONE)
	_name.uppercase = true
	col.add_child(_name)
	_sub = UiBits.label("", &"LabelLabel", Pal.FLESH_DARK)
	_sub.uppercase = true
	col.add_child(_sub)
	_desc = UiBits.label("", &"LabelBody", Pal.BONE_SHADE)
	_desc.add_theme_font_size_override(&"font_size", 18)  # podpis 18 px (gęsty panel – tokens.json fonts_note)
	col.add_child(_desc)
	_built = UiBits.label("", &"LabelLabel", Pal.FLESH_DARK)
	_built.uppercase = true
	col.add_child(_built)
	mouse_entered.connect(func() -> void:
		_hover = true
		_sync())
	mouse_exited.connect(func() -> void:
		_hover = false
		_sync())


func _ready() -> void:
	EventBus.settings_changed.connect(func(_p: Dictionary) -> void: _apply_art())


## Rodzina, teksty (już przetłumaczone), id ilustracji i liczba zbudowanych.
func setup(fam: StringName, title: String, sub: String, desc: String, art_id: StringName, built: int) -> void:
	family = fam
	name = "Family_%s" % String(fam)
	_name.text = title
	_sub.text = sub
	_desc.text = desc
	_built.text = tr("UI_BUILT_FMT").format({"n": built})
	_art_id = art_id
	_apply_art()
	_sync()


func _apply_art() -> void:
	if _art_id == &"":
		return
	var aid := _art_id
	if UiAssets.is_pixel(aid):  # Maszyny v5/v6: pixel art w skali całkowitej w kadrze
		UiAssets.fit(_art, aid, ART.size - Vector2(8, 8))
		return
	_art.texture = UiAssets.texture(aid, Vector2i(86, 87))
	UiAssets.apply_filter(_art, aid)


func _sync() -> void:
	_sub.add_theme_color_override(&"font_color", Pal.BONE_SHADE if (_hover or selected) else Pal.FLESH_DARK)
	queue_redraw()


func _gui_input(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT and mb.pressed:
		accept_event()
		pressed.emit(family)


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, ROW)
	draw_rect(Rect2(Vector2(SHADOW, SHADOW), ROW), Pal.INK)
	draw_rect(r, Pal.INK)
	draw_rect(r.grow(-4), Pal.BLOOD if (_hover or selected) else Pal.BONE_SHADE)
	draw_rect(r.grow(-7), Pal.INK)
	draw_rect(r.grow(-9), Pal.VOID)
	draw_rect(ART, Pal.INK)
	draw_rect(ART.grow(-2), Pal.PANEL)
	draw_rect(ART.grow(-4), Pal.VOID_2)
	# szewron › przy prawej krawędzi (kwadraty 2×2)
	var cx := ROW.x - 24.0
	var cy := roundf(ROW.y / 2.0) - 1
	for k in 4:
		draw_rect(Rect2(cx + k * 2 - 6, cy - 6 + k * 2, 2, 2), Pal.FLESH_DARK)
		draw_rect(Rect2(cx + k * 2 - 6, cy + 6 - k * 2, 2, 2), Pal.FLESH_DARK)
