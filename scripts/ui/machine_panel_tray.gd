# MachinePanelTray – zasobnik kryształów panelu Maszyny (`mpanel_tray`): przegródka na każdy rodzaj kryształu z liczbą
# sztuk i tabliczka z działaniem wskazanego kryształu w tej Maszynie. Od 27.12.2026 (autor) schowany: `open()` wysuwa go
# spod dolnej krawędzi po kliku w oprawę na druku, `close()` chowa. Klik w przegródkę = prośba `picked`; panel osadza
# kryształ albo przegródka się szarpie (`deny`). `locked` – otwarty dla zajętej oprawy: kamienie przygaszone, tabliczka
# mówi, że kryształ siedzi na stałe. Dane dostaje gotowe – nic nie liczy.
class_name MachinePanelTray
extends Control

signal picked(crystal: StringName)

const SIZE := Vector2(804, 216)
const CELL := Rect2(18, 51, 84, 147)  # wnętrze pierwszej przegródki (gen_machine_panel.py ×3)
const STEP := 96.0
const GEM := Vector2(72, 72)
const GEM_AT := Vector2(6, 24)
const PLATE := Rect2(504, 51, 282, 147)
const HEAD := Rect2(42, 12, 720, 27)
const COUNT_Y := 112.0
const LIFT := 8.0  # wskazany kamień unosi się
const HIDE_DY := 60.0
const FADE_S := 0.16
const TEXT_PX := 22
const TEXT_MIN_PX := 16
const SLIDE_S := 0.24

var is_open := false
var locked := false

var _hover := &""
var _family := &""
var _stock: Dictionary = {}
var _cells: Dictionary = {}  # id → Control przegródki
var _gems: Dictionary = {}  # id → TextureRect
var _text: Control
var _at := Vector2.ZERO  # miejsce wysuniętego
var _tw: Tween


func _init() -> void:
	name = "Tray"
	size = SIZE
	visible = false
	mouse_filter = Control.MOUSE_FILTER_STOP  # klik w sam zasobnik go nie zamyka


## `stock` – id → liczba sztuk.
func setup(family: StringName, stock: Dictionary) -> void:
	_family = family
	_stock = stock
	UiBits.clear(self)
	_cells.clear()
	_gems.clear()
	var back := UiAssets.boxed(&"mpanel_tray", SIZE, false)
	add_child(back)
	var head := UiBits.label(tr("UI_MPANEL_TRAY"), &"LabelTitle", Pal.BONE)
	head.uppercase = true
	head.position = HEAD.position
	head.size = HEAD.size
	head.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(head)
	var i := 0
	for d: Resource in _defs():
		_cell(StringName(str(d.get(&"id"))), i)
		i += 1
	_text = Control.new()
	_text.name = "Plate"
	_text.position = PLATE.position
	_text.size = PLATE.size
	_text.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_text)
	_apply()


## Rodzaje kryształów: od najpospolitszych.
static func _defs() -> Array:
	var out: Array = DB.all(&"crystals").duplicate()
	out.sort_custom(func(a: Resource, b: Resource) -> bool:
		var ra := int(a.get(&"rarity"))
		var rb := int(b.get(&"rarity"))
		return ra < rb if ra != rb else str(a.get(&"id")) < str(b.get(&"id")))
	return out


func _cell(id: StringName, i: int) -> void:
	var c := Control.new()
	c.name = "Crystal_%s" % id
	c.position = CELL.position + Vector2(STEP * i, 0)
	c.size = CELL.size
	c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if _usable(id) else Control.CURSOR_FORBIDDEN
	c.draw.connect(_draw_cell.bind(c, id))
	c.mouse_entered.connect(_point.bind(id, true))
	c.mouse_exited.connect(_point.bind(id, false))
	c.gui_input.connect(func(e: InputEvent) -> void:
		var mb := e as InputEventMouseButton
		if mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT:
			picked.emit(id))
	add_child(c)
	var n := _count(id)
	var gem := UiAssets.boxed(StringName("icon_crystal_%s" % id), GEM)
	gem.position = GEM_AT
	gem.modulate = Color.WHITE if _usable(id) else Color.WHITE.lerp(Pal.VOID, 0.75)
	c.add_child(gem)
	var l := UiBits.label("×%d" % n, &"LabelTitle", Pal.BONE if n > 0 else Pal.FLESH_DARK)
	l.position = Vector2(0, COUNT_Y)
	l.size = Vector2(CELL.size.x, 28)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(l)
	_cells[id] = c
	_gems[id] = gem


func _count(id: StringName) -> int:
	return int(_stock.get(String(id), _stock.get(id, 0)))


func _usable(id: StringName) -> bool:
	return _count(id) > 0 and not locked


func _point(id: StringName, on: bool) -> void:
	if not is_open:
		return
	if on:
		_hover = id
		AudioHub.play("ui_hover")
	elif _hover == id:
		_hover = &""
	_apply()


