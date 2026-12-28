# Zdanie zapowiedzi umiejętności w walce z bossem (28.12.2026, wspólne dla wszystkich ośmiu): płytka pod paskiem życia.
# Skrypt bossa woła `hub.told.say(…)` w każdej klatce, w której zapowiedź trwa; bez wołania płytka znika.
# Zwykle stoi na środku. Gdy sięga tam głowa bossa (idzie pod górną ścianą), zdanie łamie się na wiersze i staje obok
# niej, z dala od znaku bossa (`sign_at`) albo po szerszej stronie, i zostaje tam do końca zapowiedzi, chyba że boss
# na nie wejdzie. Dziecko PhaseHud, tworzy je _hub.gd.
extends Control

const U := 3.0
const PAD := Vector2(12, 7)
const LINE := 30.0
const ICON := 30.0
const ICON_GAP := 8.0
const EDGE := 14.0  # od brzegów pola
const HEAD_GAP := 14.0  # wolne wokół głowy
const HEAD_W := 0.3  # rogi i ramiona szersze od tułowia (BossFigure.box), część jego szerokości z każdej strony
const SIDE_DOWN := 10.0  # obok głowy: pod tabliczkami na prawo od paska
const LINES_MAX := 4
const WRAP_STEP := 20.0
const ROOM_MIN := 400.0  # węższej strony nie bierze, nawet gdy po drugiej wisi znak
const SIGN_R := 66.0  # promień znaku bossa
const FRESH := 2  # klatek bez wołania

var hub: Control

var _text := ""
var _edge := Pal.ALARM
var _icon := &""
var _down := 0.0
var _sign := Vector2.INF
var _said := -FRESH * 2
var _aside := false
var _lines: PackedStringArray = []
var _box := Rect2()


func _init() -> void:
	name = "BossTold"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	z_index = 1  # nazwy umiejętności pułapek też mają 1, a zdanie ma być nad nimi


## Zdanie tej klatki: `edge` – obwódka, `icon` – znak z lewej, `down` – o ile niżej (boss ma coś pod paskiem),
## `sign_at` – znak bossa obok jego głowy (ekran).
func say(text: String, edge: Color, icon := &"", down := 0.0, sign_at := Vector2.INF) -> void:
	_text = text
	_edge = edge
	_icon = icon
	_down = down
	_sign = sign_at
	_said = Engine.get_process_frames()


## Miejsce płytki (ekran); bez zdania pusty prostokąt – znaki bossa schodzą mu z drogi.
func global_box() -> Rect2:
	return get_global_transform() * _box if visible else Rect2()


## Wiersze zdania (testy).
func lines() -> PackedStringArray:
	return _lines


func _process(_delta: float) -> void:
	visible = _text != "" and Engine.get_process_frames() - _said <= FRESH and Run.screen() == &"" \
		and not GameAPI.menu_open
	if not visible:
		_aside = false
		_box = Rect2()
		return
	place(_head())
	queue_redraw()


## Ustawia płytkę tak, żeby nie weszła na `head` (układ HUD-u; bez pola – bossa nie widać).
func place(head: Rect2) -> void:
	var y: float = hub.hud.told_y() + _down
	var wide: float = hub.hud.size.x
	if _aside and _fits(head, _box.position):
		return
	_wrap(INF)
	var mid := Vector2(roundf((wide - _measure().x) * 0.5), y)
	_box = Rect2(mid, _measure())
	_aside = head.has_area() and _box.intersects(head)
	if not _aside:
		return
	var left := head.position.x - EDGE
	var right := wide - EDGE - head.end.x
	var on_left := left > right
	if _sign.is_finite() and minf(left, right) >= ROOM_MIN:
		on_left = (get_global_transform().affine_inverse() * _sign).x > head.get_center().x
	var room := left if on_left else right
	_wrap(room - PAD.x * 2.0 - _icon_w())
	var px := _measure()
	var from := EDGE if on_left else head.end.x
	_box = Rect2(Vector2(roundf(from + (room - px.x) * 0.5), y + SIDE_DOWN), px)
	if _on_spells():
		_box.position.y = hub.hud.aside_box().end.y + SIDE_DOWN


