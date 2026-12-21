# StaffFileInfo – ciemna tabliczka po lewej stronie AKT PRACOWNIKA: pełny opis najechanego wiersza (dział, nazwa,
# skutek, uwagi, cena, stan słowem). Stałe pola – najechanie podmienia tylko teksty, węzły zostają.
class_name StaffFileInfo
extends PanelContainer

const PAD := 20

var _idle: Label
var _branch: Label
var _name: Label
var _desc: Label
var _hint: Label
var _full: VBoxContainer
var _price: Label
var _paid: Label
var _line: Label
var _option: Label


func _init(width: float) -> void:
	name = "Info"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := StyleBoxFlat.new()
	sb.anti_aliasing = false
	sb.bg_color = Color(Pal.VOID, 0.92)
	sb.border_color = Pal.INK
	sb.set_border_width_all(3)
	sb.set_content_margin_all(PAD)
	add_theme_stylebox_override(&"panel", sb)
	var w := width - PAD * 2.0
	var both := UiBits.vbox(0)
	add_child(both)
	_idle = StaffFileBits.body(tr("UI_FILE_IDLE"), Pal.BONE_SHADE, w)
	both.add_child(_idle)
	_full = UiBits.vbox(10)
	both.add_child(_full)
	_branch = _silk(16, Pal.FLESH, w)
	_name = _silk(24, Pal.BONE, w)
	_desc = StaffFileBits.body("", Pal.BONE_SHADE, w)
	_full.add_child(_desc)
	_hint = _silk(16, Pal.FLESH, w)
	var rule := ColorRect.new()
	rule.color = Pal.PANEL
	rule.custom_minimum_size = Vector2(0, 2)
	rule.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_full.add_child(rule)
	var row := UiBits.hbox(8)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	row.add_child(UiAssets.boxed(&"icon_scar", Vector2(40, 36)))
	_price = StaffFileBits.silk("", 32, Pal.BONE)
	row.add_child(_price)
	_paid = StaffFileBits.silk(tr("UI_TIP_PAID"), 16, Pal.FLESH)
	row.add_child(_paid)
	_full.add_child(row)
	_line = _silk(16, Pal.FLESH, w)
	_option = _silk(16, Pal.BONE_SHADE, w)
	show_node({}, "", "")


func _silk(px: int, col: Color, w: float) -> Label:
	var l := StaffFileBits.silk("", px, col)
	StaffFileBits.wrap_to(l, w)
	_full.add_child(l)
	return l


## Węzeł snapshotu + linia stanu („czego brakuje / kliknij”) + opcja perka; {} = podpowiedź ogólna.
func show_node(n: Dictionary, line: String, option: String) -> void:
	_idle.visible = n.is_empty()
	_full.visible = not n.is_empty()
	if not n.is_empty():
		var own := str(n.get("state", "")) == "carved"
		var poor := str(n.get("state", "")) == "poor"
		_branch.text = StaffFileBits.branch_name(str(n["branch"]))
		_name.text = StaffFileBits.title(n)
		_desc.text = StaffFileBits.effect(n)
		var hints: PackedStringArray = []
		if str(n["branch"]) == "pact":
			hints.append(tr("UI_TIP_PACT_NOTE"))
		if bool(n.get("waiting", false)):
			hints.append(tr("UI_NOT_YET_IN_GAME"))
		_hint.text = "\n".join(hints)
		_hint.visible = not hints.is_empty()
		_price.text = str(int(n["paid"]) if own else int(n["price"]))
		_price.add_theme_color_override(&"font_color", Pal.ALARM if poor else Pal.BONE)
		_paid.visible = own
		_line.text = line
		_line.add_theme_color_override(&"font_color", Pal.ALARM if poor else Pal.FLESH)
		_option.text = option
		_option.visible = option != ""
	reset_size()
