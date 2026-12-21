# LevelLift – układ C ekranu wyboru poziomu (makieta 21.12.2026): winda firmy Undevil Inc. po prawej stronie.
# Pionowy szyb z prowadnicami, kabina z kratą na linach, trzy przystanki (poziomy 1–3); przy każdym tabliczka
# przystanku (glif 1 / 2 / 3 czaszki albo kłódka, numer `I-n`, nazwa poziomu). Pod trzecim przystankiem szyb
# zaplombowany (paski 45°) – niższe Kręgi II–IX tylko zasugerowane. Nad szybem wskaźnik piętra (3 lampki).
# Klik w tabliczkę albo w szyb na wysokości przystanku → `picked`; kabina zjeżdża (RIDE_S na przystanek, sinus);
# „Ogranicz ruch” – od razu na miejscu. Chrome UI: płaskie prostokąty, tylko Pal, obrys `ink`, twarde cienie.
class_name LevelLift
extends Control

signal picked(index: int)

const PLAQUE := Vector2(316, 100)
const GAP := 28.0
const SHAFT_W := 168.0
const HEAD_H := 56.0
const STOP_Y: Array[float] = [190.0, 410.0, 630.0]  # środki przystanków (lokalnie)
const SHAFT_END := 744.0
const SEAL_H := 92.0
const CAB := Vector2(124, 150)
const RIDE_S := 0.42  # czas zjazdu o jeden przystanek
const GLYPH := 84.0

var _items: Array = []
var _names: Array[String] = []
var _sel := 0
var _hover := -1
var _cab_y := 0.0
var _tw: Tween
var _stops: Array[Control] = []
var _shaft: Control
var _sealed_l: Label


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = Vector2(PLAQUE.x + GAP + SHAFT_W, SHAFT_END + SEAL_H + 8.0)
	custom_minimum_size = size


func set_items(items: Array, selected: int, names: Array[String]) -> void:
	_items = items
	_names = names
	_sel = selected
	_cab_y = STOP_Y[selected]
	_shaft = Control.new()
	_shaft.name = "Shaft"
	_shaft.position = Vector2(PLAQUE.x + GAP, 0)
	_shaft.size = Vector2(SHAFT_W, size.y)
	_shaft.mouse_filter = Control.MOUSE_FILTER_STOP
	_shaft.draw.connect(_draw_shaft)
	_shaft.gui_input.connect(_on_shaft_input)
	add_child(_shaft)
	for i in items.size():
		_stops.append(_make_stop(i))
	_sealed_l = _silk(tr("UI_LEVEL_SEALED"), 16, Pal.FLESH_DARK)
	_sealed_l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	_sealed_l.size = Vector2(PLAQUE.x, 24)
	_sealed_l.position = Vector2(0, SHAFT_END + SEAL_H * 0.5 - 12.0)
	add_child(_sealed_l)
	var head := _silk(tr("UI_LEVEL_LIFT"), 16, Pal.FLESH)
	head.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	head.size = Vector2(PLAQUE.x, 24)
	head.position = Vector2(0, HEAD_H * 0.5 - 10.0)
	add_child(head)


func stop(i: int) -> Control:
	return _stops[i]


func select(i: int) -> void:
	var from := _cab_y
	_sel = i
	_redraw()
	if _tw != null:
		_tw.kill()
	if Settings.reduce_motion or not is_inside_tree():
		_cab_y = STOP_Y[i]
		_shaft.queue_redraw()
		return
	var d := RIDE_S * maxf(0.6, absf(STOP_Y[i] - from) / (STOP_Y[1] - STOP_Y[0]))
	_tw = create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	_tw.tween_method(_set_cab, from, STOP_Y[i], d)


func _set_cab(y: float) -> void:
	_cab_y = y
	_shaft.queue_redraw()


func _locked(i: int) -> bool:
	return not bool((_items[i] as Dictionary).get("unlocked", true))


func _redraw() -> void:
	for s in _stops:
		s.queue_redraw()
	_shaft.queue_redraw()


# --- tabliczki przystanków ---

