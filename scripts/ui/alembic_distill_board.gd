# AlembicDistillBoard – dwie tabliczki na łańcuchach obok automatu w czasie destylacji (24.12.2026, zamiast drabinki):
# na górze to, co jest w naczyniu, strzałka w dół, pod nią kryształ po udanej próbie. Bez napisów, sama liczba sztuk.
# Grafika tabliczek – `alembic_store_hang` / `_link`. Dane dostaje gotowe ({crystal, amount, next}), nic nie liczy.
class_name AlembicDistillBoard
extends Control

const G := 3.0
const PLATE := Vector2(186, 102)
const STEP := 138.0
const HANG := 42.0  # łańcuch nad pierwszą tabliczką
const ICON_C := Vector2(57, 51)
const ICON := 84.0
const TEXT := Rect2(108, 24, 72, 54)
const LINKS_X: Array[float] = [15.0, 156.0]
const DROP_S := 0.45
const FALL_S := 0.9
const LOST_DIM := 0.72

var _t := 0.0
var _in := 0.0
var _lost := -1.0
var _flash := 0.0
var _away := false
var _body: Control
var _marks: Control
var _icons: Array[TextureRect] = []
var _texts: Array[Label] = []


func setup() -> void:
	name = "DistillBoard"
	size = Vector2(PLATE.x, HANG + STEP + PLATE.y)
	clip_contents = true  # wyjeżdża spod górnej krawędzi
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	visible = false
	_body = _layer(self)
	var link := UiAssets.texture(&"alembic_store_link", Vector2i(15, 24))
	for x in LINKS_X:
		var y := -3.0
		while y < size.y - PLATE.y:
			_body.add_child(_pixel(LevelPaper.art(link, Rect2(x, y, 15, 24))))
			y += 21.0
	for i in 2:
		var p := UiAssets.sprite(&"alembic_store_hang")
		p.position = _plate(i).position
		_body.add_child(p)
		var ic := LevelPaper.art(null, Rect2(Vector2.ZERO, Vector2.ONE * ICON))
		_body.add_child(ic)
		_icons.append(ic)
		var l := label("", 24, Pal.BONE if i == 0 else Pal.BONE_SHADE, Rect2(_plate(i).position + TEXT.position, TEXT.size))
		_body.add_child(l)
		_texts.append(l)
	_marks = _layer(_body)
	_marks.draw.connect(_draw_marks)


func _layer(parent: Node) -> Control:
	var c := Control.new()
	c.size = size
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	parent.add_child(c)
	return c


static func _pixel(t: TextureRect) -> TextureRect:
	t.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	return t


## Napis pikselowy na środku pola `r` (tabliczki i klawisze pulpitu).
static func label(s: String, px: int, col: Color, r: Rect2) -> Label:
	var l := UiBits.label(s, &"LabelTitle", col)
	l.add_theme_font_size_override(&"font_size", px)
	l.uppercase = true
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.position = r.position
	l.size = r.size
	return l


## 0 – w naczyniu, 1 – po udanej próbie.
func _plate(i: int) -> Rect2:
	return Rect2(Vector2(0, HANG + STEP * float(i)), PLATE)


## Środek kryształu z naczynia (px ekranu).
func target() -> Vector2:
	return get_global_rect().position + _plate(0).position + ICON_C


## Stan komory `distill`; `flash` – kryształ właśnie się zmienił.
func show_stake(d: Dictionary, flash := false) -> void:
	if not visible:
		visible = true
		_away = false
		_in = 1.0 if Settings.reduce_motion else 0.0
	_flash = 1.0 if flash else 0.0
	var both: Array[Dictionary] = [d, d["next"]]
	for i in 2:
		var id := AlembicStore.icon_id(str(both[i]["crystal"]))
		_icons[i].texture = UiAssets.texture(id)
		_icons[i].texture_filter = AlembicStore.icon_filter(str(both[i]["crystal"]))
		_icons[i].position = (_plate(i).position + ICON_C - _icons[i].size * 0.5).round()
		_texts[i].text = "×%d" % int(both[i]["amount"])


## Strata: kryształ spada, tabliczki gasną.
func fail() -> void:
	_lost = 0.0
	for i in 2:
		_texts[i].text = ""
	_icons[1].self_modulate = LevelPaper.shade(LOST_DIM)


func leave() -> void:
	_away = true


func _process(delta: float) -> void:
	if not visible:
		return
	_t += delta
	_in = move_toward(_in, 0.0 if _away else 1.0, delta / DROP_S if not Settings.reduce_motion else 1.0)
	if _away and _in <= 0.0:
		visible = false
		return
	# ciężki zjazd na łańcuchach z jednym odbiciem
	var k := 1.0 - pow(1.0 - minf(1.0, _in / 0.75), 2.0)
	var bounce := sin(maxf(0.0, _in - 0.75) / 0.25 * PI) * 12.0 if not _away else 0.0
	_body.position.y = snappedf(-(1.0 - k) * size.y - bounce, G)
	_flash = maxf(0.0, _flash - delta * 1.6)
	if _lost >= 0.0:
		_lost = minf(1.0, _lost + delta / FALL_S)
		_icons[0].self_modulate = LevelPaper.shade(0.35 + 0.5 * _lost)
		_icons[0].position.y = snappedf(_plate(0).position.y + ICON_C.y - ICON * 0.5 + 700.0 * _lost * _lost, G)
		_icons[0].visible = _lost < 1.0 and not Settings.reduce_motion
	_marks.queue_redraw()


func _draw_marks() -> void:
	if _lost >= 0.0:
		return
	if _flash > 0.0 and not Settings.reduce_motion:
		var r := _plate(0).grow(-1.5)
		_marks.draw_rect(r, Pal.BONE if int(_t * 14.0) % 2 == 0 else Pal.GRACE, false, G)
		_marks.draw_rect(r.grow(-G), Pal.GRACE, false, G)
	# strzałka: z naczynia na następny kryształ – skacze o jedną kratkę
	var hop := 0.0 if Settings.reduce_motion else G * float(int(_t * 3.0) % 2)
	var c := Vector2(PLATE.x * 0.5, _plate(0).end.y + 12.0 + hop)
	for i in 5:
		var w := G * (2 * i + 1)
		_marks.draw_rect(Rect2(c + Vector2(-w * 0.5 - G, G * (4 - i) - G), Vector2(w + G * 2.0, G * 3.0)), Pal.VOID)
	for i in 5:
		var w := G * (2 * i + 1)
		_marks.draw_rect(Rect2(c + Vector2(-w * 0.5, G * (4 - i)), Vector2(w, G)), Pal.GRACE)
