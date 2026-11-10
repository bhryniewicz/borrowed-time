# MachineListItem (system designu, Interfejs; README `MachineListItem`): pozycja listy Maszyn – ikona = Maszyna
# w spoczynku ×2 w polu 100 px z ramką rodziny, nazwa (24), rodzina + tier + Gniazda, koszt w piasku (ikona
# klepsydry + m:ss `flesh`; brakujący Złom `alarm`), licznik `×n`, zablokowana → powód `alarm`.
# Dane: akcja `build_machine` z available_actions (cost, enabled, why_disabled, preview) + liczba zbudowanych.
class_name MachineRow
extends Button

const ART_BOX := Vector2(100, 100)
const FAM_PANEL := {&"verdict": &"PanelMCardVerdict", &"penance": &"PanelMCardPenance", &"trial": &"PanelMCardTrial"}

var machine := &""
var selected := false:
	set(v):
		selected = v
		_apply_frame()

var _frame: PanelContainer
var _family := &""


func _ready() -> void:
	theme_type_variation = &"ButtonMachine"
	focus_mode = Control.FOCUS_NONE
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND


func setup(action: Dictionary, built: int) -> void:
	UiBits.clear(self)
	machine = StringName(str((action.get("params", {}) as Dictionary).get("machine", "")))
	var def := DB.machine(machine) as MachineDef
	_family = def.family if def != null else &""
	_frame = UiBits.panel(&"PanelTip")
	_frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var row := UiBits.hbox(12)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var art := UiBits.panel(FAM_PANEL.get(_family, &"PanelMCardArt"))
	var sb := art.get_theme_stylebox(&"panel").duplicate() as StyleBox
	sb.content_margin_left = 0
	sb.content_margin_right = 4
	sb.content_margin_top = 0
	sb.content_margin_bottom = 4
	art.add_theme_stylebox_override(&"panel", sb)
	art.custom_minimum_size = ART_BOX
	var cc := CenterContainer.new()
	cc.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if def != null:
		# v3: bryła `machine_<k>` (G6) w kadrze 96×96, inaczej ikona/bryła pixel art ×2
		var mid := def.art_id
		if not UiAssets.is_art(mid):
			mid = def.icon_id if UiAssets.has(def.icon_id) else def.art_id
		cc.add_child(UiAssets.sprite(mid, 2))
	art.add_child(cc)
	row.add_child(art)
	var col := UiBits.vbox(4)
	col.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var head := HBoxContainer.new()
	head.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var name_l := UiBits.label(tr(def.name_key) if def != null else String(machine), &"LabelTitle")
	name_l.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_l.autowrap_mode = TextServer.AUTOWRAP_WORD
	head.add_child(name_l)
	if built > 0:
		head.add_child(UiBits.label("×%d" % built, &"LabelMuted"))
	col.add_child(head)
	var prev: Dictionary = action.get("preview", {})
	col.add_child(UiBits.label("%s %s · %s" % [tr("UI_FAMILY_%s" % String(_family).to_upper()),
		tr("UI_TIER_%d" % int(prev.get("tier", 1))), SchemBits.slots_text(int(prev.get("slot_size", 1)))],
		&"LabelLabel", Pal.BONE_SHADE))
	col.add_child(cost_row(action))
	if not bool(action.get("enabled", false)):
		col.add_child(UiBits.label(why_text(action), &"LabelAlarm"))
	row.add_child(col)
	_frame.add_child(row)
	add_child(_frame)
	_apply_frame()
	_fit.call_deferred()


## Button nie liczy rozmiaru dzieci – wysokość pozycji = minimum ramki z treścią.
func _fit() -> void:
	if _frame != null:
		custom_minimum_size.y = _frame.get_combined_minimum_size().y


func _apply_frame() -> void:
	if _frame != null:
		_frame.theme_type_variation = &"PanelMCardVerdict" if selected else &"PanelTip"


## Wiersz kosztu: klepsydra + m:ss (`flesh`), dalej Krew/Dusze/Złom, gdy są (brak środków → `alarm`).
static func cost_row(action: Dictionary, font: StringName = &"LabelLabel") -> HBoxContainer:
	var cost: Dictionary = action.get("cost", {})
	var why := str(action.get("why_disabled", ""))
	var row := UiBits.hbox(6)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(UiBits.icon(&"ui_hourglass_small", 2))
	row.add_child(UiBits.label(Hourglass.format_seconds(ceili(float(cost.get("sand_s", 0.0)))), font,
		Pal.ALARM if why == "no_sand" else Pal.FLESH))
	for k: Array in [["blood", &"icon_blood", "no_blood"], ["souls", &"icon_soul", "no_souls"],
			["scrap", &"icon_scrap", "no_scrap"]]:
		if int(cost.get(k[0], 0)) > 0:
			row.add_child(UiBits.icon(k[1], 2))
			row.add_child(UiBits.label(str(int(cost[k[0]])), font, Pal.ALARM if why == k[2] else Pal.BONE))
	return row


## Napis powodu blokady: `NO SLOTS`, `MISSING n SCRAP`, inaczej `WHY_*`.
static func why_text(action: Dictionary) -> String:
	var why := str(action.get("why_disabled", ""))
	match why:
		"no_slots":
			return TranslationServer.translate("UI_NO_SLOTS")
		"no_scrap":  # brakująca różnica: cena − Złom w zapasie (Q-104)
			var need := maxi(1, int((action.get("cost", {}) as Dictionary).get("scrap", 0)) - Run.scrap)
			return TranslationServer.translate("UI_MISSING_FMT").format({"n": need,
				"part": TranslationServer.translate("HUD_SCRAP")})
	return TranslationServer.translate("WHY_%s" % why.to_upper()) if why != "" else ""