func _make_stop(i: int) -> Control:
	var s := Control.new()
	s.name = "Stop_%d" % (i + 1)
	s.position = Vector2(0, STOP_Y[i] - PLAQUE.y * 0.5)
	s.size = PLAQUE + Vector2(GAP, 0)
	s.mouse_filter = Control.MOUSE_FILTER_STOP
	s.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	s.draw.connect(_draw_stop.bind(s, i))
	s.mouse_entered.connect(func() -> void:
		_hover = i
		_redraw())
	s.mouse_exited.connect(func() -> void:
		if _hover == i:
			_hover = -1
			_redraw())
	s.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			s.accept_event()
			picked.emit(i))
	var lock := _locked(i)
	var gid: StringName = &"level_glyph_locked" if lock else StringName("level_glyph_%d" % (i + 1))
	var g := TextureRect.new()
	g.texture = UiAssets.texture(gid, Vector2i(int(GLYPH), int(GLYPH)))
	g.position = Vector2(10, roundf((PLAQUE.y - GLYPH) * 0.5))
	g.size = Vector2(GLYPH, GLYPH)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	s.add_child(g)
	var num := _silk("I-%d" % (i + 1), 16, Pal.FLESH)
	num.position = Vector2(GLYPH + 24, 22)
	s.add_child(num)
	var nm := _silk("???" if lock else _names[i], 24, Pal.FLESH_DARK if lock else Pal.BONE, true)
	nm.name = "Name"
	nm.position = Vector2(GLYPH + 24, 48)
	s.add_child(nm)
	add_child(s)
	return s


func _draw_stop(s: Control, i: int) -> void:
	var sel := i == _sel
	var hov := i == _hover and not sel
	var r := Rect2(Vector2.ZERO, PLAQUE)
	s.draw_rect(Rect2(r.position + Vector2(6, 6), r.size), Pal.INK)
	s.draw_rect(r, Color(Pal.VOID, 0.86))
	var edge := Pal.BONE if sel else (Pal.BONE_SHADE if hov else Pal.INK)
	s.draw_rect(r.grow(-1.5), edge, false, 3.0)
	# łącznik tabliczki z szybem (wybrany – `bone`)
	var cy := roundf(PLAQUE.y * 0.5)
	s.draw_rect(Rect2(Vector2(PLAQUE.x, cy - 1), Vector2(GAP, 6)), Pal.INK)
	s.draw_rect(Rect2(Vector2(PLAQUE.x, cy - 3), Vector2(GAP, 4)), Pal.BONE if sel else Pal.PANEL)


# --- szyb i kabina ---

func _on_shaft_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or not mb.pressed or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	for i in STOP_Y.size():
		if absf(mb.position.y - STOP_Y[i]) < CAB.y * 0.5:
			_shaft.accept_event()
			picked.emit(i)
			return


