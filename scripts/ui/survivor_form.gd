# SurvivorForm – jeden druk wyboru losu Ocalonego (WorkForm `choice`, papirus C): zdjęcie, nazwa, linia z liczbami
# (`READY IN 3:00` / utrzymanie), jedno zdanie skutku, fakty liczbami (szanse Alembiku, premie pomocnika), pole OPŁATA
# (piasek z `cost` akcji albo ZA DARMO), podpis i miejsce na pieczątkę. Opcja = słownik z SurvivorOptions – druk nie
# zna listy opcji; nieznana opcja dostaje nazwę z danych i puste zdjęcie.
# Ruch: `unfold` – kartka wysuwa się z góry jak z drukarki (UNFOLD_S); najechanie – druk jaśnieje (pozostałe
# przygaszone) i w polu pieczątki widać jej blady ślad; `stamp` – stempel spada, w chwili uderzenia sygnał `hit`,
# zostaje odcisk; `withdraw` – odrzucony druk wjeżdża z powrotem. „Ogranicz ruch” – od razu stan końcowy.
class_name SurvivorForm
extends WorkForm

signal chosen(key: String)
signal hit

const PHOTO := Vector2(306, 224)
const PHOTO_ROWS := 9
const UNFOLD_S := 0.38
const FALL_S := 0.15
const HOLD_S := 0.09
const LIFT_S := 0.20
const WITHDRAW_S := 0.28
const STEP_PX := 6.0  # wysuwanie skokami (drukarka)
const STAMP := Vector2(158, 158)
const STAMP_ROT := -0.21
const TOOL := Vector2(170, 234)
const DIM_IDLE := 0.12
const DIM_OTHER := 0.38
const DIM_OFF := 0.62

var opt: Dictionary = {}
var interactive := false
var hovering := false
## najechany inny druk – ten przygasa
var muted := false
var _anim := &""  # &"unfold" | &"stamp" | &"withdraw" | &"" (spoczynek)
var _t := 0.0
var _hit_sent := false
var _clip: Control
var _ghost: TextureRect
var _tool: TextureRect
var _desc: Label
var _fact_rows := 0


func _init(option: Dictionary = {}) -> void:
	super(&"choice")
	opt = option
	name = "Form_%s" % str(opt.get("key", ""))
	mouse_filter = Control.MOUSE_FILTER_STOP
	# papier wysuwa się w oknie przycinania (zapas na cień)
	_clip = Control.new()
	_clip.name = "Clip"
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clip)
	_sheet.reparent(_clip, false)
	_ghost = _stamp_art(&"undevil_stamp", STAMP)
	_ghost.rotation = STAMP_ROT
	_sheet.add_child(_ghost)
	_tool = _stamp_art(&"undevil_stamp_tool", TOOL)
	_tool.visible = false
	add_child(_tool)
	mouse_entered.connect(func() -> void:
		hovering = true
		if interactive and available():
			AudioHub.play("ui_hover"))
	mouse_exited.connect(func() -> void: hovering = false)


static func _stamp_art(id: StringName, box: Vector2) -> TextureRect:
	var r := UiAssets.boxed(id, box)
	r.size = box
	r.pivot_offset = box * 0.5
	return r


func available() -> bool:
	return bool(opt.get("enabled", false))


func _ready() -> void:
	_build(int(opt.get("no", 1)))
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if available() else Control.CURSOR_FORBIDDEN
	_apply()


func _build(no: int) -> void:
	set_head(tr("UI_FORM_NO"), tr("UI_SURVIVOR"), tr("UI_FORM_NUMBER_FMT").format({"n": no}), str(opt.get("name", "")))
	var photo := UiAssets.boxed(StringName("form_photo_%s" % str(opt.get("photo", "blank"))), PHOTO)
	photo.position = Vector2(roundf((TEXT_X - 8.0 + size.x - 22.0 - PHOTO.x) * 0.5), HEAD_H + 10.0)
	photo.size = PHOTO
	_sheet.add_child(photo)
	var r := PHOTO_ROWS
	text(str(opt.get("line", "")), &"LabelLabel", Pal.SCAB, Rect2(TEXT_X, row_y(r), text_w(), ROW))
	_desc = text(str(opt.get("desc", "")), &"LabelBody", Pal.SCAB_DEEP, Rect2(TEXT_X, row_y(r + 1), text_w(), ROW * 3))
	_desc.clip_text = false
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var f := _desc.get_theme_font(&"font")
	var fs := _desc.get_theme_font_size(&"font_size")
	if f != null:
		_desc.add_theme_constant_override(&"line_spacing", int(ROW - f.get_height(fs)))
	_fact_rows = (opt.get("facts", []) as Array).size()


func desc_rows() -> int:
	return maxi(1, _desc.get_line_count()) if _desc != null else 1


func need_rows() -> int:
	return PHOTO_ROWS + 1 + desc_rows() + _fact_rows


