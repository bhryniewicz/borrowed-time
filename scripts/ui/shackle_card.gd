# ShackleCard (M9, L4; wzór Karty Losu, kamień §8: „ramka `blood`”): karta Kajdan 240×344 – v3: płaska karta
# (`void-2`, krawędź 4 px `blood`, twardy cień 6 px `ink`; zamiast bitmapy `shackle_card_frame`).
# Okno ilustracji 216×144 (12, 12): kafel v3 Kajdan 144×144 na środku (`icon_shackle_<id>`,
# filtr liniowy). Pod oknem: nazwa (hd-label
# `bone`, wielkie), plakietka tagu (krawędź w kolorze tagu) + `YOUR STYLE` / `ANY STYLE`, efekt liczbami
# (Pixelify 22 `bone-shade`, F9 – demon nie kłamie w liczbach), plakietka `YOUR STYLE` / `ANY STYLE`
# u góry okna ilustracji. Dane: słownik Kajdan z oferty (id, name_key, desc_key, desc_args, icon, tag, style).
class_name ShackleCard
extends TextureRect

const CARD := Vector2(240, 344)
const ART_AT := Vector2(12, 12)
const ART := Vector2(216, 144)
const TEXT_AT := Vector2(16, 168)
const TEXT_W := 208
const BORDER := 4
const SHADOW := 6

var data: Dictionary = {}


func _init(d: Dictionary = {}) -> void:
	data = d
	expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stretch_mode = TextureRect.STRETCH_SCALE
	custom_minimum_size = CARD
	size = CARD
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func _ready() -> void:
	_build()


func _notification(what: int) -> void:
	if what == NOTIFICATION_TRANSLATION_CHANGED and is_node_ready():
		_build()


## Plakietka na środku szerokości karty, na wysokości `y` (kotwice – bez czekania na rozmiar).
func _pin_center(c: Control, y: float) -> void:
	add_child(c)
	c.anchor_left = 0.5
	c.anchor_right = 0.5
	c.grow_horizontal = Control.GROW_DIRECTION_BOTH
	c.offset_top = y
	c.offset_left = 0
	c.offset_right = 0


func _build() -> void:
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_frame(Pal.BLOOD)
	var px := float(ShackleBits.CARD_PX)
	var ic := UiAssets.boxed(ShackleBits.icon_id(data), Vector2(px, px))
	ic.position = Vector2(floorf(ART_AT.x + (ART.x - px) * 0.5), ART_AT.y)
	add_child(ic)
	var t := UiBits.vbox(10)
	t.position = TEXT_AT
	t.custom_minimum_size = Vector2(TEXT_W, 0)
	t.size = Vector2(TEXT_W, 0)
	var name_l := UiBits.label(ShackleBits.shackle_name(data), &"LabelLabel", Pal.BONE)
	name_l.uppercase = true
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	name_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	name_l.custom_minimum_size = Vector2(TEXT_W, 0)
	t.add_child(name_l)
	var tag := str(data.get("tag", "default"))
	var tag_box := SchemBits.box(Pal.VOID, 2, Vector4(6, 2, 6, 2), ShackleBits.tag_color(tag))
	tag_box.add_child(UiBits.label(ShackleBits.tag_name(tag), &"LabelLabel", Pal.BONE_SHADE))
	_pin_center(tag_box, ART_AT.y + ART.y - 34)
	if data.has("style"):  # skąd karta: styl gracza / pula ogólna – plakietka u góry okna ilustracji
		var st := SchemBits.box(Pal.SCAB if bool(data["style"]) else Pal.PANEL, 2, Vector4(8, 2, 8, 2), Pal.INK)
		st.add_child(UiBits.label(tr("UI_SHACKLE_YOUR_STYLE") if bool(data["style"]) else tr("UI_SHACKLE_ANY_STYLE"),
			&"LabelLabel", Pal.BONE))
		_pin_center(st, ART_AT.y + 8)
	var desc := UiBits.label(ShackleBits.shackle_desc(data), &"LabelBody", Pal.BONE_SHADE)
	desc.autowrap_mode = TextServer.AUTOWRAP_WORD
	desc.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	desc.custom_minimum_size = Vector2(TEXT_W, 0)  # opis może zająć dół karty (do 5 wierszy)
	t.add_child(desc)
	add_child(t)
	tooltip_text = ShackleBits.tooltip(data)


## Karta v3: cień `ink` (osobny prostokąt – StyleBoxFlat rozmywa cień), tło `void-2` z krawędzią w kolorze `c`.
func _frame(c: Color) -> void:
	var sh := ColorRect.new()
	sh.color = Pal.INK
	sh.position = Vector2(SHADOW, SHADOW)
	sh.size = CARD
	sh.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(sh)
	var p := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Pal.VOID_2
	sb.set_border_width_all(BORDER)
	sb.border_color = c
	p.add_theme_stylebox_override(&"panel", sb)
	p.size = CARD
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(p)
