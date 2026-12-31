# ShopTarget – wybór Maszyny dla towaru z celem (Szał `frenzy`): okienko nad rzędem półki, tytuł i po jednym
# przycisku na Maszynę (ikona i nazwa); okienko i przyciski to te same kamienne płyty co półka (StoneSlab). Jeden
# przycisk = jedna akcja `buy_counter {item, machine}` z available_actions; klik oddaje ją przez `chosen`, zakup robi
# ShopScreen. Esc / drugi klik w towar zamyka. Nic nie liczy.
class_name ShopTarget
extends PanelContainer

signal chosen(act: Dictionary)

const SLAB := preload("res://scripts/ui/stone_slab.gd")
const PAD := 24
const ICON := Vector2(48, 48)  # miniatura pułapki ×1
const OPT := Vector2(170, 88)
const COLS := 6

var key := ""


static func make(item_key: String, acts: Array) -> ShopTarget:
	var p := ShopTarget.new()
	p.name = "Target"
	p.key = item_key
	var pad := StyleBoxEmpty.new()
	pad.set_content_margin_all(PAD)
	p.add_theme_stylebox_override(&"panel", pad)
	p.draw.connect(func() -> void: SLAB.paint(p, Rect2(Vector2.ZERO, p.size), SLAB.ROW_DOWN))
	p.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	p.mouse_filter = Control.MOUSE_FILTER_STOP
	var col := UiBits.vbox(12)
	p.add_child(col)
	var title := UiBits.label(p.tr("WHY_NO_TARGET"), &"LabelTitle", Pal.BONE)
	title.uppercase = true
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var grid := GridContainer.new()
	grid.columns = mini(COLS, acts.size())
	grid.add_theme_constant_override(&"h_separation", 12)
	grid.add_theme_constant_override(&"v_separation", 12)
	col.add_child(grid)
	for a: Dictionary in acts:
		grid.add_child(p._option(a))
	return p


## Wybór z klawiatury / pada: fokus na pierwszej Maszynie (strzałki, `ui_accept`).
func focus_first() -> void:
	var all := find_children("Machine_*", "BaseButton", true, false)
	for b: BaseButton in all:
		b.focus_mode = Control.FOCUS_ALL
	if not all.is_empty():
		(all[0] as BaseButton).grab_focus()


func _option(a: Dictionary) -> Button:
	var id := int((a["params"] as Dictionary)["machine"])
	var def: MachineDef = null
	for m: Dictionary in Run.snapshot().get("machines", []):
		if int(m["id"]) == id:
			def = DB.machine(StringName(str(m["def"]))) as MachineDef
	var box := UiBits.vbox(0)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if def != null:
		var ic := UiAssets.boxed(def.icon_id, ICON)
		ic.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		box.add_child(ic)
		var l := UiBits.label(tr(def.name_key), &"LabelLabel", Pal.BONE)
		l.uppercase = true
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		box.add_child(l)
	var b := Button.new()
	for st: StringName in [&"normal", &"hover", &"pressed", &"focus", &"disabled", &"hover_pressed"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	SLAB.dress(b, SLAB.new())
	b.add_child(box)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	box.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	b.name = "Machine_%d" % id
	b.custom_minimum_size = OPT
	b.focus_mode = Control.FOCUS_NONE
	b.disabled = not bool(a.get("enabled", false))
	b.pressed.connect(func() -> void: chosen.emit(a))
	return b
