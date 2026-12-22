# ReelPaytable – tabela wypłat automatu: podpowiedź po najechaniu na bębny (22.12.2026). Trzy takie same symbole
# w linii → nagroda (ReelSystem.symbol_def), pod spodem Pieczęć (wild – zastępuje każdy symbol oprócz czaszki)
# i symbol bonusu (3 czaszki). Tylko czyta dane; na czas ruchu bębnów i pokazu wygranej podpowiedzi nie ma.
class_name ReelPaytable
extends Control

const SYM := Vector2(42, 42)
const COIN := Vector2(24, 24)
const RES_ICON := {"blood": &"icon_blood", "souls": &"icon_soul", "sand": &"ui_hourglass_small"}
const RULE_W := 330.0

var grid: ReelGrid


static func attach(g: ReelGrid) -> ReelPaytable:
	var t := ReelPaytable.new()
	t.name = "Paytable"
	t.grid = g
	t.mouse_filter = Control.MOUSE_FILTER_STOP
	return t


func _ready() -> void:
	var r := grid.grid_rect()
	position = r.position
	size = r.size


func _get_tooltip(_at: Vector2) -> String:
	return "" if grid.busy() else tr("HUD_REEL_TABLE_TITLE")


func _make_custom_tooltip(_for_text: String) -> Object:
	return table()


static func table() -> Control:
	var col := UiBits.vbox(12)
	var title := UiBits.label(TranslationServer.translate(&"HUD_REEL_TABLE_TITLE"), &"LabelLabel", Pal.BONE)
	title.uppercase = true
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	col.add_child(title)
	var pays := GridContainer.new()
	pays.columns = 2
	pays.add_theme_constant_override(&"h_separation", 36)
	pays.add_theme_constant_override(&"v_separation", 8)
	col.add_child(pays)
	var wild := ""
	for id: String in ReelSystem.symbol_ids():
		if ReelWildFx.is_wild(id):
			wild = id
		else:
			pays.add_child(_pay_row(id))
	if wild != "":
		col.add_child(_rule(wild, &"HUD_REEL_TABLE_WILD"))
	var bonus := ReelSystem.bonus_trigger_sym()
	if bonus != "":
		col.add_child(_rule(bonus, &"HUD_REEL_TABLE_BONUS"))
	return col


static func _pay_row(id: String) -> Control:
	var d := ReelSystem.symbol_def(id)
	var res := str(d.get("res", ""))
	var amt := float(d.get("amount", 0))
	var row := UiBits.hbox(10)
	row.add_child(_sym(id, SYM))
	var txt := Hourglass.format_seconds(roundi(amt)) if res == "sand" else str(int(amt))
	row.add_child(UiBits.label("+" + txt, &"LabelTitle", Pal.BONE))
	if RES_ICON.has(res):
		var ic := UiAssets.boxed(RES_ICON[res], COIN)
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(ic)
	return row


static func _rule(id: String, key: StringName) -> Control:
	var row := UiBits.hbox(12)
	row.add_child(_sym(id, SYM))
	var l := UiBits.label(TranslationServer.translate(key), &"LabelBody", Pal.BONE_SHADE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = RULE_W
	l.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	row.add_child(l)
	return row


static func _sym(id: String, box: Vector2) -> Control:
	var ic := UiAssets.boxed(StringName("reel_sym_" + id), box)
	ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	return ic