## Płytka weszłaby na zaklęcia automatu albo ich nazwy na lewo od paska.
func _on_spells() -> bool:
	return _box.grow(U).intersects(hub.hud.aside_box())


## Płytka obok głowy zostaje na miejscu, dopóki boss na nią nie wejdzie; sekundy w zdaniu dalej biegną.
func _fits(head: Rect2, at: Vector2) -> bool:
	var width := _box.size.x - PAD.x * 2.0 - _icon_w()
	_wrap(width)
	_box = Rect2(at, Vector2(_box.size.x, _measure().y))
	if _sign.is_finite() and _box.grow(SIGN_R).has_point(get_global_transform().affine_inverse() * _sign):
		return false
	return not (head.has_area() and _box.intersects(head)) and not _on_spells()


## Głowa i ramiona bossa w układzie HUD-u.
func _head() -> Rect2:
	var fig: BossFigure = hub.boss()
	if fig == null or not fig.visible:
		return Rect2()
	var t: Transform2D = (hub.hud as Control).get_global_transform().affine_inverse() \
		* (fig.get_parent() as Control).get_global_transform()
	var r := t * fig.box()
	return r.grow_individual(r.size.x * HEAD_W + HEAD_GAP, HEAD_GAP, r.size.x * HEAD_W + HEAD_GAP, 0.0)


## Najmniej wierszy, które mieszczą się w `room` px, możliwie równych.
func _wrap(room: float) -> void:
	var whole := _width(_text)
	for n in range(1, LINES_MAX + 1):
		var limit := whole / n
		while limit <= room + WRAP_STEP:
			_lines = _broken(minf(limit, room))
			if _lines.size() <= n and _measure().x - PAD.x * 2.0 - _icon_w() <= room:
				return
			limit += WRAP_STEP


func _broken(limit: float) -> PackedStringArray:
	var out: PackedStringArray = []
	var line := ""
	for word in _text.split(" "):
		var longer := word if line == "" else "%s %s" % [line, word]
		if line != "" and _width(longer) > limit + 0.5:
			out.append(line)
			longer = word
		line = longer
	out.append(line)
	return out


func _icon_w() -> float:
	return 0.0 if _icon == &"" else ICON + ICON_GAP


func _measure() -> Vector2:
	var w := 0.0
	for l in _lines:
		w = maxf(w, _width(l))
	return Vector2(ceilf(w) + PAD.x * 2.0 + _icon_w(), LINE * _lines.size() - 6.0 + PAD.y * 2.0)


func _width(s: String) -> float:
	var px := get_theme_font_size(&"font_size", &"LabelTitle")
	return get_theme_font(&"font", &"LabelTitle").get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x


func _draw() -> void:
	draw_rect(Rect2(_box.position + Vector2(U, U), _box.size), Pal.INK)
	draw_rect(_box, Pal.VOID)
	draw_rect(_box.grow(-1.0), _edge)
	draw_rect(_box.grow(-U), Pal.VOID_2)
	var px := get_theme_font_size(&"font_size", &"LabelTitle")
	if _icon != &"":
		var pic := UiAssets.texture(_icon).get_size()
		pic *= ICON / maxf(pic.x, pic.y)
		var spot := Vector2(_box.position.x + PAD.x + ICON * 0.5, _box.get_center().y)
		draw_texture_rect(UiAssets.texture(_icon), Rect2((spot - pic * 0.5).round(), pic), false)
	var mid := _box.position + Vector2((_box.size.x + _icon_w()) * 0.5, PAD.y + LINE * 0.5 - 4.0)
	for i in _lines.size():
		PhaseBossBar.say(self, get_theme_font(&"font", &"LabelTitle"), px, _lines[i], mid + Vector2(0, LINE * i), Pal.BONE)