func _draw_shaft() -> void:
	var w := SHAFT_W
	var top := HEAD_H
	var body := Rect2(Vector2(0, top), Vector2(w, SHAFT_END - top))
	_shaft.draw_rect(Rect2(body.position + Vector2(6, 6), body.size + Vector2(0, SEAL_H)), Pal.INK)
	_shaft.draw_rect(body, Color(Pal.VOID_DEEP, 0.9))
	# zaplombowany dół szybu: paski 45° `pause-stripe` / `void-deep`
	var seal := Rect2(Vector2(0, SHAFT_END), Vector2(w, SEAL_H))
	_shaft.draw_rect(seal, Pal.VOID_DEEP)
	var k := -int(SEAL_H)
	while k < int(w):
		var pts := PackedVector2Array([Vector2(k, SHAFT_END + SEAL_H), Vector2(k + 14, SHAFT_END + SEAL_H),
			Vector2(k + 14 + SEAL_H, SHAFT_END), Vector2(k + SEAL_H, SHAFT_END)])
		var clipped := Geometry2D.intersect_polygons(pts, _rect_poly(seal))
		for poly in clipped:
			_shaft.draw_colored_polygon(poly, Pal.SCAB_DEEP)
		k += 28
	_shaft.draw_rect(Rect2(seal.position, Vector2(w, 6)), Pal.SCAB_DARK)
	# prowadnice z nitami
	for rx: float in [14.0, w - 24.0]:
		_shaft.draw_rect(Rect2(Vector2(rx, top), Vector2(10, SHAFT_END - top)), Pal.INK)
		_shaft.draw_rect(Rect2(Vector2(rx + 2, top), Vector2(6, SHAFT_END - top)), Pal.PANEL)
		_shaft.draw_rect(Rect2(Vector2(rx + 2, top), Vector2(2, SHAFT_END - top)), Pal.ASH_LIGHT)
		var y := top + 20.0
		while y < SHAFT_END:
			_shaft.draw_rect(Rect2(Vector2(rx + 3, y), Vector2(4, 4)), Pal.FLESH_DARK)
			y += 48.0
	# progi przystanków i lampki przy szybie
	for i in STOP_Y.size():
		var sy := STOP_Y[i] + CAB.y * 0.5
		_shaft.draw_rect(Rect2(Vector2(0, sy), Vector2(w, 6)), Pal.INK)
		_shaft.draw_rect(Rect2(Vector2(0, sy), Vector2(w, 3)), Pal.ASH_LIGHT)
		var lamp := Rect2(Vector2(-2, STOP_Y[i] - 8), Vector2(12, 16))
		_shaft.draw_rect(lamp.grow(2), Pal.INK)
		_shaft.draw_rect(lamp, Pal.BONE if i == _sel else (Pal.FLESH_DARK if not _locked(i) else Pal.VOID_2))
	# ramka szybu
	_shaft.draw_rect(Rect2(Vector2(0, top), Vector2(w, SHAFT_END + SEAL_H - top)).grow(-1.5), Pal.INK, false, 3.0)
	# głowica: koło liny i wskaźnik piętra (3 lampki)
	var hr := Rect2(Vector2(-6, 0), Vector2(w + 12, top))
	_shaft.draw_rect(Rect2(hr.position + Vector2(6, 6), hr.size), Pal.INK)
	_shaft.draw_rect(hr, Pal.VOID_2)
	_shaft.draw_rect(hr.grow(-1.5), Pal.INK, false, 3.0)
	for i in 3:
		var lr := Rect2(Vector2(w * 0.5 - 52 + i * 40, top * 0.5 - 10), Vector2(24, 20))
		_shaft.draw_rect(lr.grow(2), Pal.INK)
		_shaft.draw_rect(lr, Pal.BONE if i == _sel else Pal.PANEL)
	_draw_cab(w)


func _draw_cab(w: float) -> void:
	var cab := Rect2(Vector2(roundf((w - CAB.x) * 0.5), roundf(_cab_y - CAB.y * 0.5)), CAB)
	# liny
	for lx: float in [cab.position.x + 30, cab.end.x - 32]:
		_shaft.draw_rect(Rect2(Vector2(lx, HEAD_H), Vector2(2, cab.position.y - HEAD_H)), Pal.PANEL)
	_shaft.draw_rect(Rect2(cab.position + Vector2(6, 6), cab.size), Pal.INK)
	_shaft.draw_rect(cab, Pal.VOID_2)
	# daszek z lampką
	var roof := Rect2(cab.position, Vector2(cab.size.x, 16))
	_shaft.draw_rect(roof, Pal.PANEL)
	_shaft.draw_rect(Rect2(roof.position + Vector2(0, 14), Vector2(roof.size.x, 2)), Pal.INK)
	_shaft.draw_rect(Rect2(Vector2(cab.get_center().x - 6, roof.position.y + 4), Vector2(12, 8)),
		Pal.SCAB if _locked(_sel) else Pal.BONE)
	# krata drzwi
	var x := cab.position.x + 10
	while x < cab.end.x - 8:
		_shaft.draw_rect(Rect2(Vector2(x, cab.position.y + 20), Vector2(4, cab.size.y - 28)), Pal.PANEL)
		_shaft.draw_rect(Rect2(Vector2(x, cab.position.y + 20), Vector2(1, cab.size.y - 28)), Pal.ASH_LIGHT)
		x += 16
	for yy: float in [cab.position.y + 44, cab.end.y - 30]:
		_shaft.draw_rect(Rect2(Vector2(cab.position.x + 6, yy), Vector2(cab.size.x - 12, 4)), Pal.PANEL)
	_shaft.draw_rect(cab.grow(-1.5), Pal.INK, false, 3.0)


static func _rect_poly(r: Rect2) -> PackedVector2Array:
	return PackedVector2Array([r.position, Vector2(r.end.x, r.position.y), r.end, Vector2(r.position.x, r.end.y)])


func _silk(text: String, size_px: int, col: Color, shadow := false) -> Label:
	var l := UiBits.label(text, &"LabelPlaque", col)
	l.add_theme_font_size_override(&"font_size", size_px)
	l.uppercase = true
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	if shadow:
		CharBits.text_shadow(l, Pal.INK, 3)
	return l
