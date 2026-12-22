# LevelOrderReveal – pierwszy raz odblokowany druk zlecenia (LevelOrderForm): z pustego formularza robi się wypełniony.
#   1. `with_lock` (poziom 2 i 3): kłódka drży, pałąk odskakuje, kłódka spada z druku,
#   2. zdjęcie maluje się pędzlem (LevelPhotoPaint), potem wsiąka w nie czerwień poziomu,
#   3. pod koniec malowania maszyna wypisuje tytuł, opis i rekord (LevelTypewriter).
# `skip()` – od razu gotowy druk. „Ogranicz ruch” – samo przenikanie. Tylko wygląd.
class_name LevelOrderReveal
extends Node

const LOCK_S := 1.15  # od pierwszego drgnięcia do początku malowania
const SHAKE_S := 0.05
const POP := 1.14
const FALL_AT := 0.62
const FALL_S := 0.42
const FALL := 420.0
const FALL_DEG := 48.0
const LINES_S := 0.3
const GROUND_S := 0.16
const FADE_S := 0.4  # „Ogranicz ruch”

var _form: LevelOrderForm
var _tw: Tween
var _lock_tw: Tween
var _stage: LevelPhotoPaint
var _writer: LevelTypewriter
var _wait := 2  # zdjęcie i tekst


func _init(form: LevelOrderForm) -> void:
	name = "Reveal"
	_form = form


func start(delay_s: float, with_lock: bool) -> void:
	_tw = create_tween()
	if Settings.reduce_motion:
		_fade(with_lock)
		return
	LevelTypewriter.blank(_form.texts)
	_tw.tween_interval(delay_s)
	if with_lock:
		_tw.tween_callback(_open_lock)
		_tw.tween_interval(LOCK_S)
	_tw.tween_property(_form.ground, "modulate:a", 1.0, GROUND_S).from(0.0)
	_tw.tween_callback(_paint)
	_form.ground.modulate.a = 0.0


func skip() -> void:
	_finish()


func _fade(with_lock: bool) -> void:
	var shown: Array[CanvasItem] = [_form.ground, _form.photo]
	shown.append_array(_form.texts)
	var gone: Array[CanvasItem] = [_form.blank_photo, _form.blank_lines]
	if with_lock:
		gone.append(_form.lock)
	_form.photo.visible = true
	_tw.set_parallel(true)
	for c in shown:
		_tw.tween_property(c, "modulate:a", 1.0, FADE_S).from(0.0)
	for c in gone:
		_tw.tween_property(c, "modulate:a", 0.0, FADE_S)
	_tw.chain().tween_callback(_finish)


func _open_lock() -> void:
	var lock := _form.lock
	var home := lock.position
	AudioHub.play("folder_locked")
	_lock_tw = create_tween()
	for d: float in [-6.0, 6.0, -5.0, 5.0, 0.0]:
		_lock_tw.tween_property(lock, "position:x", home.x + d, SHAKE_S)
	_lock_tw.tween_callback(_snap_open)
	_lock_tw.tween_property(lock, "scale", Vector2.ONE, 0.16).from(Vector2.ONE * POP)
	_lock_tw.tween_interval(maxf(0.0, FALL_AT - 5.0 * SHAKE_S - 0.16))
	_lock_tw.set_parallel(true)
	_lock_tw.tween_property(lock, "position:y", home.y + FALL, FALL_S).set_trans(Tween.TRANS_QUAD) \
		.set_ease(Tween.EASE_IN)
	_lock_tw.tween_property(lock, "rotation_degrees", FALL_DEG, FALL_S)
	_lock_tw.tween_property(lock, "modulate:a", 0.0, FALL_S * 0.4).set_delay(FALL_S * 0.6)


## Pałąk odskakuje: ta sama kłódka, wyższa o wystający pałąk – korpus zostaje na miejscu.
func _snap_open() -> void:
	AudioHub.play("ui_lock")
	var px := Vector2(UiAssets.frame_size(&"level_glyph_open", Vector2i(84, 96))) * LevelOrderForm.LOCK_K
	var lock := _form.lock
	lock.texture = UiAssets.texture(&"level_glyph_open", Vector2i(84, 96))
	lock.position.y -= px.y - lock.size.y
	lock.size = px
	lock.pivot_offset = px * 0.5


func _paint() -> void:
	var photo := _form.photo
	_form.blank_photo.visible = false
	(photo.material as ShaderMaterial).set_shader_parameter(&"amount", 0.0)
	_stage = LevelPhotoPaint.new()
	_stage.name = "Paint"
	_stage.position = photo.position
	_stage.size = photo.size
	photo.add_sibling(_stage)
	_stage.ui_cue.connect(_type)
	_stage.finished.connect(_painted)
	_stage.paint_photo(_form.art_id, photo.texture)


func _painted() -> void:
	_stage.queue_free()
	_stage = null
	_form.photo.visible = true
	_form.soak()
	_step_done()


func _type() -> void:
	create_tween().tween_property(_form.blank_lines, "modulate:a", 0.0, LINES_S)
	_writer = LevelTypewriter.new(_form.texts)
	_form.texts[0].get_parent().add_child(_writer)
	_writer.finished.connect(_step_done)


func _step_done() -> void:
	_wait -= 1
	if _wait == 0:
		_finish()


func _finish() -> void:
	for t: Tween in [_tw, _lock_tw]:
		if t != null:
			t.kill()
	if _stage != null:
		_stage.queue_free()
	if _writer != null:
		_writer.queue_free()
	for l in _form.texts:
		l.visible_characters = -1
		l.modulate.a = 1.0
	_form.settle()
	queue_free()