## Dopasowuje druk do wspólnej liczby linijek; fakty od linijki `facts_row`, stopka z opłatą na dole.
func lay_out(total_rows: int, desc_n: int) -> void:
	rows = total_rows
	_desc.size.y = ROW * float(desc_n)
	var y0 := PHOTO_ROWS + 1 + desc_n
	var facts: Array = opt.get("facts", [])
	for i in facts.size():
		text(str(facts[i]), &"LabelLabel", Pal.SCAB_DARK, Rect2(TEXT_X, row_y(y0 + i), text_w(), ROW))
	var f := foot_y()
	text(tr("UI_FORM_FEE"), &"LabelLabel", Pal.FLESH_DARK, Rect2(TEXT_X, f + 20, 90, 36))
	var fee := UiBits.hbox(6)
	fee.alignment = BoxContainer.ALIGNMENT_END
	var sand := float((opt.get("cost", {}) as Dictionary).get("sand_s", 0.0))
	if sand > 0.0:
		var ic := UiAssets.boxed(&"ui_hourglass_small", Vector2(24, 24))
		ic.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		fee.add_child(ic)
	var poor := str(opt.get("why", "")) == "no_sand"
	var fl := UiBits.label(SurvivorBits.mmss(sand) if sand > 0.0 else tr("UI_PRICE_FREE"),
		&"LabelTitle" if sand > 0.0 else &"LabelLabel", Pal.BLOOD if poor else Pal.VOID)
	fl.uppercase = true
	fl.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	fee.add_child(fl)
	fee.position = Vector2(TEXT_X + 60, f + 20)
	fee.size = Vector2(118, 36)
	_sheet.add_child(fee)
	text(tr("UI_FORM_SIGNED"), &"LabelLabel", Pal.FLESH_DARK, Rect2(TEXT_X, f + 95, 180, 22))
	var ap := text(tr("UI_FORM_APPROVED"), &"LabelLabel", Pal.SCAB, Rect2(size.x - 146, f + 9, 140, 20))
	ap.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var c := seal_center()
	_ghost.position = (c - STAMP * 0.5).round()
	_ghost.move_to_front()
	if not available():
		_why_plate()
	_clip.size = size + SHADOW
	_apply()


## Środek miejsca na pieczątkę (px druku).
func seal_center() -> Vector2:
	return Vector2(size.x - 80, foot_y() + 66)


## Niedostępny druk: tabliczka z powodem w poprzek zdjęcia.
func _why_plate() -> void:
	var p := J4Box.make([[Pal.INK, 3], [Pal.SCAB, 2]], Pal.VOID_DEEP, 0, Vector4(12, 4, 12, 4))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l := UiBits.label(str(opt.get("why_text", "")), &"LabelLabel", Pal.BONE_SHADE)
	l.uppercase = true
	p.add_child(l)
	_sheet.add_child(p)
	p.reset_size()
	var ms := p.get_combined_minimum_size()
	p.position = Vector2(roundf((TEXT_X - 8.0 + size.x - 22.0 - ms.x) * 0.5), HEAD_H + PHOTO.y - 46.0)


func _gui_input(ev: InputEvent) -> void:
	var mb := ev as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		press()


## Klik / klawisz numeru druku.
func press() -> void:
	if not interactive:
		return
	if not available():
		AudioHub.play("ui_error")
		return
	chosen.emit(str(opt.get("key", "")))


func play(anim: StringName) -> void:
	_anim = anim
	_t = 0.0
	_hit_sent = false
	if Settings.reduce_motion:
		if anim == &"stamp":
			_send_hit()
		else:
			_anim = &"" if anim == &"unfold" else &"gone"
	_apply()


func _send_hit() -> void:
	if not _hit_sent:
		_hit_sent = true
		hit.emit()


func _process(delta: float) -> void:
	_t += delta
	match _anim:
		&"unfold":
			if _t >= UNFOLD_S:
				_anim = &""
		&"stamp":
			if _t >= FALL_S:
				_send_hit()
	_apply()


func _apply() -> void:
	var up := 0.0  # o ile kartka jest schowana (px w górę)
	match _anim:
		&"unfold":
			var k := clampf(_t / UNFOLD_S, 0.0, 1.0)
			up = size.y * (1.0 - (1.0 - pow(1.0 - k, 2.0)))
		&"withdraw":
			up = size.y * pow(clampf(_t / WITHDRAW_S, 0.0, 1.0), 2.0)
		&"gone":
			up = size.y
	up = roundf(up / STEP_PX) * STEP_PX
	_sheet.position = Vector2(0, -up)
	_clip.visible = up < size.y
	var lit := hovering and interactive and available()
	var dim := DIM_OFF if not available() else (0.0 if lit or _anim == &"stamp" else
		(DIM_OTHER if muted else DIM_IDLE))
	_clip.modulate = Color.WHITE.lerp(Pal.VOID, dim)
	var stamped := _anim == &"stamp" and _hit_sent and (Settings.reduce_motion or _t >= FALL_S + HOLD_S)
	_ghost.visible = stamped or lit
	_ghost.modulate.a = 1.0 if stamped else 0.22
	_apply_tool()


## Stempel: spada na pole pieczątki (przyspieszając), stoi HOLD_S, odskakuje w górę i znika.
func _apply_tool() -> void:
	var end := FALL_S + HOLD_S + LIFT_S
	_tool.visible = _anim == &"stamp" and not Settings.reduce_motion and _t < end
	if not _tool.visible:
		return
	var foot := seal_center() - Vector2(TOOL.x * 0.5, TOOL.y - 26.0)
	var dy := 0.0
	var a := 1.0
	if _t < FALL_S:
		var f := pow(_t / FALL_S, 2.2)
		dy = -190.0 * (1.0 - f)
		a = clampf(_t / 0.05, 0.0, 1.0)
	elif _t > FALL_S + HOLD_S:
		var g := (_t - FALL_S - HOLD_S) / LIFT_S
		dy = -130.0 * g
		a = 1.0 - g * g
	_tool.position = (foot + Vector2(0, dy)).round()
	_tool.modulate.a = a
