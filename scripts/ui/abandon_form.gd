# AbandonForm – druk „Porzucić zlecenie?” (24.12.2026, zamiast MenuConfirm): mały arkusz firmowy na środku
# przyciemnionego ekranu. Papier `form_abandon` (art/v3/gen_abandon_form.py), tytuł krojem sztandarów, które zlecenie
# przepadnie i jedno zdanie skutku pismem maszynowym (DocFont). Dwa pola: WRACAM DO PRACY (strzałka powrotu,
# fokus na start; Esc) i PORZUĆ – po kliknięciu spada stempel, zostaje odcisk i dopiero wtedy idzie odpowiedź.
# „Ogranicz ruch” – druk i odcisk od razu, bez stempla i drgań. Nic nie liczy i nie woła GameAPI.
#   AbandonForm.ask(self, opis_zlecenia) → sygnał `answered(yes)`. Powrót zdejmuje druk; po „tak” druk zostaje
#   pod następnym ekranem (woła go wołający; gdy start się nie uda – niech go zwolni).
class_name AbandonForm
extends MenuPlateScreen

signal answered(yes: bool)

const ART := &"form_abandon"
const SIZE := Vector2(760, 540)  # gen_abandon_form.py: SIZE, RULES, FIELDS
const HEAD := Rect2(40, 23, 684, 25)
const TITLE := Rect2(40, 56, 684, 92)
const RUN := Rect2(40, 156, 684, 42)
const BODY := Rect2(60, 208, 644, 118)
const STAY := Rect2(40, 338, 326, 156)
const QUIT := Rect2(398, 338, 326, 156)
const TITLE_PX := 66
const RUN_PX := 24
const BODY_PX := 28
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const DIM_A := 0.84
const SLIDE_S := 0.34
const STAMP_PAD := 8.0
const STAMP_DEG := -5.0
const TOOL := Vector2(190, 261)
const TOOL_FOOT := 28.0
const TOOL_FALL := 230.0
const REST_S := 0.45  # odcisk widać, zanim druk odpowie

var stay: Field
var quit: Field
var _run := ""
var _sheet: Control
var _imprint: TextureRect
var _tool: TextureRect
var _stamp_t := -1.0  # < 0 – bez stempla
var _hit := false
var _done := false


static func ask(parent: Control, run_line: String) -> AbandonForm:
	var f := AbandonForm.new()
	f.name = "Confirm"
	f._run = run_line
	f._dim_a = DIM_A
	parent.add_child(f)
	return f


func _ready() -> void:
	super()
	AudioHub.play("papyrus_unroll")


func _build() -> void:
	_sheet = Control.new()
	_sheet.name = "Sheet"
	_sheet.size = SIZE
	_sheet.position = _home()
	_sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_plate.add_child(_sheet)
	var tex := UiAssets.texture(ART, Vector2i(SIZE))
	var shade := LevelPaper.art(tex, Rect2(SHADOW, SIZE))
	shade.self_modulate = Color(Pal.VOID, SHADOW_A)
	_sheet.add_child(shade)
	_sheet.add_child(LevelPaper.art(tex, Rect2(Vector2.ZERO, SIZE)))
	_put(LevelPaper.ink(tr("UI_FORM_COMPANY"), 16, Pal.BONE, HEAD))
	_put(LevelPaper.ink(tr("UI_MENU_ABANDON_NO"), 16, Pal.BONE, HEAD, HORIZONTAL_ALIGNMENT_RIGHT))
	var title := LevelPaper.ink(ScreenBanner.title_case(tr("UI_MENU_ABANDON_TITLE")), TITLE_PX, Pal.INK, TITLE,
		HORIZONTAL_ALIGNMENT_CENTER)
	title.uppercase = false
	title.add_theme_font_override(&"font", ScreenBanner.title_font())
	title.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_put(title)
	var who := LevelPaper.ink(_run, RUN_PX, Pal.SCAB_DEEP, RUN, HORIZONTAL_ALIGNMENT_CENTER)
	DocFont.apply(who, RUN_PX)
	_put(who)
	var body := LevelPaper.body(tr("UI_MENU_ABANDON_BODY"), Pal.VOID, BODY)
	DocFont.apply(body, BODY_PX)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_put(body)
	stay = _field("Stay", "UI_MENU_ABANDON_KEEP", STAY, true)
	quit = _field("Quit", "UI_MENU_ABANDON_GO", QUIT, false)
	stay.pressed.connect(_go_back)
	quit.pressed.connect(_abandon)
	_build_stamp()
	ring([stay, quit] as Array[Control], stay)


func _put(l: Label) -> void:
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sheet.add_child(l)


func _field(id: String, key: String, r: Rect2, arrow: bool) -> Field:
	var f := Field.new()
	f.name = id
	f.arrow = arrow
	f.caption = tr(key)
	f.position = r.position
	f.size = r.size
	_sheet.add_child(f)
	return f


func _build_stamp() -> void:
	var lang := "pl" if TranslationServer.get_locale().begins_with("pl") else "en"
	_imprint = LevelPaper.stamp(QUIT.grow(-STAMP_PAD), STAMP_DEG, StringName("abandon_stamp_" + lang))
	_imprint.name = "Stamp"
	_imprint.visible = false
	_sheet.add_child(_imprint)
	_tool = UiAssets.boxed(&"undevil_stamp_tool", TOOL)
	_tool.size = TOOL
	_tool.visible = false
	_sheet.add_child(_tool)


# --- decyzje ---

func _go_back() -> void:
	if _stamp_t >= 0.0 or is_queued_for_deletion():
		return
	AudioHub.play("ui_back")
	queue_free()
	answered.emit(false)


