# CreditsRoll – napisy końcowe po scenie „NEW CIRCLE UNLOCKED” (Z17, D211). Pełnoekranowa nakładka nad ekranem
# końca gry: tło `void`, kolumna 960 px na środku – `CREDITS` (Grenze Gotisch `bone` + kreska `blood`), lista twórców
# (CreditsScreen.fill, wyśrodkowana) i na końcu `THE CIRCLE TURNS AGAIN`; kolumna jedzie w górę ROLL_PX_S px/s
# (całe piksele). Tabliczka CONTINUE (PlaqueButton, prawy dolny róg) jest cały czas – koniec przewijania albo
# klik = `finished` (ekran końca gry woła wtedy `continue_end`). Enter / Esc – jak CONTINUE.
# „Ogranicz ruch”: bez przewijania – lista stoi na środku, CONTINUE w fokusie.
class_name CreditsRoll
extends Control

signal finished

const COL_W := 960
const TITLE_PX := 72
const END_PX := 40
const ROLL_PX_S := 48.0
const START_Y := 1080.0

var _col: VBoxContainer
var _y := START_Y
var _done := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	MenuBits.backdrop(self, Pal.VOID)
	var clip := Control.new()
	clip.name = "Clip"
	clip.clip_contents = true
	clip.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(clip)
	_col = UiBits.vbox(14)
	_col.name = "Roll"
	_col.custom_minimum_size = Vector2(COL_W, 0)
	clip.add_child(_col)
	var t := MenuBits.gothic(ScreenBanner.title_case(tr("UI_CREDITS_TITLE")), TITLE_PX, Pal.BONE)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_col.add_child(t)
	var bar := ColorRect.new()
	bar.color = Pal.BLOOD
	bar.custom_minimum_size = Vector2(240, 4)
	bar.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_child(bar)
	_gap(24)
	CreditsScreen.fill(_col, true)
	_gap(48)
	var last := tr("UI_CREDITS_ROLL_END")
	var end := MenuBits.gothic(last.left(1) + last.substr(1).to_lower(), END_PX, Pal.BONE_SHADE)
	end.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_col.add_child(end)
	var go := ArrowButton.forward("UI_CONTINUE_CAPS")
	go.name = "Continue"
	go.position = Vector2(1920 - 64, 1080 - 48) - go.size
	go.pressed.connect(_finish)
	add_child(go)
	ScreenFit.mark(go, &"end", &"end")
	ScreenFit.attach(self)
	go.grab_focus.call_deferred()
	_layout.call_deferred()


func _gap(h: int) -> void:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0, h)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_col.add_child(g)


func _layout() -> void:
	if _col == null:
		return
	_col.size = Vector2(COL_W, _col.get_combined_minimum_size().y)
	var x := roundf((size.x - COL_W) * 0.5)
	if Settings.reduce_motion:
		_col.position = Vector2(x, roundf(maxf(48.0, (size.y - _col.size.y) * 0.5)))
	else:
		_col.position = Vector2(x, roundf(_y))


func _process(delta: float) -> void:
	if _done or Settings.reduce_motion or _col == null:
		return
	_y -= ROLL_PX_S * minf(delta, 0.25)
	_layout()
	if _y + _col.size.y < 0.0:
		_finish()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") or event.is_action_pressed(&"ui_accept"):
		get_viewport().set_input_as_handled()
		_finish()


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()
