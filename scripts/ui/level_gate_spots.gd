# LevelGateSpots – układ B ekranu wyboru poziomu (makieta 21.12.2026): poziomy wybiera się klikiem w same bramy na
# ilustracji leja. Prostokąty bram z level-select.json (px ekranu 1920×1080, gen_level_select.py). Każda brama:
# pole kliknięcia + tabliczka z nazwą pod bramą (`void` 0,86, obrys 2 `ink`, Silkscreen 16).
# Stany (tylko Pal): zwykły – tabliczka `flesh`, bez narożników; najechany – narożniki 2 `bone-shade`, napis
# `bone-shade`; wybrany – narożniki 4 `bone` z cieniem `ink`, napis `bone`, obrys tabliczki `bone`. Zablokowany –
# kłódka (`level_glyph_locked`) na wejściu bramy, napis `???` `flesh-dark`. Bez ruchu (nic do ograniczania).
class_name LevelGateSpots
extends Control

signal picked(index: int)

const PAD := 14.0
const CORNER := 30.0
const LABEL_GAP := 28.0
const LABEL_H := 36.0
const LABEL_PAD := 12.0
const LOCK := 84.0
const FONT_PATH := "res://assets/fonts/BTSilkscreenPL.ttf"
const FALLBACK: Array = [[724, 168, 192, 312], [1256, 480, 128, 208], [912, 720, 80, 136]]

var _items: Array = []
var _rects: Array[Rect2] = []
var _doors: Array[Rect2] = []
var _names: Array[String] = []
var _sel := 0
var _hover := -1
var _spots: Array[Control] = []
var _font: Font


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(1920, 1080)


func set_items(items: Array, geo: Array, selected: int, names: Array[String]) -> void:
	_items = items
	_sel = selected
	_names = names
	_font = load(FONT_PATH) as Font
	for i in items.size():
		var g: Array = FALLBACK[i]
		var d: Array = []
		if i < geo.size():
			g = (geo[i] as Dictionary).get("gate", g)
			d = (geo[i] as Dictionary).get("door", [])
		var r := Rect2(float(g[0]), float(g[1]), float(g[2]), float(g[3]))
		_rects.append(r)
		_doors.append(Rect2(float(d[0]), float(d[1]), float(d[2]), float(d[3])) if d.size() == 4 else r)
		var s := Control.new()
		s.name = "Gate_%d" % (i + 1)
		s.mouse_filter = Control.MOUSE_FILTER_STOP
		s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		var lw := _label_w(i)
		var w := maxf(r.size.x + PAD * 2.0, lw)
		s.position = Vector2(r.get_center().x - w * 0.5, r.position.y - PAD).round()
		s.size = Vector2(w, r.size.y + PAD + LABEL_GAP + LABEL_H + 6.0).round()
		s.draw.connect(_draw_spot.bind(s, i))
		s.mouse_entered.connect(func() -> void: _set_hover(i))
		s.mouse_exited.connect(func() -> void:
			if _hover == i:
				_set_hover(-1))
		s.gui_input.connect(_on_input.bind(i))
		add_child(s)
		_spots.append(s)


func spot(i: int) -> Control:
	return _spots[i]


func select(i: int) -> void:
	_sel = i
	for s in _spots:
		s.queue_redraw()


func _set_hover(i: int) -> void:
	_hover = i
	for s in _spots:
		s.queue_redraw()


func _on_input(e: InputEvent, i: int) -> void:
	var mb := e as InputEventMouseButton
	if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		picked.emit(i)


func _locked(i: int) -> bool:
	return not bool((_items[i] as Dictionary).get("unlocked", true))


func _label(i: int) -> String:
	return "???" if _locked(i) else _names[i].to_upper()


func _label_w(i: int) -> float:
	var tw := _font.get_string_size(_label(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x if _font != null else 120.0
	return ceilf(tw + LABEL_PAD * 2.0)


func _draw_spot(s: Control, i: int) -> void:
	var sel := i == _sel
	var hov := i == _hover and not sel
	var lock := _locked(i)
	var r := Rect2(_rects[i].position - s.position, _rects[i].size).grow(PAD)
	if lock:
		var door := Rect2(_doors[i].position - s.position, _doors[i].size)
		var c := Vector2(door.get_center().x, door.end.y - door.size.y * 0.38)
		var tex := UiAssets.texture(&"level_glyph_locked", Vector2i(int(LOCK), int(LOCK)))
		s.draw_texture_rect(tex, Rect2((c - Vector2(LOCK, LOCK) * 0.5).round(), Vector2(LOCK, LOCK)), false)
	if sel or hov:
		_corners(s, r, Pal.BONE if sel else Pal.BONE_SHADE, 4.0 if sel else 2.0)
	# tabliczka z nazwą pod bramą
	var lw := _label_w(i)
	var lr := Rect2(Vector2(roundf(r.get_center().x - lw * 0.5), r.end.y - PAD + LABEL_GAP), Vector2(lw, LABEL_H))
	s.draw_rect(Rect2(lr.position + Vector2(4, 4), lr.size), Pal.INK)
	s.draw_rect(lr, Color(Pal.VOID, 0.86))
	s.draw_rect(lr.grow(-1), Pal.BONE if sel else Pal.INK, false, 2.0)
	var col := Pal.FLESH_DARK if lock else (Pal.BONE if sel else (Pal.BONE_SHADE if hov else Pal.FLESH))
	if _font != null:
		var base := Vector2(lr.position.x + LABEL_PAD, lr.position.y + LABEL_H * 0.5 + 6.0)
		s.draw_string(_font, base + Vector2(2, 2), _label(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, Pal.INK)
		s.draw_string(_font, base, _label(i), HORIZONTAL_ALIGNMENT_LEFT, -1, 16, col)


## Narożniki zaznaczenia (4 kąty, ramię CORNER), cień `ink` 3 px.
func _corners(s: Control, r: Rect2, col: Color, w: float) -> void:
	for pass_i in 2:
		var off := Vector2(3, 3) if pass_i == 0 else Vector2.ZERO
		var c := Pal.INK if pass_i == 0 else col
		for k in 4:
			var p := Vector2(r.position.x if k % 2 == 0 else r.end.x - w, r.position.y if k < 2 else r.end.y - w) + off
			var hx := p.x if k % 2 == 0 else p.x + w - CORNER
			var vy := p.y if k < 2 else p.y + w - CORNER
			s.draw_rect(Rect2(Vector2(hx, p.y), Vector2(CORNER, w)), c)
			s.draw_rect(Rect2(Vector2(p.x, vy), Vector2(w, CORNER)), c)
