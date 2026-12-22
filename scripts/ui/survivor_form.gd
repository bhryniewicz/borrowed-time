# SurvivorForm – jeden druk wyboru losu Ocalonego (WorkForm `choice`, papirus C): symbol DRUK 9-n, nazwa,
# zdjęcie, mały tytuł z liczbami (czas / utrzymanie, a przy koszcie > 0 także cena), jedno zdanie skutku i PRZYJĘTO
# z prostokątnym polem na pieczątkę (autor 21.12.2026: nic więcej). Opcja = słownik z SurvivorOptions – druk nie zna
# listy opcji; nieznana opcja dostaje nazwę z danych i puste zdjęcie.
# Ruch: `unfold` – kartka wysuwa się z góry jak z drukarki (UNFOLD_S); najechanie – druk jaśnieje (pozostałe
# przygaszone) i w polu pieczątki widać jej blady ślad; `stamp` – stempel spada, w chwili uderzenia sygnał `hit`,
# zostaje odcisk; `withdraw` – odrzucony druk wjeżdża z powrotem. „Ogranicz ruch” – od razu stan końcowy.
class_name SurvivorForm
extends WorkForm

signal chosen(key: String)
signal hit

const PHOTO := Vector2(346, 290)
const PHOTO_ROWS := 11
const PRINT_R := 22.0  # prawy margines zadruku
const FIELD := Vector2(236, 124)  # pole pieczątki (gen_work_form.py: Form.FIELD)
const UNFOLD_S := 0.38
const FALL_S := 0.15
const HOLD_S := 0.09
const LIFT_S := 0.20
const WITHDRAW_S := 0.28
const STEP_PX := 6.0  # wysuwanie skokami (drukarka)
const STAMP_PAD := Vector2(12, 10)
const STAMP_DEG := -4.0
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
	_tool = UiAssets.boxed(&"undevil_stamp_tool", TOOL)
	_tool.size = TOOL
	_tool.visible = false
	add_child(_tool)
	mouse_entered.connect(func() -> void:
		hovering = true
		if interactive and available():
			AudioHub.play("ui_hover"))
	mouse_exited.connect(func() -> void: hovering = false)


func available() -> bool:
	return bool(opt.get("enabled", false))


func _ready() -> void:
	_build(int(opt.get("no", 1)))
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if available() else Control.CURSOR_FORBIDDEN
	_apply()


func _build(no: int) -> void:
	set_head(tr("UI_FORM_NO_FMT").format({"n": no}), str(opt.get("name", "")))
	var photo := UiAssets.boxed(StringName("form_photo_%s" % str(opt.get("photo", "blank"))), PHOTO)
	photo.position = Vector2(_photo_x(PHOTO.x), row_y(0) + 8.0)
	photo.size = PHOTO
	_sheet.add_child(photo)
	var poor := str(opt.get("why", "")) == "no_sand"
	text(str(opt.get("line", "")), &"LabelLabel", Pal.BLOOD if poor else Pal.SCAB,
		Rect2(TEXT_X, row_y(PHOTO_ROWS), text_w(), ROW))
	_desc = text(str(opt.get("desc", "")), &"LabelBody", Pal.SCAB_DEEP,
		Rect2(TEXT_X, row_y(PHOTO_ROWS + 1), text_w(), ROW * 3))
	_desc.clip_text = false
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_desc.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	var f := _desc.get_theme_font(&"font")
	var fs := _desc.get_theme_font_size(&"font_size")
	if f != null:
		_desc.add_theme_constant_override(&"line_spacing", int(ROW - f.get_height(fs)))


## Lewa krawędź elementu szerokości `w` na środku pola zadruku.
func _photo_x(w: float) -> float:
	return roundf((TEXT_X - 8.0 + size.x - PRINT_R - w) * 0.5)


func desc_rows() -> int:
	return maxi(1, _desc.get_line_count()) if _desc != null else 1


## Dopasowuje druk do wspólnej liczby wierszy opisu; w stopce PRZYJĘTO i pole na pieczątkę.
func lay_out(desc_n: int) -> void:
	rows = PHOTO_ROWS + 1 + desc_n
	_desc.size.y = ROW * float(desc_n)
	var r := seal_rect()
	text(tr("UI_FORM_APPROVED"), &"LabelLabel", Pal.SCAB, Rect2(TEXT_X, r.position.y, r.position.x - TEXT_X, r.size.y))
	_ghost = LevelPaper.stamp(r.grow_individual(-STAMP_PAD.x, -STAMP_PAD.y, -STAMP_PAD.x, -STAMP_PAD.y), STAMP_DEG)
	_ghost.name = "Stamp"
	_sheet.add_child(_ghost)
	if not available():
		_why_plate()
	_clip.size = size + SHADOW
	_apply()


## Pole na pieczątkę (px druku) – ramka nadrukowana na papierze.
func seal_rect() -> Rect2:
	return Rect2(Vector2(size.x - PRINT_R - FIELD.x, foot_y() + 20.0), FIELD)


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
	p.position = Vector2(_photo_x(ms.x), row_y(0) + PHOTO.y - 48.0)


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
	if _ghost != null:
		_ghost.visible = stamped or lit
		_ghost.modulate.a = 1.0 if stamped else 0.22
	_apply_tool()


## Stempel: spada na pole pieczątki (przyspieszając), stoi HOLD_S, odskakuje w górę i znika.
func _apply_tool() -> void:
	var end := FALL_S + HOLD_S + LIFT_S
	_tool.visible = _anim == &"stamp" and not Settings.reduce_motion and _t < end
	if not _tool.visible:
		return
	var foot := seal_rect().get_center() - Vector2(TOOL.x * 0.5, TOOL.y - 26.0)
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