func _abandon() -> void:
	if _stamp_t >= 0.0:
		return
	stay.locked = true
	quit.locked = true
	_stamp_t = SurvivorForm.FALL_S if Settings.reduce_motion else 0.0


## Druk już podbity – nie da się wrócić.
func stamped() -> bool:
	return _stamp_t >= 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel"):
		get_viewport().set_input_as_handled()
		_go_back()


# --- ruch ---

func _home() -> Vector2:
	return ((DESIGN - SIZE) * 0.5).round()


func _process(delta: float) -> void:
	if _t < 1.0:
		_t = minf(1.0, _t + delta / SLIDE_S)
		_place()
	if _stamp_t < 0.0 or _done:
		return
	_stamp_t += delta
	_apply_stamp()
	if _stamp_t >= SurvivorForm.FALL_S + SurvivorForm.HOLD_S + SurvivorForm.LIFT_S + REST_S:
		_done = true
		set_process_input(false)  # następny ekran sam bierze klawisze
		set_process_unhandled_input(false)
		answered.emit(true)


## Przyciemnienie na cały ekran; druk zjeżdża z góry („Ogranicz ruch” – sam zanik).
func _place() -> void:
	var e := 1.0 - pow(1.0 - _t, 3.0)
	_dim.color.a = _dim_a * e
	var off := 0.0 if Settings.reduce_motion else roundf((_home().y + SIZE.y + SHADOW.y) * (1.0 - e))
	_plate.position = ((size - DESIGN) * 0.5).floor() - Vector2(0, off)
	_plate.modulate.a = e if Settings.reduce_motion else 1.0


## Stempel jak na innych drukach (czasy SurvivorForm): spada, stoi, odskakuje i odsłania odcisk.
func _apply_stamp() -> void:
	var still := Settings.reduce_motion
	var up_at := SurvivorForm.FALL_S + SurvivorForm.HOLD_S
	if not _hit and _stamp_t >= SurvivorForm.FALL_S:
		_hit = true
		quit.caption = ""
		AudioHub.play("stamp_hit")
	var i := int((_stamp_t - SurvivorForm.FALL_S) / CreditHourForm.SHAKE_STEP_S)
	var jolt: Vector2 = CreditHourForm.SHAKE[i] if _hit and i < CreditHourForm.SHAKE.size() and ScreenFX.enabled() \
		else Vector2.ZERO
	_sheet.position = _home() + jolt
	_imprint.visible = _hit and (still or _stamp_t >= up_at)
	_tool.visible = not still and _stamp_t < up_at + SurvivorForm.LIFT_S
	if not _tool.visible:
		return
	var dy := 0.0
	var a := 1.0
	if _stamp_t < SurvivorForm.FALL_S:
		dy = -TOOL_FALL * (1.0 - pow(_stamp_t / SurvivorForm.FALL_S, 2.2))
		a = clampf(_stamp_t / 0.05, 0.0, 1.0)
	elif _stamp_t > up_at:
		var g := (_stamp_t - up_at) / SurvivorForm.LIFT_S
		dy = -TOOL_FALL * 0.7 * g
		a = 1.0 - g * g
	_tool.position = (QUIT.get_center() - Vector2(TOOL.x * 0.5, TOOL.y - TOOL_FOOT) + Vector2(0, dy)).round()
	_tool.modulate.a = a


## Pole decyzji na druku: napis maszynowy, z lewej opcjonalnie okrągła strzałka powrotu (grafika ArrowButton).
## Wskazane (mysz albo fokus z klawiatury) – jaśniejszy tusz i ramka; stempla nie zapowiada.
class Field:
	extends Control

	signal pressed

	const PX := 28
	const PX_BIG := 46
	const ARROW := 94.0
	const ARROW_X := 14.0
	const PAD := 12.0
	const TEXT_DY := 6.0  # krój maszynowy siedzi wysoko w wierszu

	var arrow := false
	var locked := false:
		set(v):
			locked = v
			mouse_default_cursor_shape = Control.CURSOR_ARROW if v else Control.CURSOR_POINTING_HAND
			queue_redraw()
	var caption := "":
		set(v):
			caption = v
			if _label != null:
				_label.text = v
	var _hover := false
	var _label: Label

	func _init() -> void:
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func() -> void:
			_hover = true
			if not locked:
				AudioHub.play("ui_hover"))
		mouse_exited.connect(func() -> void: _hover = false)

	func _ready() -> void:
		texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
		var x := ARROW_X + ARROW + PAD if arrow else PAD
		var px := PX if arrow else PX_BIG
		_label = LevelPaper.ink(caption, px, Pal.SCAB, Rect2(x, TEXT_DY, size.x - x - PAD, size.y),
			HORIZONTAL_ALIGNMENT_CENTER)
		DocFont.apply(_label, px, true)
		_label.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		add_child(_label)

	func _process(_delta: float) -> void:
		queue_redraw()

	func lit() -> bool:
		return not locked and (has_focus() if MenuItemButton.by_keys else _hover)

	func _gui_input(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		var click := mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT
		if locked or not (click or e.is_action_pressed(&"ui_accept")):
			return
		accept_event()
		pressed.emit()

	func _draw() -> void:
		var on := lit()
		if on:
			draw_rect(Rect2(Vector2.ZERO, size).grow(-5), Color(Pal.SCAB, 0.18))
			draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), Pal.SCAB, false, 3.0)
		if arrow:
			var at := Rect2(ARROW_X, (size.y - ARROW) * 0.5, ARROW, ARROW).grow(ArrowButton.BLEED)
			draw_texture_rect(UiAssets.texture(&"ui_arrow_back_hover" if on else &"ui_arrow_back"), at, false)
