# StaffFileReset – okno „Na pewno zresetować?” w AKTACH PRACOWNIKA: druk `WYPOWIEDZENIE 6-R` w stylu druków
# poziomów (tytuł, zdanie, kwota jak rekord) z kwotą, która wróci (podgląd akcji `reset_tree`), i dwoma papierowymi
# polami. Fokus na ZOSTAW; anulowanie obsługuje ekran.
class_name StaffFileReset
extends Control

signal confirmed
signal cancelled

const SHEET := Vector2(620, 492)
const X := 36.0
const W := 554.0
const BTN := Vector2(266, 74)
const BTN_Y := 366.0  # pod kreską stopki
const TITLE_PX := 50
const TITLE_MIN_PX := 32
const TEXT_PX := 23
const NOTE_PX := 26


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
	StaffFileBits.band(form, SHEET.x, tr("UI_FILE_NO_RESET"), X)
	StaffFileBits.put(form, _title(tr("UI_RESET_TITLE")), Rect2(X, 64, W, 58))
	var body := StaffFileBits.body(tr("UI_RESET_BODY"), Pal.SCAB_DEEP, W)
	DocFont.apply(body, TEXT_PX)
	body.position = Vector2(X, 128)
	form.add_child(body)
	StaffFileBits.put(form, StaffFileBits.typed(tr("UI_REFUND_FMT").format({"n": int(preview.get("count", 0))}), NOTE_PX,
		Pal.VOID, true), Rect2(X, 226, W, 30))
	var ic := UiAssets.boxed(&"icon_shares", Vector2(66, 66))
	ic.position = Vector2(X, 264)
	form.add_child(ic)
	var num := StaffFileBits.put(form, StaffFileBits.number(Pal.VOID), Rect2(X + 80.0, 263, 450, 76))
	num.name = "Refund"
	num.text = "+%d" % int(preview.get("refund", 0))
	var keep := StaffFileButton.create(tr("UI_KEEP"), BTN)
	keep.name = "Keep"
	keep.position = Vector2(X, BTN_Y)
	keep.pressed.connect(func() -> void: cancelled.emit())
	form.add_child(keep)
	var go := StaffFileButton.create(tr("UI_FILE_RESET"), BTN)
	go.name = "Go"
	go.position = Vector2(X + W - BTN.x, BTN_Y)
	go.pressed.connect(func() -> void: confirmed.emit())
	form.add_child(go)
	for b: Button in [keep, go]:  # podświetlony zawsze jeden: mysz przenosi fokus
		b.mouse_entered.connect(b.grab_focus)
	keep.ready.connect(keep.grab_focus)


## Tytuł krojem tytułu druku poziomu, zwężany do pola.
static func _title(text: String) -> Label:
	var px := TITLE_PX
	while px > TITLE_MIN_PX and DocFont.REGULAR.get_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > W:
		px -= 2
	var l := UiBits.label(text, &"LabelBody", Pal.INK)
	DocFont.apply(l, px)
	return l


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var dim := CharBits.dither(Rect2(Vector2.ZERO, get_viewport_rect().size))
	add_child(dim)
	move_child(dim, 0)