func _apply() -> void:
	for id: StringName in _cells:
		(_cells[id] as Control).queue_redraw()
		(_gems[id] as Control).position = GEM_AT - Vector2(0, LIFT if id == _hover and _usable(id) else 0.0)
	_fill_text()


func _draw_cell(c: Control, id: StringName) -> void:
	if id == _hover and not locked:
		var col := Pal.BONE if _usable(id) else Pal.FLESH_DARK
		c.draw_rect(Rect2(Vector2.ZERO, CELL.size).grow(-1.5), col, false, 3.0)


## Tabliczka: nazwa i działanie kryształu w Maszynie tej rodziny; nic nie wskazane – podpowiedź.
func _fill_text() -> void:
	if _text == null:
		return
	UiBits.clear(_text)
	var y := 8.0
	var body := tr("UI_MPANEL_TRAY_HINT" if _any() else "UI_MPANEL_TRAY_EMPTY")
	if locked:
		body = tr("UI_MPANEL_TRAY_LOCKED")
	elif _hover != &"":
		var l := UiBits.label(name_of(_hover), &"LabelTitle", Pal.BONE)
		l.position = Vector2(12, y)
		_text.add_child(l)
		y += 32.0
		body = effect_of(_hover, _family)
	var r := Rect2(12, y, PLATE.size.x - 24, PLATE.size.y - y - 4)
	_text.add_child(fitted(body, Pal.BONE_SHADE, r))


func _any() -> bool:
	for n: Variant in _stock.values():
		if int(n) > 0:
			return true
	return false


static func name_of(id: StringName) -> String:
	var d := DB.crystal(id)
	return String(TranslationServer.translate(str(d.get(&"name_key")))) if d != null else String(id)


## Działanie kryształu dla rodziny Maszyny (liczby z `desc_args`).
static func effect_of(id: StringName, family: StringName) -> String:
	var d := DB.crystal(id)
	if d == null:
		return ""
	var by_fam: Dictionary = d.get(&"desc_key_by_family")
	if not by_fam.has(String(family)):
		return ""
	return TextFmt.desc(str(by_fam[String(family)]), d.get(&"desc_args"), d)


## Zdanie Pixelify zmniejszane, aż zmieści się w polu `r`.
static func fitted(text: String, col: Color, r: Rect2) -> Label:
	var l := UiBits.label(text, &"LabelBody", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.position = r.position
	var f := ThemeDB.get_project_theme().get_font(&"font", &"LabelBody")
	var px := TEXT_PX
	while px > TEXT_MIN_PX and f.get_multiline_string_size(text, HORIZONTAL_ALIGNMENT_LEFT, r.size.x, px).y > r.size.y:
		px -= 1
	l.add_theme_font_size_override(&"font_size", px)
	l.size = r.size
	l.custom_minimum_size.x = r.size.x
	return l


## Środek kamienia w przegródce (px ekranu).
func gem_center(id: StringName) -> Vector2:
	var g := _gems.get(id, null) as Control
	return g.get_global_rect().get_center() if g != null else get_global_rect().get_center()


func deny(id: StringName) -> void:
	if _cells.has(id):
		LevelPaper.jolt(_cells[id])


## Miejsce wysuniętego zasobnika.
func place(at: Vector2) -> void:
	_at = at
	if is_open and (_tw == null or not _tw.is_running()):
		position = at


## Szuflada wysuwa się spod dolnej krawędzi; `p_locked` – oprawa jest już zajęta.
func open(p_locked: bool) -> void:
	is_open = true
	locked = p_locked
	_hover = &""
	setup(_family, _stock)
	visible = true
	mouse_filter = Control.MOUSE_FILTER_STOP
	_restart()
	if Settings.reduce_motion:
		position = _at
		modulate.a = 0.0
		_tw.tween_property(self, "modulate:a", 1.0, FADE_S)
		return
	modulate.a = 1.0
	position = _at + Vector2(0, SIZE.y + HIDE_DY)
	_tw.tween_property(self, "position:y", _at.y, SLIDE_S).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)


func close() -> void:
	if not is_open:
		return
	is_open = false
	_hover = &""
	_restart()
	if Settings.reduce_motion:
		_tw.tween_property(self, "modulate:a", 0.0, FADE_S)
	else:
		_tw.tween_property(self, "position:y", _at.y + SIZE.y + HIDE_DY, SLIDE_S).set_trans(Tween.TRANS_CUBIC) \
			.set_ease(Tween.EASE_IN)
	_tw.tween_callback(hide)


func _restart() -> void:
	if _tw != null:
		_tw.kill()
	_tw = create_tween()


## Kamień `id` właśnie wyleciał: jedna sztuka mniej na liczniku (stan z gry przyjdzie po osadzeniu).
func take(id: StringName) -> void:
	_stock = _stock.duplicate()
	_stock[String(id)] = _count(id) - 1
	_hover = &""
	setup(_family, _stock)
