# CharEnterCurtain – zasłona po zatwierdzeniu postaci: kolor i motyw postaci zalewają cały ekran, potem czerń
# (shaders/char_enter_curtain.gdshader, DUR_S). Klik albo klawisz (skip) – od razu czerń i `finished`.
# „Ogranicz ruch” – krótkie ściemnienie. Po `finished` zostaje pełna czerń; zwalnia ją ekran. Tylko wygląd.
class_name CharEnterCurtain
extends ColorRect

signal finished

const SHADER := preload("res://shaders/char_enter_curtain.gdshader")
const DUR_S := 0.75
const FADE_S := 0.2
const Z := 60  # nad sztandarem (20)

var _mat: ShaderMaterial
var _tw: Tween
var _done := false


func _init() -> void:
	name = "ConfirmCurtain"
	z_index = Z
	mouse_filter = Control.MOUSE_FILTER_STOP
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_mat = ShaderMaterial.new()
	_mat.shader = SHADER
	_mat.set_shader_parameter(&"ink", Pal.INK)
	material = _mat


func play(char_id: String) -> void:
	CharEnterFx.apply_colors(_mat, char_id, false)
	_mat.set_shader_parameter(&"mask", CharEnterFx.motif(char_id, false))
	_mat.set_shader_parameter(&"fade_only", Settings.reduce_motion)
	_set_progress(0.0)
	_tw = create_tween()
	_tw.tween_method(_set_progress, 0.0, 1.0, FADE_S if Settings.reduce_motion else DUR_S)
	_tw.tween_callback(skip)


func skip() -> void:
	if _done:
		return
	_done = true
	if _tw != null:
		_tw.kill()
	_set_progress(1.0)
	finished.emit()


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed:
		accept_event()
		skip()


func _set_progress(v: float) -> void:
	_mat.set_shader_parameter(&"progress", v)
