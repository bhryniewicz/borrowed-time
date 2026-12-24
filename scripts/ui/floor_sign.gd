# FloorSign – podpis piętra na polu gry (makieta 24.12.2026): pas otwiera się, napis wjeżdża z lewej, stoi i wyjeżdża
# w prawo. `play("Piętro −2", "Czyściec")` → `finished`. Nie zatrzymuje myszy ani piasku. „Ogranicz ruch” – bez jazdy.
class_name FloorSign
extends Control

signal finished

const HEIGHT := 212.0
const IN_S := 0.4
const HOLD_S := 1.7
const OUT_S := 0.3
const SLIDE := 260.0
const DIM_A := 0.88
const LINE_W := 4.0
const LINE_PX := 34
const NAME_PX := 96

var _t := -1.0
var _band: Control
var _text: VBoxContainer
var _line: Label
var _name: Label


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band = Control.new()
	_band.clip_contents = true
	_band.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_band.draw.connect(_draw_band)
	add_child(_band)
	_text = UiBits.vbox(0)
	_line = ChoiceFullscreen.head_label("", LINE_PX, Pal.FLESH)
	_name = ChoiceFullscreen.head_label("", NAME_PX, Pal.BONE)
	_text.add_child(_line)
	_text.add_child(_name)
	_band.add_child(_text)
	visible = false


func play(line: String, title: String) -> void:
	_line.text = line
	_name.text = title
	_t = 0.0
	visible = true
	_place()


func _process(delta: float) -> void:
	if _t < 0.0:
		return
	_t += delta
	if _t >= IN_S + HOLD_S + OUT_S:
		_t = -1.0
		visible = false
		finished.emit()
		return
	_place()


func _place() -> void:
	var into := 1.0
	var out := 0.0
	if not Settings.reduce_motion:
		into = 1.0 - pow(1.0 - clampf(_t / IN_S, 0.0, 1.0), 3.0)
		out = pow(clampf((_t - IN_S - HOLD_S) / OUT_S, 0.0, 1.0), 2.0)
	var h := roundf(HEIGHT * into * (1.0 - out))
	_band.position = Vector2(0, roundf((size.y - h) * 0.5))
	_band.size = Vector2(size.x, h)
	_text.size.x = size.x
	_text.position = Vector2(roundf(SLIDE * (into - 1.0 + out)), roundf((h - _text.get_minimum_size().y) * 0.5))
	_text.modulate.a = into * (1.0 - out)
	_band.queue_redraw()


func _draw_band() -> void:
	var s := _band.size
	_band.draw_rect(Rect2(Vector2.ZERO, s), Color(Pal.VOID_DEEP, DIM_A))
	for y: float in [0.0, s.y - LINE_W]:
		_band.draw_rect(Rect2(0, y, s.x, LINE_W), Pal.BLOOD)
