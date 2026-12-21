# LevelCaseCard – teczka jednego Kręgu na tablicy Kręgów (wybór poziomu, układ D, krok 1).
# Otwarta: numer na zakładce, zdjęcie (mini art `circle_art_<n>`), nazwa i trzy pola na pieczątki (po jednym na
# poziom; zamknięty poziom = odcisk `undevil_stamp`). Zaplombowana: ciemna teczka przewiązana sznurem, kłódka i `????`
# – bez obrazka i nazwy. Najechana: +6 px w górę, obrys `bone-shade` 3. Klik: `picked` albo szarpnięcie kłódki.
class_name LevelCaseCard
extends Control

signal picked(circle: int)

const SIZE := Vector2(340, 388)
const ART := Rect2(20, 52, 300, 169)
const FIELD := 88.0
const LIFT := 6.0
const LOCK := 84.0
const SEALED_DIM := 0.72  # zaplombowane w cieniu – otwarta teczka świeci jako jedyna

var circle := 1
var open := false
var _body: Control
var _edge: Control
var _lock: TextureRect
var _hover := false


## `closed` – numery zamkniętych poziomów tego Kręgu (1…3).
func setup(p_circle: int, p_open: bool, closed: Array[int]) -> void:
	circle = p_circle
	open = p_open
	name = "Case_%d" % circle
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_STOP
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if open else Control.CURSOR_ARROW
	_body = _layer(self)
	var back := LevelPaper.backing(&"level_folder" if open else &"level_folder_sealed", SIZE)
	if not open:
		back.modulate = Color(SEALED_DIM, SEALED_DIM, SEALED_DIM)
	_body.add_child(back)
	_body.add_child(LevelPaper.ink(LevelPaper.circle_part(circle, 0), 16, Pal.VOID if open else Pal.FLESH_DARK,
		Rect2(26, 10, 126, 20)))
	if open:
		_build_open(closed)
	else:
		_build_sealed()
	_edge = _layer(_body)
	_edge.draw.connect(func() -> void:
		if _hover:
			LevelPaper.outline(_edge, Rect2(Vector2.ZERO, SIZE).grow(7), Pal.BONE_SHADE, 3.0))
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))


func _layer(parent: Node) -> Control:
	var c := Control.new()
	c.size = SIZE
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


func _build_open(closed: Array[int]) -> void:
	_body.add_child(LevelPaper.rect(Rect2(ART.position + Vector2(3, 5), ART.size).grow(6), Color(Pal.INK, 0.5)))
	_body.add_child(LevelPaper.rect(ART.grow(6), Pal.BONE_SHADE))
	_body.add_child(LevelPaper.rect(ART.grow(1), Pal.INK))
	_body.add_child(LevelPaper.art(LevelPaper.scaled(StringName("circle_art_%d" % circle), Vector2i(ART.size)), ART))
	_body.add_child(LevelPaper.ink(LevelPaper.circle_part(circle, 1), 32, Pal.INK, Rect2(20, 238, 300, 36)))
	for n: int in [1, 2, 3]:
		var r := Rect2(20 + (n - 1) * 106, 282, FIELD, FIELD)
		_body.add_child(LevelPaper.rect(r, Color(Pal.VOID, 0.35)))
		_body.add_child(LevelPaper.rect(r.grow(-2), Color(Pal.BONE_SHADE, 0.55)))
		if closed.has(n):
			var s := LevelPaper.art(LevelPaper.scaled(&"undevil_stamp", Vector2i(96, 96)), r.grow(4))
			s.pivot_offset = s.size * 0.5
			s.rotation_degrees = [-9.0, 6.0, -4.0][n - 1]
			_body.add_child(s)
		else:
			_body.add_child(LevelPaper.ink(CharBits.to_roman(n), 32, Pal.FLESH_DARK,
				Rect2(r.position + Vector2(0, 26), Vector2(FIELD, 36)), HORIZONTAL_ALIGNMENT_CENTER))


func _build_sealed() -> void:
	_lock = LevelPaper.art(UiAssets.texture(&"level_glyph_locked", Vector2i(84, 84)),
		Rect2(170 - LOCK * 0.5, 152 - LOCK * 0.5, LOCK, LOCK))
	_lock.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_body.add_child(_lock)
	_body.add_child(LevelPaper.ink(tr("UI_LEVEL_UNKNOWN"), 32, Pal.VOID, Rect2(58, 266, 224, 36),
		HORIZONTAL_ALIGNMENT_CENTER))


func _set_hover(on: bool) -> void:
	_hover = on and open
	_body.position.y = -LIFT if _hover else 0.0
	if _hover:
		AudioHub.play("ui_hover")
	_edge.queue_redraw()


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	accept_event()
	if open:
		AudioHub.play("ui_click")
		picked.emit(circle)
	else:
		LevelPaper.jolt(_lock)
