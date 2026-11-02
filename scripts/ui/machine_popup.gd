# Dymek Maszyny tier I (makieta ScreenCellar `.cl-tip`, 300 px): nazwa, rodzina + tier + Gniazda (kwadracik w kolorze
# rodziny `Pal.FAMILY_FRAME`), cykl, ostatni łup, szansa Próby (`p_survive` ze snapshotu), `DISMANTLE · +n SCRAP`
# (akcja `dismantle` z available_actions: zwrot z `preview.refund_scrap`, zablokowana → powód `WHY_*`).
# Esc / klik poza dymkiem zamyka (Piwnica). Nic nie liczy.
class_name MachinePopup
extends PanelContainer

signal dismantle_requested(machine_id: int)

const WIDTH := 300
const GAP := 20  # odstęp od Maszyny (makieta: half + 20)
const DOT := Vector2(12, 12)

var machine_id := -1


func _ready() -> void:
	theme_type_variation = &"PanelTip"
	custom_minimum_size = Vector2(WIDTH, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP


## Buduje treść ze wpisu snapshotu Maszyny i akcji `dismantle` (pełny kształt z available_actions).
func setup(m: Dictionary, dismantle: Dictionary) -> void:
	UiBits.clear(self)
	machine_id = int(m.get("id", -1))
	var def := DB.machine(StringName(str(m.get("def", "")))) as MachineDef
	var col := UiBits.vbox(6)
	col.add_child(UiBits.label(tr(def.name_key) if def != null else "", &"LabelTitle"))
	var fam := str(m.get("family", ""))
	var row := UiBits.hbox(6)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var dot := ColorRect.new()
	dot.custom_minimum_size = DOT
	dot.color = Pal.FAMILY_FRAME.get(StringName(fam), Pal.PANEL)
	dot.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(dot)
	var fam_txt := "%s %s" % [tr("UI_FAMILY_%s" % fam.to_upper()), tr("UI_TIER_%d" % int(m.get("tier", 1)))]
	var slots_txt := tr("UI_SLOTS_FMT").format({"n": def.slot_size if def != null else 1})
	row.add_child(UiBits.label("%s · %s" % [fam_txt, slots_txt], &"LabelLabel", Pal.BONE_SHADE))
	col.add_child(row)
	var cyc := UiBits.label(tr("UI_CYCLE_FMT").format({"s": _num(def.work_time_s if def != null else 0.0)}), &"LabelMuted")
	col.add_child(cyc)
	if m.has("p_survive"):
		col.add_child(UiBits.label(tr("UI_TRIAL_FMT").format({"p": roundi(float(m["p_survive"]) * 100.0)})))
	var last: Dictionary = m.get("last_loot", {})
	if not last.is_empty():
		var lr := UiBits.hbox(4)
		lr.alignment = BoxContainer.ALIGNMENT_BEGIN
		lr.add_child(UiBits.label(tr("UI_LAST_LOOT"), &"LabelMuted"))
		for cur in ["blood", "souls"]:
			if last.has(cur) and int(last[cur]) > 0:
				lr.add_child(UiBits.currency_icon(cur))
				lr.add_child(UiBits.label("+%d" % int(last[cur])))
		col.add_child(lr)
	if def != null and def.crystal_slots == 0:
		col.add_child(UiBits.label(tr("UI_NO_CRYSTAL_SLOT"), &"LabelMuted"))
	var b := Button.new()
	b.theme_type_variation = &"ButtonSecondary"
	b.add_theme_font_size_override(&"font_size", 16)
	b.add_theme_font_override(&"font", get_theme_font(&"font", &"LabelLabel"))
	b.size_flags_horizontal = Control.SIZE_SHRINK_BEGIN
	b.focus_mode = Control.FOCUS_NONE
	var refund := int((dismantle.get("preview", {}) as Dictionary).get("refund_scrap", 0))
	b.text = tr("UI_DISMANTLE_FMT").format({"n": refund})
	b.disabled = dismantle.is_empty() or not bool(dismantle.get("enabled", false))
	if b.disabled:
		b.tooltip_text = tr("WHY_%s" % str(dismantle.get("why_disabled", "busy")).to_upper())
	b.pressed.connect(func() -> void: dismantle_requested.emit(machine_id))
	col.add_child(b)
	add_child(col)


## Ustawia dymek obok Maszyny (prawa strona, a gdy brak miejsca – lewa), w granicach pola.
func place_near(machine_rect: Rect2, bounds: Rect2) -> void:
	reset_size()
	var x := machine_rect.end.x + GAP
	if x + size.x > bounds.end.x:
		x = machine_rect.position.x - GAP - size.x
	var y := clampf(machine_rect.position.y - GAP, bounds.position.y, bounds.end.y - size.y)
	position = Vector2(roundf(x), roundf(y))


static func _num(s: float) -> String:
	return str(int(s)) if is_equal_approx(s, roundf(s)) else "%.1f" % s
