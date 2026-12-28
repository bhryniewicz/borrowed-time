# GearShelf – posiadane przedmioty w Sklepie: rząd samych ikon (bez płytek) w prawym górnym rogu pola, na linii
# magazynu Alembiku (AlembicStore). Pozycja: ikona, a od dwóch sztuk liczba `×N` w rogu; najechanie – dymek (nazwa,
# działanie, zasięg). Bez przedmiotów rzędu nie ma. Kafelki dostawiają się w lewo, do sztandaru ekranu.
# Wyłącznik całości: ENABLED.
class_name GearShelf
extends Control

const ENABLED := true
const TILE := Vector2(84, 84)
const GAP := 8.0
const ICON := 76.0
const EDGE := 24.0  # od prawej krawędzi pola
const TOP := ScreenBanner.TOP_Y + 14.0  # linia tkaniny sztandaru (jak w Alembiku)
const PER_ROW := 11  # więcej – drugi rząd
const TIP_W := 342.0

var _items: Array[Dictionary] = []
var _tiles: Array[Tile] = []
var _sig := ""
var _tip: PanelContainer


## Dokłada rząd do pola Sklepu; `null`, gdy wyłączony.
static func attach(field: Control) -> GearShelf:
	if not ENABLED:
		return null
	var s := GearShelf.new()
	field.add_child(s)
	field.resized.connect(s._place)
	s.refresh()
	return s


func _init() -> void:
	name = "GearShelf"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func tiles() -> Array[Tile]:
	return _tiles


func refresh() -> void:
	var now := GearItems.list()
	var sig := str(now)
	if sig == _sig:
		return
	_sig = sig
	_items = now
	point(-1)
	for t in _tiles:
		t.queue_free()
	_tiles.clear()
	var cols := mini(PER_ROW, _items.size())
	for i in _items.size():
		var t := Tile.new(_items[i])
		@warning_ignore("integer_division")
		t.position = Vector2((cols - 1 - i % PER_ROW) * (TILE.x + GAP), (i / PER_ROW) * (TILE.y + GAP))
		t.mouse_entered.connect(point.bind(i))
		t.mouse_exited.connect(point.bind(-1))
		add_child(t)
		_tiles.append(t)
	size = Vector2(maxf(0.0, cols * (TILE.x + GAP) - GAP), TILE.y)
	_place()


func _place() -> void:
	var f := get_parent() as Control
	if f != null:
		position = Vector2(f.size.x - EDGE - size.x, TOP).round()


## Dymek kafelka `i` (-1 – żaden): pod nim, w granicach pola.
func point(i: int) -> void:
	if _tip != null:
		_tip.queue_free()
		_tip = null
	for k in _tiles.size():
		_tiles[k].lit = k == i
	if i < 0:
		return
	AudioHub.play("ui_hover")
	_tip = GearItems.tip(_items[i], TIP_W)
	_tip.z_index = 5
	add_child(_tip)
	_tip.reset_size()
	var t := _tiles[i]
	var x := t.position.x + (TILE.x - _tip.size.x) * 0.5
	_tip.position = Vector2(minf(x, size.x - _tip.size.x), t.position.y + TILE.y + UiTip.GAP * 1.5).round()


## Przedmiot na półce: sama ikona z ciemnym obrysem (bez płytki), w spoczynku lekko przygaszona; najechana – w pełnym
## świetle i uniesiona (bez uniesienia przy „Ogranicz ruch”).
class Tile:
	extends Control

	const DIM_IDLE := 0.2
	const LIFT := 4.0

	var item: Dictionary
	var lit := false:
		set(v):
			lit = v
			if _icon != null:
				_pose()
	var _icon: TextureRect
	var _y := 0.0

	func _init(it: Dictionary) -> void:
		item = it
		name = "Gear_%s" % str(it["id"])
		size = GearShelf.TILE
		mouse_filter = Control.MOUSE_FILTER_STOP

	func _pose() -> void:
		_icon.self_modulate = Color.WHITE if lit else Color.WHITE.lerp(Pal.VOID, DIM_IDLE)
		_icon.position.y = _y - (LIFT if lit and not Settings.reduce_motion else 0.0)

	func _ready() -> void:
		var box := Rect2((size - Vector2.ONE * GearShelf.ICON) * 0.5, Vector2.ONE * GearShelf.ICON)
		_icon = GearItems.icon(StringName(str(item["icon_id"])), box, Pal.VOID, 2)
		_y = _icon.position.y
		add_child(_icon)
		_pose()
		if int(item["count"]) < 2:
			return
		var l := UiBits.label("×%d" % int(item["count"]), &"LabelTitle", Pal.BONE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
		l.add_theme_color_override(&"font_outline_color", Pal.VOID)
		l.add_theme_constant_override(&"outline_size", 8)
		l.size = Vector2(size.x, 28)
		l.position = Vector2(0, size.y - 28)
		add_child(l)
