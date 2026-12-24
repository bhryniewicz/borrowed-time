# AbandonForm – druk „Zerwanie zlecenia” (REZYGNACJA R-1): potwierdzenie porzucenia zapisanego zlecenia, arkusz z tej
# samej rodziny co druk działu umów (CreditHourForm): papier `form_abandon` (art/v3/gen_abandon_form.py), tekst pismem
# maszynowym (DocFont). Z lewej jedno zdanie skutku na linijkach, z prawej pole stempla z bladym napisem PORZUĆ ZLECENIE
# (jak ZBUDUJ na drukach Maszyn). Klik w pole = stempel porzucenia (`stamp_abandoned`); odcisk zostaje i dopiero
# wtedy idzie odpowiedź.
# Powrót: okrągła strzałka w rogu jak na innych ekranach menu (fokus na start), klik poza drukiem albo Esc.
# „Ogranicz ruch” – druk i odcisk od razu, bez stempla i drgań. Nic nie liczy i nie woła GameAPI.
#   AbandonForm.ask(self) → sygnał `answered(yes)`. Powrót zdejmuje druk; po „tak” druk zostaje
#   pod następnym ekranem (woła go wołający; gdy start się nie uda – niech go zwolni).
class_name AbandonForm
extends MenuPlateScreen

signal answered(yes: bool)

const ART := &"form_abandon"
const SIZE := Vector2(880, 400)  # gen_abandon_form.py: SIZE, LINES, FIELD
const HEAD := Rect2(36, 31, 814, 24)
const TITLE := Rect2(36, 84, 814, 48)
const TEXT_X := 36.0
const TEXT_W := 482.0
const LINE_Y := 206.0  # górna linijka treści; dwa wiersze stoją na środku wysokości pola stempla
const LINE_H := 46.0
const FIELD := Rect2(554, 170, 296, 164)
const TITLE_PX := 46
const BODY_PX := 26
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const DIM_A := 0.84
const SLIDE_S := 0.34
const STAMP := &"stamp_abandoned"
const STAMP_PAD := 8.0
const STAMP_DEG := -5.0
const TOOL := Vector2(190, 261)
const TOOL_FOOT := 28.0
const TOOL_FALL := 230.0
const HINT_PX := 24
const HINT_MIN_PX := 16
const REST_S := 0.45  # odcisk widać, zanim druk odpowie

var back: ArrowButton
var seal: Seal
var _sheet: Control
var _imprint: TextureRect
var _tool: TextureRect
var _stamp_t := -1.0  # < 0 – bez stempla
var _hit := false
var _done := false


static func ask(parent: Control) -> AbandonForm:
	var f := AbandonForm.new()
	f.name = "Confirm"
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
	if not _dim.gui_input.is_connected(_on_outside):
		_dim.gui_input.connect(_on_outside)
	var tex := UiAssets.texture(ART, Vector2i(SIZE))
	var shade := LevelPaper.art(tex, Rect2(SHADOW, SIZE))
	shade.self_modulate = Color(Pal.VOID, SHADOW_A)
	_sheet.add_child(shade)
	_sheet.add_child(LevelPaper.art(tex, Rect2(Vector2.ZERO, SIZE)))
	_band(tr("UI_FORM_COMPANY"), HORIZONTAL_ALIGNMENT_LEFT)
	_band(tr("UI_MENU_ABANDON_NO"), HORIZONTAL_ALIGNMENT_RIGHT)
	var title := LevelPaper.ink(tr("UI_MENU_ABANDON_TITLE"), TITLE_PX, Pal.INK, TITLE)
	title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	DocFont.apply(title, TITLE_PX)
	_sheet.add_child(title)
	_build_body()
	seal = Seal.new(FIELD)
	seal.pressed.connect(_abandon)
	_sheet.add_child(seal)
	_build_stamp()
	back = ArrowButton.back()
	back.pressed.connect(_go_back)
	_plate.add_child(back)
	ring([back, seal] as Array[Control], back)


