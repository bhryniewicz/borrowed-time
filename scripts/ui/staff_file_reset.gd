# StaffFileReset – okno „Na pewno zresetować?” w AKTACH PRACOWNIKA: mały druk UNDEVIL INC. z kwotą, która wróci
# (podgląd akcji `reset_tree`), i dwoma przyciskami. Fokus na ZOSTAW; anulowanie obsługuje ekran.
class_name StaffFileReset
extends Control

signal confirmed
signal cancelled

const SHEET := Vector2(620, 448)
const BTN := Vector2(254, 64)


func _init(preview: Dictionary) -> void:
	name = "ResetModal"
	mouse_filter = Control.MOUSE_FILTER_STOP
	z_index = 30  # nad sztandarem (20)
	var form := Control.new()
	form.name = "Form"
	form.size = SHEET
	form.set_anchors_preset(Control.PRESET_CENTER)
	form.position = -SHEET * 0.5
	add_child(form)
	form.add_child(StaffFileBits.paper(&"staff_file_reset", SHEET))
	StaffFileBits.band(form, SHEET.x, tr("UI_FILE_NO_RESET"))
	StaffFileBits.put(form, StaffFileBits.typed(tr("UI_RESET_TITLE"), 30, Pal.INK, true), Rect2(60, 58, 530, 54))
	var body := StaffFileBits.body(tr("UI_RESET_BODY"), Pal.INK, 530)
	body.position = Vector2(60, 128)
	form.add_child(body)
	StaffFileBits.put(form, StaffFileBits.typed(tr("UI_REFUND_FMT").format({"n": int(preview.get("count", 0))}), 20,
		Pal.SCAB), Rect2(60, 230, 530, 24))
	var ic := UiAssets.boxed(&"icon_shares", Vector2(66, 66))
	ic.position = Vector2(60, 260)
	form.add_child(ic)
	var num := StaffFileBits.put(form, StaffFileBits.number(Pal.VOID), Rect2(140, 259, 450, 76))
	num.name = "Refund"
	num.text = "+%d" % int(preview.get("refund", 0))
	var keep := StaffFileButton.create(tr("UI_KEEP"), BTN)
	keep.name = "Keep"
	keep.position = Vector2(60, 358)
	keep.pressed.connect(func() -> void: cancelled.emit())
	form.add_child(keep)
	var go := StaffFileButton.create(tr("UI_FILE_RESET"), BTN)
	go.name = "Go"
	go.position = Vector2(60 + 530 - BTN.x, 358)
	go.pressed.connect(func() -> void: confirmed.emit())
	form.add_child(go)
	for b: Button in [keep, go]:  # podświetlony zawsze jeden: mysz przenosi fokus
		b.mouse_entered.connect(b.grab_focus)
	keep.ready.connect(keep.grab_focus)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := CharBits.dither(Rect2(Vector2.ZERO, get_viewport_rect().size))
	add_child(dim)
	move_child(dim, 0)
