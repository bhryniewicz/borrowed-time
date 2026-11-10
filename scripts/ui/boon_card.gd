# BoonCard (system: Postacie › CharacterMod; bundle.css .bt-chmod): karta plusa (`boon`) albo minusa (`bane`)
# postaci – pole ikony 72×72 (v3 192×192 → 66×66, G3; Q-205) ze znakiem w rogu (plus `bone` „+”, minus `scab` „−”),
# rodzaj `BOON` / `BANE` (16 flesh) i efekt z liczbami z danych (`boon_key` + `boon_args`, hd-body bone-shade).
# Bez efektu (Skazaniec): „=” i `NONE` + zdanie bazowe. Ramka jak w systemie (void, ink 4, panel 3) dla obu.
class_name BoonCard
extends PanelContainer

@export_enum("boon", "bane") var kind := "boon"
@export var icon_id: StringName = &""
@export var text := ""

const ART_BOX := Vector2(66, 66)
## E4 (v3 1:1): pole ikony 88 (ilustracja 80) i pasek akcentu z lewej (plus `grace`, minus `blood`) jak na wzorcu
const BIG_BOX := Vector2(80, 80)
const STRIPE := 5

## true = wygląd E4 (pole 88 + pasek akcentu); stare ekrany zostają przy 72.
var big := false


static func make(p_kind: String, p_icon: StringName, p_text: String, p_big := false) -> BoonCard:
	var c := BoonCard.new()
	c.big = p_big
	c.kind = p_kind
	c.icon_id = p_icon
	c.text = p_text
	return c


func _ready() -> void:
	theme_type_variation = &"PanelCharMod"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var boon := kind != "bane"
	var none := text == ""
	var row := UiBits.hbox(14)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	add_child(row)
	var cell := 88 if big else 72
	var sgn := 30
	if big:
		var lead := Control.new()
		lead.custom_minimum_size = Vector2(STRIPE + 4, 0)
		lead.mouse_filter = Control.MOUSE_FILTER_IGNORE
		row.add_child(lead)
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(cell + 10, cell + 10)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var ic := UiBits.panel(&"PanelSlotDark")
	ic.size = Vector2(cell, cell)
	ic.custom_minimum_size = Vector2(cell, cell)
	slot.add_child(ic)
	if none:
		var eq := UiBits.label("=", &"LabelPlaque", Pal.FLESH)
		eq.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ic.add_child(eq)
	else:
		# `_reduced` przy krwi ograniczonej (Q-212); v3 192×192 dopasowana do pola 66×66 (stary 24×24 – ×2)
		var art := CharBits.art(UiAssets.blood_variant(icon_id), BIG_BOX if big else ART_BOX, big)
		art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.add_child(art)
		var sg := UiBits.panel(&"PanelBoxBone" if boon else &"PanelBoxScab")
		sg.position = Vector2(cell - 20, cell - 20)
		sg.size = Vector2(sgn, sgn)
		sg.custom_minimum_size = Vector2(sgn, sgn)
		var sl := UiBits.label("+" if boon else "-", &"LabelTitle", Pal.VOID if boon else Pal.BONE)
		sl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		sg.add_child(sl)
		slot.add_child(sg)
	row.add_child(slot)
	var col := UiBits.vbox(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	col.add_child(UiBits.label(tr("UI_BOON" if boon else "UI_BANE"), &"LabelLabel", Pal.FLESH))
	if none:
		col.add_child(UiBits.label(tr("UI_NONE"), &"LabelTitle", Pal.BONE))
	var body := UiBits.label(text if not none else tr("UI_BOON_NONE_DESC" if boon else "UI_BANE_NONE_DESC"),
		&"LabelBody", Pal.BONE if not none else Pal.BONE_SHADE)
	body.autowrap_mode = TextServer.AUTOWRAP_WORD
	body.custom_minimum_size = Vector2(120, 0)
	col.add_child(body)
	row.add_child(col)


func _draw() -> void:
	if big:  # pasek akcentu wewnątrz ramki (krawędź tekstury PanelCharMod 6–7 px)
		draw_rect(Rect2(6, 6, STRIPE, size.y - 12), Pal.GRACE if kind != "bane" else Pal.BLOOD)
