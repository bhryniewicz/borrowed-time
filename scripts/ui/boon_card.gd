# BoonCard (system: Postacie › CharacterMod; bundle.css .bt-chmod): karta plusa (`boon`) albo minusa (`bane`)
# postaci – pole ikony 72×72 (ikona 24×24 ×2, Q-205) ze znakiem w rogu (plus `bone` „+”, minus `scab` „−”),
# rodzaj `BOON` / `BANE` (16 flesh) i efekt z liczbami z danych (`boon_key` + `boon_args`, hd-body bone-shade).
# Bez efektu (Skazaniec): „=” i `NONE` + zdanie bazowe. Ramka jak w systemie (void, ink 4, panel 3) dla obu.
class_name BoonCard
extends PanelContainer

@export_enum("boon", "bane") var kind := "boon"
@export var icon_id: StringName = &""
@export var text := ""


static func make(p_kind: String, p_icon: StringName, p_text: String) -> BoonCard:
	var c := BoonCard.new()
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
	var slot := Control.new()
	slot.custom_minimum_size = Vector2(82, 82)
	slot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	slot.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	var ic := UiBits.panel(&"PanelSlotDark")
	ic.size = Vector2(72, 72)
	ic.custom_minimum_size = Vector2(72, 72)
	slot.add_child(ic)
	if none:
		var eq := UiBits.label("=", &"LabelPlaque", Pal.FLESH)
		eq.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		ic.add_child(eq)
	else:
		var art := UiBits.icon(UiAssets.blood_variant(icon_id), 2)  # `_reduced` przy krwi ograniczonej (Q-212)
		art.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		art.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		ic.add_child(art)
		var sg := UiBits.panel(&"PanelBoxBone" if boon else &"PanelBoxScab")
		sg.position = Vector2(52, 52)
		sg.size = Vector2(30, 30)
		sg.custom_minimum_size = Vector2(30, 30)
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
