# AlembicDistillLadder – PROPOZYCJA (23.12.2026): drabinka stawek na łańcuchach obok automatu: od dołu Dusze, Kwarc,
# Granat, Onyks, Opal. Szczebel gracza ma jasną ramkę i napis, przy wyższych stoi szansa każdego kolejnego kroku (od
# razu widać, że maleje), niższe są zgaszone. Tabliczki – grafika magazynu (wariant na łańcuchach). Dane dostaje
# gotowe, nic nie liczy.
class_name AlembicDistillLadder
extends Control

const G := 3.0
const PLATE := Vector2(186, 102)
const STEP := 114.0
const TOP := 48.0
const HANG := 24.0  # łańcuch nad szyldem
const ICON_C := Vector2(57, 51)
const ICON := 96.0
const TEXT := Rect2(108, 24, 72, 54)
const LINKS_X: Array[float] = [15.0, 156.0]
const DROP_S := 0.45
const HOP_S := 0.42
const FALL_S := 0.9

var _levels: Array[String] = []
var _cur := 0
var _odds: Array[int] = []  # szansa kolejnych kroków od bieżącego szczebla
var _t := 0.0
var _in := 0.0
var _hop := -1.0  # skok kamienia na szczebel _cur
var _lost := -1.0
var _flash := 0.0
var _away := false
var _body: Control
var _icons: Array[TextureRect] = []
var _texts: Array[Label] = []


func setup(levels: Array[String]) -> void:
	name = "Ladder"
	_levels = levels
	size = Vector2(PLATE.x, HANG + TOP + STEP * float(levels.size() - 1) + PLATE.y)
	clip_contents = true  # wyjeżdża spod górnej krawędzi
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	visible = false
	_body = Control.new()
	_body.size = size
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)
	var link := UiAssets.texture(&"alembic_store_link", Vector2i(15, 24))
	for x in LINKS_X:
		var y := -3.0
		while y < size.y - PLATE.y:
			var l := LevelPaper.art(link, Rect2(x, y, 15, 24))
			l.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
			_body.add_child(l)
			y += 21.0
	var board := UiAssets.sprite(&"alembic_store_board")
	board.position = Vector2(0, HANG)
	_body.add_child(board)
	var head := _label(tr("UI_DISTILL_LADDER"), 24, Pal.BONE_SHADE, Rect2(0, HANG, PLATE.x, 38))
	_body.add_child(head)
	for i in levels.size():
		var p := UiAssets.sprite(&"alembic_store_hang")
		p.position = plate(i).position
		_body.add_child(p)
	for i in levels.size():
		var ic := LevelPaper.art(UiAssets.texture(AlembicStore.icon_id(levels[i])), Rect2(Vector2.ZERO, _icon_px(i)))
		UiAssets.apply_filter(ic, AlembicStore.icon_id(levels[i]))
		_body.add_child(ic)
		_icons.append(ic)
		var l := _label("", 24, Pal.BONE, Rect2(plate(i).position + TEXT.position, TEXT.size))
		_body.add_child(l)
		_texts.append(l)
	var top := Control.new()
	top.name = "Marks"
	top.size = size
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	top.draw.connect(_draw_marks.bind(top))
	_body.add_child(top)


static func _label(s: String, px: int, col: Color, r: Rect2) -> Label:
	var l := UiBits.label(s, &"LabelTitle", col)
	l.add_theme_font_size_override(&"font_size", px)
	l.uppercase = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = r.position
	l.size = r.size
	return l


func _icon_px(i: int) -> Vector2:
	return Vector2.ONE * (84.0 if _levels[i] == AlembicStore.SOULS else ICON)


## Tabliczka szczebla `i` (0 – najniższy) w układzie drabinki.
func plate(i: int) -> Rect2:
	return Rect2(Vector2(0, HANG + TOP + STEP * float(_levels.size() - 1 - i)), PLATE)


## Środek kamienia na szczeblu (px ekranu).
func target(i: int) -> Vector2:
	return get_global_rect().position + plate(i).position + ICON_C


## Bieżący szczebel i szanse następnych kroków (pierwsza – najbliższego).
func show_level(cur: int, odds: Array[int]) -> void:
	_cur = cur
	_odds = odds
	if not visible or _away:
		visible = true
		_away = false
		_in = 1.0 if Settings.reduce_motion else 0.0
	_paint()


