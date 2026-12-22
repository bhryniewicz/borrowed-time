# CreditHourSign – miejsce na podpis na druku działu kadr (zamiast przycisku „złóż wniosek”, autor 22.12.2026).
# Dopóki nie zaznaczono warunku: przygaszona podpowiedź i odmowa. Gotowe: PODPISZ TUTAJ, pole lekko pulsuje; najechanie
# / fokus – pióro czeka na początku linii. `write()` – pióro kreśli podpis (grubość zależy od tempa), potem `finished`.
# „Ogranicz ruch” – podpis od razu, bez pióra i pulsu.
class_name CreditHourSign
extends Control

signal pressed
signal finished

const HINT_PX := 32
const HINT_OFF_PX := 23
const LINE_Y := 126.0  # nadrukowana linia (gen_credit_hour.py: SIGN)
const WRITE_S := 1.15
const REST_S := 0.16  # chwila między podpisem a pieczątką
const PULSE_S := 1.4
const QUILL := Vector2(150, 190)
const NIB := Vector2(8, 182)  # stalówka na grafice pióra
const START := Vector2(48, 96)
const PEN_THIN := 2.2
const PEN_THICK := 7.0
const STEPS := 14  # próbek na odcinek krzywej
## Pociągnięcia podpisu (px pola): duża litera z zawijasem, rząd fal, kreska nad i, podkreślenie.
const STROKES := [
	[Vector2(52, 98), Vector2(74, 52), Vector2(104, 22), Vector2(114, 40), Vector2(92, 82), Vector2(70, 118),
		Vector2(92, 122), Vector2(126, 88), Vector2(140, 74), Vector2(134, 104), Vector2(152, 106), Vector2(172, 76),
		Vector2(180, 82), Vector2(174, 106), Vector2(194, 102), Vector2(222, 34), Vector2(234, 20), Vector2(232, 48),
		Vector2(214, 104), Vector2(236, 102), Vector2(258, 76), Vector2(268, 82), Vector2(260, 108), Vector2(284, 98),
		Vector2(306, 84), Vector2(330, 98), Vector2(372, 76), Vector2(418, 54)],
	[Vector2(196, 58), Vector2(228, 54), Vector2(262, 48)],
	[Vector2(404, 116), Vector2(300, 128), Vector2(170, 134), Vector2(96, 142), Vector2(178, 144), Vector2(268, 140)],
]

var ready_to_sign := false:
	set(v):
		ready_to_sign = v
		mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if v else Control.CURSOR_FORBIDDEN
		_refresh()
var _t := -1.0  # < 0 – puste pole
var _sent := false
var _clock := 0.0
var _hover := false
var _path: Array = []  # [punkt, grubość, początek pociągnięcia]
var _hint: Label
var _quill: TextureRect


func _init() -> void:
	name = "Sign"
	focus_mode = Control.FOCUS_ALL
	_path = _sample()
	mouse_entered.connect(func() -> void:
		_hover = true
		if ready_to_sign and _t < 0.0:
			AudioHub.play("ui_hover")
		_refresh())
	mouse_exited.connect(func() -> void:
		_hover = false
		_refresh())
	focus_entered.connect(_refresh)
	focus_exited.connect(_refresh)


func _ready() -> void:
	_hint = LevelPaper.ink("", HINT_PX, Pal.SCAB, Rect2(0, 60, size.x, 60), HORIZONTAL_ALIGNMENT_CENTER)
	_hint.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_hint)
	_quill = UiAssets.boxed(&"credit_hour_quill", QUILL)
	_quill.size = QUILL
	_quill.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_quill)
	ready_to_sign = false


func write() -> void:
	_t = WRITE_S if Settings.reduce_motion else 0.0
	_sent = false
	if not Settings.reduce_motion:
		AudioHub.play("brush_stroke")
	_refresh()


func clear() -> void:
	_t = -1.0
	_refresh()


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if (mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT) or e.is_action_pressed(&"ui_accept"):
		accept_event()
		pressed.emit()


func _process(delta: float) -> void:
	_clock += delta
	if _t >= 0.0 and not _sent:
		_t += delta
		if _t >= WRITE_S + REST_S:
			_sent = true
			finished.emit()
		_refresh()
	elif _t < 0.0 and ready_to_sign and not Settings.reduce_motion:
		queue_redraw()


func _lit() -> bool:
	return _t < 0.0 and (_hover or has_focus())


func _refresh() -> void:
	if _hint == null:
		return
	_hint.visible = _t < 0.0
	_hint.text = tr("UI_CREDIT_SIGN_HERE" if ready_to_sign else "UI_CREDIT_SIGN_FIRST")
	DocFont.apply(_hint, HINT_PX if ready_to_sign else HINT_OFF_PX, ready_to_sign)
	_hint.add_theme_color_override(&"font_color", Pal.SCAB if ready_to_sign else Pal.FLESH_DARK)
	var writing := _t >= 0.0 and _t < WRITE_S and not Settings.reduce_motion
	_quill.visible = writing or (_lit() and ready_to_sign)
	var nib: Vector2 = _path[_count()][0] if writing else START
	_quill.position = (nib - NIB).round()
	queue_redraw()


## Ile próbek krzywej już narysowano (pióro przyspiesza i zwalnia).
func _count() -> int:
	var k := clampf(_t / WRITE_S, 0.0, 1.0)
	return mini(_path.size() - 1, int(lerpf(k, smoothstep(0.0, 1.0, k), 0.5) * (_path.size() - 1)))


func _draw() -> void:
	if _t < 0.0:
		if ready_to_sign:
			var a := 0.16
			if _lit():
				a = 0.28
			elif not Settings.reduce_motion:
				a = lerpf(0.06, 0.20, 0.5 - 0.5 * cos(TAU * _clock / PULSE_S))
			draw_rect(Rect2(Vector2.ZERO, size).grow(-5), Color(Pal.SCAB, a))
		if _lit():
			draw_rect(Rect2(1, 1, size.x - 2, size.y - 2), Pal.SCAB if ready_to_sign else Pal.FLESH_DARK, false, 2.0)
		return
	for i in range(1, _count() + 1):
		var w := float(_path[i][1])
		if not bool(_path[i][2]):
			draw_line(_path[i - 1][0], _path[i][0], Pal.VOID, w, true)
		draw_circle(_path[i][0], w * 0.5, Pal.VOID, true, -1.0, true)


## Krzywe Catmulla-Roma przez punkty; pióro w dół dociska (grubiej), w górę i na końcach odpuszcza.
static func _sample() -> Array:
	var out: Array = []
	for pts: Array in STROKES:
		var n := pts.size()
		var w := PEN_THIN
		for i in n - 1:
			var a: Vector2 = pts[maxi(0, i - 1)]
			var d: Vector2 = pts[mini(n - 1, i + 2)]
			var p0: Vector2 = pts[i]
			var p1: Vector2 = pts[i + 1]
			for j in STEPS:
				var u := float(j) / STEPS
				var p := p0.cubic_interpolate(p1, a, d, u)
				var q := p0.cubic_interpolate(p1, a, d, u + 1.0 / STEPS)
				var down := clampf((q - p).normalized().y * 0.5 + 0.5, 0.0, 1.0)
				w = lerpf(w, lerpf(PEN_THIN, PEN_THICK, down * down), 0.25)
				var along := (float(i) + u) / float(n - 1)
				out.append([p, w * clampf(minf(along, 1.0 - along) * 12.0 + 0.4, 0.4, 1.0), i == 0 and j == 0])
	return out
