# Dymek Maszyny tier I (makieta ScreenCellar `.cl-tip`, 300 px): nazwa, rodzina + tier + Gniazda (kwadracik w kolorze
# rodziny `Pal.FAMILY_FRAME`), cykl, ostatni łup, szansa Próby (`p_survive` ze snapshotu), `DISMANTLE · +n SCRAP`
# (akcja `dismantle` z available_actions: zwrot z `preview.refund_scrap`, zablokowana → powód `WHY_*`).
# M4: gniazdo kryształu (snapshot `crystal_slots`/`crystal`): kryształ w gnieździe + ostrzeżenie o rozbiórce albo
# `EMPTY SLOT` i przyciski kryształów z zapasu (akcje `insert_crystal` dla tej Maszyny); tempo ≠ 1 (Szał) – `×1.5`.
# M5: Gniazda 2/4, `SERIES n`, grzech Maszyny (`SIN · PRIDE`), reguła szczególna (`TextFmt.text(def, "rule_key")`),
# Słój Krwi – `LIVE 40% · DIE 45% · BACKFIRE 15%` (`p_survive`, `p_die`, `p_backfire` ze snapshotu; D83, F9).
# Esc / klik poza dymkiem zamyka (Piwnica). Nic nie liczy.
class_name MachinePopup
extends PanelContainer

signal dismantle_requested(machine_id: int)
signal insert_requested(machine_id: int, crystal: String)

const WIDTH := 300
const GAP := 20  # odstęp od Maszyny (makieta: half + 20)
const DOT := Vector2(12, 12)

var machine_id := -1


func _ready() -> void:
	theme_type_variation = &"PanelTip"
	custom_minimum_size = Vector2(WIDTH, 0)
	mouse_filter = Control.MOUSE_FILTER_STOP


## Buduje treść ze wpisu snapshotu Maszyny i akcji `dismantle` (pełny kształt z available_actions).
func setup(m: Dictionary, dismantle: Dictionary, inserts: Array = []) -> void:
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
	var slots_txt := SchemBits.slots_text(def.slot_size if def != null else 1)
	row.add_child(UiBits.label("%s · %s" % [fam_txt, slots_txt], &"LabelLabel", Pal.BONE_SHADE))
	col.add_child(row)
	var cyc := UiBits.label(tr("UI_CYCLE_FMT").format({"s": _num(def.work_time_s if def != null else 0.0)}), &"LabelMuted")
	col.add_child(cyc)
	if m.has("p_backfire"):
		var ps := float(m.get("p_survive", 0.0))
		var pb := float(m["p_backfire"])
		var pd := float(m.get("p_die", 0.0))
		var jar := UiBits.label(tr("UI_JAR_FMT").format({"p": roundi(ps * 100.0), "d": roundi(pd * 100.0),
			"b": roundi(pb * 100.0)}))
		jar.autowrap_mode = TextServer.AUTOWRAP_WORD
		jar.custom_minimum_size = Vector2(WIDTH - 32, 0)
		col.add_child(jar)
	elif m.has("p_survive"):
		col.add_child(UiBits.label(tr("UI_TRIAL_FMT").format({"p": roundi(float(m["p_survive"]) * 100.0)})))
	var odds := chances_text(m)  # M10: szanse po premiach drzewka (F9)
	if odds != "":
		col.add_child(UiBits.label(odds, &"LabelLabel", Pal.BONE_SHADE))
	if int(m.get("helper_pts", 0)) != 0:  # M6 (D16, D91): pomocnik przy Maszynie – `TRIAL +10 · CONFESSOR`
		col.add_child(UiBits.label(tr("UI_HELPER_PTS_FMT").format({"pts": "%+d" % int(m["helper_pts"]),
			"name": SurvivorBits.class_name_text(StringName(str(m.get("helper_class", ""))))}), &"LabelLabel",
			Pal.BONE_SHADE))
	var tags: Array[String] = []
	if int(m.get("series_size", 1)) > 1:
		tags.append(tr("UI_SCHEM_SERIES_FMT").format({"n": int(m["series_size"])}))
	if str(m.get("sin", "")) != "":
		tags.append(tr("UI_SCHEM_SIN_FMT").format({"sin": tr("SIN_" + str(m["sin"]).to_upper())}))
	if not tags.is_empty():
		col.add_child(UiBits.label(" · ".join(tags), &"LabelLabel", Pal.BONE_SHADE))
	if def != null and def.rule_key != "":
		var rule := UiBits.label(TextFmt.text(def, "rule_key"), &"LabelBody")
		rule.autowrap_mode = TextServer.AUTOWRAP_WORD
		rule.custom_minimum_size = Vector2(WIDTH - 32, 0)
		col.add_child(rule)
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
	if not is_equal_approx(float(m.get("speed", 1.0)), 1.0):
		col.add_child(UiBits.label(tr("UI_SPEED_FMT").format({"m": "%.2f" % float(m.get("speed", 1.0))}),
			&"LabelLabel", Pal.BONE_SHADE))
	if int(m.get("crystal_slots", 0)) <= 0:
		col.add_child(UiBits.label(tr("UI_NO_CRYSTAL_SLOT"), &"LabelMuted"))
	else:
		col.add_child(_crystal_row(m, inserts))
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