## Kamień przeskakuje na szczebel `cur`.
func promote(cur: int, odds: Array[int]) -> void:
	_cur = cur
	_odds = odds
	_hop = 0.0
	_flash = 1.0
	_paint()


## Strata: kamień spada ze szczebla, drabinka gaśnie.
func fail() -> void:
	_lost = 0.0
	_paint()


func leave() -> void:
	_away = true


func _paint() -> void:
	for i in _levels.size():
		var k := i - _cur
		var dim := 0.0
		_texts[i].text = ""
		if _lost >= 0.0:
			dim = 0.72
		elif k < 0:
			dim = 0.72
		elif k == 0:
			_text(i, tr("UI_DISTILL_YOURS"), 16, Pal.BONE)
		elif k <= _odds.size():
			dim = 0.0 if k == 1 else 0.45
			_text(i, "%d%%" % _odds[k - 1], 24, Pal.BONE if k == 1 else Pal.FLESH_DARK)
		_icons[i].self_modulate = LevelPaper.shade(dim)
		_icons[i].visible = true
		_icons[i].position = (plate(i).position + ICON_C - _icons[i].size * 0.5).round()


func _text(i: int, s: String, px: int, col: Color) -> void:
	_texts[i].text = s
	_texts[i].add_theme_font_size_override(&"font_size", px)
	_texts[i].add_theme_color_override(&"font_color", col)


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_in = move_toward(_in, 0.0 if _away else 1.0, delta / DROP_S if not Settings.reduce_motion else 1.0)
	if _away and _in <= 0.0:
		visible = false
		_lost = -1.0
		return
	# ciężki zjazd na łańcuchach z jednym odbiciem
	var u := _in
	var k := 1.0 - pow(1.0 - minf(1.0, u / 0.75), 2.0)
	var bounce := sin(maxf(0.0, u - 0.75) / 0.25 * PI) * 12.0 if not _away else 0.0
	_body.position.y = snappedf(-(1.0 - k) * size.y - bounce, G)
	_flash = maxf(0.0, _flash - delta * 1.6)
	if _hop >= 0.0:
		_hop += delta / HOP_S
		_step_hop()
	if _lost >= 0.0:
		_lost += delta / FALL_S
		_step_fall()
	(_body.get_node("Marks") as Control).queue_redraw()


func _step_hop() -> void:
	var ic := _icons[_cur]
	var home := (plate(_cur).position + ICON_C - ic.size * 0.5).round()
	if _hop >= 1.0 or Settings.reduce_motion:
		_hop = -1.0
		ic.position = home
		return
	var y := STEP * (1.0 - _hop) - 60.0 * sin(_hop * PI)
	ic.position = (home + Vector2(0, snappedf(y, G))).round()


func _step_fall() -> void:
	var ic := _icons[_cur]
	var u := minf(_lost, 1.0)
	ic.self_modulate = LevelPaper.shade(0.35 + 0.5 * u)
	ic.position.y = snappedf(plate(_cur).position.y + ICON_C.y - ic.size.y * 0.5 + 700.0 * u * u, G)
	ic.visible = u < 1.0 and not Settings.reduce_motion


func _draw_marks(ci: Control) -> void:
	if _lost >= 0.0:
		return
	var r := plate(_cur).grow(-1.5)
	ci.draw_rect(r, Pal.BONE if _flash <= 0.0 or int(_t * 14.0) % 2 == 0 else Pal.GRACE, false, G)
	if _flash > 0.0 and not Settings.reduce_motion:
		ci.draw_rect(r.grow(-G), Pal.GRACE, false, G)
	if _odds.is_empty() or _cur + 1 >= _levels.size():
		return
	# strzałka na następny szczebel – skacze o jedną kratkę
	var up := 0.0 if Settings.reduce_motion else G * float(int(_t * 3.0) % 2)
	var c := Vector2(PLATE.x * 0.5, plate(_cur).position.y - 3.0 - up)
	for i in 4:
		ci.draw_rect(Rect2(c + Vector2(-G * (i + 0.5), G * (i - 4)), Vector2(G * (2 * i + 1), G)), Pal.VOID)
	for i in 3:
		ci.draw_rect(Rect2(c + Vector2(-G * (i + 0.5), G * (i - 3)), Vector2(G * (2 * i + 1), G)), Pal.GRACE)
