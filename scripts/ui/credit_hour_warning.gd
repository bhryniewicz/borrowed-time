# CreditHourWarning – ostrzeżenie Działu Umów przed WSZYSTKO ALBO NIC, gdy przegrana kończy zlecenie (`lose_ends_run`
# ze snapshotu; autor 24.12.2026). Mały druk z tej samej rodziny (`form_credit_warning`, art/v3/gen_credit_hour.py)
# zjeżdża na przygaszony ekran: dwa zdania bez liczb i dwa równe pola – WRACAM (fokus na start) i GRAM.
# Esc albo klik poza drukiem = powrót. „Ogranicz ruch” – od razu na miejscu. Nic nie decyduje sam.
class_name CreditHourWarning
extends Control

signal answered(go: bool)

const ART := &"form_credit_warning"
const SIZE := Vector2(880, 420)
const Z := 20  # nad sztandarem ekranu
const DIM_A := 0.84
const SLIDE_S := 0.3
const TITLE := Rect2(36, 90, 814, 50)  # linia pod tytułem: 142
const TITLE_PX := 46
const BODY := Rect2(36, 156, 814, 84)
const BODY_PX := 28
const FIELD := Vector2(400, 110)
const FIELD_Y := 262.0
const BACK_X := 36.0
const GO_X := 450.0
const WORD_PX := 42
const WORD_DY := 5.0  # wielkie litery optycznie na środku pola

var back: PaperChoice
var go: PaperChoice
var _dim: ColorRect
var _sheet: Control
var _t := 0.0
var _done := false


func _init() -> void:
	name = "Warning"
	z_index = Z
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_dim = ColorRect.new()
	_dim.color = Pal.VOID_DEEP
	_dim.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_dim.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_dim)
	_sheet = Control.new()
	_sheet.name = "Sheet"
	_sheet.size = SIZE
	add_child(_sheet)
	var tex := UiAssets.texture(ART, Vector2i(SIZE))
	var shade := LevelPaper.art(tex, Rect2(CreditHourForm.SHADOW, SIZE))
	shade.self_modulate = Color(Pal.VOID, CreditHourForm.SHADOW_A)
	_sheet.add_child(shade)
	_sheet.add_child(LevelPaper.art(tex, Rect2(Vector2.ZERO, SIZE)))
	_text("UI_FORM_COMPANY", 16, Pal.BONE, CreditHourForm.HEAD)
	_text("UI_CREDIT_WARN_NO", 16, Pal.BONE, CreditHourForm.HEAD).horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	DocFont.apply(_text("UI_CREDIT_WARN_TITLE", TITLE_PX, Pal.INK, TITLE), TITLE_PX, false)
	var body := _text("UI_CREDIT_WARN_BODY", BODY_PX, Pal.SCAB_DEEP, BODY)
	body.uppercase = false
	body.text = body.text.replace(". ", ".\n")
	DocFont.apply(body, BODY_PX, false)
	back = _field(BACK_X, "UI_CREDIT_WARN_BACK", false)
	go = _field(GO_X, "UI_CREDIT_WARN_GO", true)
	for pair: Array in [[back, go], [go, back]]:  # fokus nie wychodzi z druku
		var other := (pair[0] as Control).get_path_to(pair[1])
		for side in [SIDE_LEFT, SIDE_TOP, SIDE_RIGHT, SIDE_BOTTOM]:
			(pair[0] as Control).set_focus_neighbor(side, other)
		(pair[0] as Control).focus_next = other
		(pair[0] as Control).focus_previous = other


func _text(key: String, px: int, col: Color, r: Rect2) -> Label:
	var l := LevelPaper.ink(String(TranslationServer.translate(key)), px, col, r)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sheet.add_child(l)
	return l


func _field(x: float, key: String, yes: bool) -> PaperChoice:
	var f := PaperChoice.new(Rect2(Vector2(x, FIELD_Y), FIELD), Rect2(Vector2(0, WORD_DY), FIELD), WORD_PX, Rect2(), 0,
		yes)
	f.word.text = String(TranslationServer.translate(key))
	f.pressed.connect(_answer.bind(yes))
	_sheet.add_child(f)
	return f


func _ready() -> void:
	if Settings.reduce_motion:
		_t = SLIDE_S
	AudioHub.play("papyrus_unroll")
	_place()


## Klawiatura / pad: pierwsze naciśnięcie wskazuje bezpieczne pole.
func focus_first() -> void:
	if not back.has_focus() and not go.has_focus():
		back.grab_focus()


func cancel() -> void:
	_answer(false)


func _answer(yes: bool) -> void:
	if _done:
		return
	_done = true
	queue_free()
	answered.emit(yes)


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		cancel()


func _process(delta: float) -> void:
	_t = minf(SLIDE_S, _t + delta)
	_place()


func _place() -> void:
	var q := pow(1.0 - _t / SLIDE_S, 3.0)
	var home := ((size - SIZE) * 0.5).round()
	_dim.color.a = DIM_A * (1.0 - q)
	_sheet.position = home - Vector2(0, roundf((home.y + SIZE.y + CreditHourForm.SHADOW.y) * q))