## Gniazdo kryształu: obsadzony → ikona + nazwa + ostrzeżenie; pusty → `EMPTY SLOT` + kryształy z zapasu (INSERT).
func _crystal_row(m: Dictionary, inserts: Array) -> Control:
	var box := UiBits.vbox(4)
	var cid := str(m.get("crystal", ""))
	var row := UiBits.hbox(6)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	if cid != "":
		var cdef := DB.crystal(StringName(cid))
		row.add_child(UiBits.icon(StringName(cdef.get(&"icon_id")) if cdef != null else &"", 2))
		row.add_child(UiBits.label(tr("UI_CRYSTAL_IN_FMT").format(
			{"name": tr(str(cdef.get(&"name_key"))) if cdef != null else cid})))
		box.add_child(row)
		box.add_child(UiBits.label(tr("UI_DESTROYS_CRYSTAL"), &"LabelMuted"))
		return box
	row.add_child(UiBits.label(tr("UI_CRYSTAL_EMPTY"), &"LabelMuted"))
	box.add_child(row)
	var picks := UiBits.hbox(6)
	picks.alignment = BoxContainer.ALIGNMENT_BEGIN
	for a: Dictionary in inserts:
		var c := str(a["params"]["crystal"])
		var cdef := DB.crystal(StringName(c))
		var b := Button.new()
		b.theme_type_variation = &"ButtonSecondary"
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(48, 48)
		b.tooltip_text = "%s · %s" % [tr("UI_INSERT"), tr(str(cdef.get(&"name_key"))) if cdef != null else c]
		var cc := CenterContainer.new()
		cc.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
		cc.add_child(UiBits.icon(StringName(cdef.get(&"icon_id")) if cdef != null else &"", 2))
		b.add_child(cc)
		b.disabled = not bool(a.get("enabled", false))
		b.pressed.connect(func() -> void: insert_requested.emit(machine_id, c))
		picks.add_child(b)
	if picks.get_child_count() > 0:
		box.add_child(UiBits.label(tr("UI_INSERT"), &"LabelMuted"))
		box.add_child(picks)
	return box


## Ustawia dymek obok Maszyny (prawa strona, a gdy brak miejsca – lewa), w granicach pola.
func place_near(machine_rect: Rect2, bounds: Rect2) -> void:
	reset_size()
	var x := machine_rect.end.x + GAP
	if x + size.x > bounds.end.x:
		x = machine_rect.position.x - GAP - size.x
	var y := clampf(machine_rect.position.y - GAP, bounds.position.y, bounds.end.y - size.y)
	position = Vector2(roundf(x), roundf(y))


## M10: `TROPHY 5% · SURVIVOR 12% · ×2 3%` – `trophy_chance`, `survivor_chance`, `double_chance` (0–1) ze snapshotu
## Maszyny / preview `place_victim`; zero pomijane (np. Pokuta bez Trofeum, Wyrok bez Ocalenia, brak DOUBLE).
static func chances_text(m: Dictionary) -> String:
	var parts: Array[String] = []
	for pair: Array in [["trophy_chance", "UI_CHANCE_TROPHY_FMT"], ["survivor_chance", "UI_CHANCE_SURVIVOR_FMT"],
			["double_chance", "UI_CHANCE_DOUBLE_FMT"]]:
		var v := float(m.get(pair[0], 0.0))
		if v > 0.0:
			parts.append(TranslationServer.translate(pair[1]).format({"p": TextFmt.fmt(v * 100.0, "num")}))
	return " · ".join(parts)


static func _num(s: float) -> String:
	return str(int(s)) if is_equal_approx(s, roundf(s)) else "%.1f" % s