## Napis na bordowym pasku (Silkscreen 16, jak na wszystkich drukach).
func _band(s: String, align: HorizontalAlignment) -> void:
	var l := LevelPaper.ink(s, 16, Pal.BONE, HEAD, align)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_sheet.add_child(l)


## Zdanie skutku: każdy wiersz stoi na swojej linijce nadruku.
func _build_body() -> void:
	var l := LevelPaper.body(tr("UI_MENU_ABANDON_BODY").replace(". ", ".\n"), Pal.VOID, Rect2())
	var row := DocFont.apply(l, BODY_PX).get_height(BODY_PX)
	l.add_theme_constant_override(&"line_spacing", roundi(LINE_H - row))
	l.position = Vector2(TEXT_X, roundf(LINE_Y + 1.0 + (LINE_H - row) * 0.5))
	l.size = Vector2(TEXT_W, LINE_H * 2.0)
	_sheet.add_child(l)


func _build_stamp() -> void:
	_imprint = LevelPaper.stamp(FIELD.grow(-STAMP_PAD), STAMP_DEG, STAMP)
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


## Klik w przyciemnienie obok papieru = powrót.
func _on_outside(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	if not _sheet.get_global_rect().has_point(_dim.get_global_transform() * mb.position):
		_go_back()


func _abandon() -> void:
	if _stamp_t >= 0.0:
		return
	back.disabled = true
	seal.locked = true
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


## Przyciemnienie na cały ekran i strzałka zanikają, druk zjeżdża z góry („Ogranicz ruch” – sam zanik).
func _place() -> void:
	var e := 1.0 - pow(1.0 - _t, 3.0)
	_dim.color.a = _dim_a * e
	_plate.position = ((size - DESIGN) * 0.5).floor()
	back.position = SettingsScreen.back_at(size)
	back.modulate.a = e
	var up := 0.0 if Settings.reduce_motion else roundf((_home().y + SIZE.y + SHADOW.y) * (1.0 - e))
	_sheet.position = _home() - Vector2(0, up)
	_sheet.modulate.a = e if Settings.reduce_motion else 1.0


## Stempel jak na innych drukach (czasy SurvivorForm): spada, stoi, odskakuje i odsłania odcisk.
func _apply_stamp() -> void:
	var still := Settings.reduce_motion
	var up_at := SurvivorForm.FALL_S + SurvivorForm.HOLD_S
	if not _hit and _stamp_t >= SurvivorForm.FALL_S:
		_hit = true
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
	_tool.position = (FIELD.get_center() - Vector2(TOOL.x * 0.5, TOOL.y - TOOL_FOOT) + Vector2(0, dy)).round()
	_tool.modulate.a = a


## Pole stempla (przerywana ramka jest nadrukiem papieru): blady napis, co się tu podbija. Wskazane (mysz albo fokus
## z klawiatury) – grubsza ramka jak na arkuszach wyboru (SurvivorForm.draw_field) i ciemny napis; od podbicia puste.
class Seal:
	extends Control

	signal pressed

	var locked := false:
		set(v):
			locked = v
			mouse_default_cursor_shape = Control.CURSOR_ARROW if v else Control.CURSOR_POINTING_HAND
	var _hover := false

	func _init(r: Rect2) -> void:
		name = "Seal"
		position = r.position
		size = r.size
		focus_mode = Control.FOCUS_ALL
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		mouse_entered.connect(func() -> void:
			_hover = true
			if not locked:
				AudioHub.play("ui_hover"))
		mouse_exited.connect(func() -> void: _hover = false)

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
		if locked:
			return
		if lit():
			SurvivorForm.draw_field(self)
		var f := DocFont.BOLD
		var s := tr("UI_PAUSE_ABANDON")
		var px := HINT_PX
		while px > HINT_MIN_PX and _text_w(f, s, px) > size.x - 24.0:
			px -= 1
		var at := Vector2((size.x - _text_w(f, s, px)) * 0.5, (size.y + f.get_ascent(px) - f.get_descent(px)) * 0.5)
		draw_string(f, at.round(), s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Pal.BLOOD if lit() else Pal.FLESH_DARK)

	static func _text_w(f: Font, s: String, px: int) -> float:
		return f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
