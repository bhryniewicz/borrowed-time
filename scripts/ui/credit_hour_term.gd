# CreditHourTerm – jedna kara na druku działu umów: kratka, ikona i ilość (`label_key` ze snapshotu), bez opisu (autor
# 24.12.2026). Zaznaczenie – krzyżyk kreślony dwoma pociągnięciami; „Ogranicz ruch” – od razu cały. Niespełniony
# warunek jest wyszarzony i nie da się go zaznaczyć; najechanie / fokus dopisuje powód (`why`). Klik, Enter albo numer
# → `chosen`. Nic nie liczy.
class_name CreditHourTerm
extends Control

signal chosen(id: String)

const SIZE := Vector2(828, 88)
const BOX := Rect2(16, 22, 44, 44)
const ICON := Rect2(80, 8, 92, 72)
const NAME_X := 192.0
const NAME_DY := 5.0  # pismo maszynowe siedzi wysoko w wierszu
const NAME_PX := 40
const TEXT_PX := 23
const WHY_W := 210.0  # powód blokady przy prawej krawędzi
const OFF_A := 0.42
const STROKE_S := 0.13  # jedno pociągnięcie krzyżyka
const STROKE_GAP_S := 0.06
const ICONS := {"blood": &"icon_blood", "shackle": &"counter_item_shackles"}

var term: Dictionary
var on := false:
	set(v):
		if v and not on:
			_mark_t = 2.0 * STROKE_S + STROKE_GAP_S if Settings.reduce_motion else 0.0
		on = v
		queue_redraw()
		_content.queue_redraw()  # krzyżyk w kratce
var locked := false:
	set(v):
		locked = v
		_refresh()
var _content: Control
var _tip: Control
var _hover := false
var _title: Label
var _mark_t := 0.0  # czas od zaznaczenia


func _init(p_term: Dictionary) -> void:
	term = p_term
	name = "Term_" + id()
	size = SIZE
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if available() else Control.CURSOR_FORBIDDEN
	_content = Control.new()
	_content.size = size
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.modulate.a = 1.0 if available() else OFF_A
	_content.draw.connect(_draw_box)
	add_child(_content)
	var icon := UiAssets.boxed(_icon(), ICON.size)
	icon.position = ICON.position
	icon.size = ICON.size
	_content.add_child(icon)
	var label := tr(str(term.get("label_key", ""))).format(term.get("label_args", {}))
	_title = LevelPaper.ink(label, NAME_PX, Pal.INK, Rect2(NAME_X, NAME_DY, SIZE.x - NAME_X - 12, size.y))
	_title.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	DocFont.apply(_title, NAME_PX)
	_content.add_child(_title)
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))
	focus_entered.connect(_refresh)
	focus_exited.connect(_refresh)


func id() -> String:
	return str(term.get("id", ""))


func available() -> bool:
	return bool(term.get("ok", false))


func _ready() -> void:
	if available():
		return
	var why := LevelPaper.ink(LevelPaper.why(term.get("why", {})), TEXT_PX, Pal.SCAB,
		Rect2(SIZE.x - WHY_W - 16, 0, WHY_W, size.y), HORIZONTAL_ALIGNMENT_RIGHT)
	why.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	why.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	why.size = Vector2(WHY_W, size.y)
	why.visible = false
	DocFont.apply(why, TEXT_PX, true)
	_tip = why
	add_child(_tip)


func _icon() -> StringName:
	if str(term.get("kind", "")) == "crystal":
		var cid := str(term.get("crystal", ""))
		return StringName("icon_crystal_" + (cid if cid != "" else "quartz"))
	return ICONS.get(str(term.get("kind", "")), &"icon_blood")


## Cena tego warunku razy `k` (atrapa makiety aneksu – prawdziwą liczbę poda CreditSystem).
func price(k: int) -> String:
	var args: Dictionary = (term.get("label_args", {}) as Dictionary).duplicate()
	if args.has("n"):
		args["n"] = int(args["n"]) * k
	return tr(str(term.get("label_key", ""))).format(args)


## Wynik aneksu: stara kara skreślona i podsunięta wyżej, nowa (albo UMORZONO) pod spodem.
func strike(new_price: String) -> void:
	var font := _title.get_theme_font(&"font")
	var w := font.get_string_size(_title.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_PX).x
	_title.position.y -= 20.0
	var y := _title.position.y + size.y * 0.5
	var line := Line2D.new()
	line.points = [Vector2(NAME_X - 8, y + 4), Vector2(NAME_X + w * 0.5, y - 1), Vector2(NAME_X + w + 8, y + 2)]
	line.width = 5.0
	line.default_color = Pal.BLOOD
	line.antialiased = true
	_content.add_child(line)
	var next := LevelPaper.ink(new_price, 28, Pal.BLOOD, Rect2(NAME_X, size.y * 0.5 + 2, 400, 32))
	DocFont.apply(next, 28, true)
	_content.add_child(next)


func _set_hover(v: bool) -> void:
	_hover = v
	if v and available() and not locked:
		AudioHub.play("ui_hover")
	_refresh()


func _refresh() -> void:
	if _tip != null:
		_tip.visible = _lit()
	queue_redraw()


func _lit() -> bool:
	return (_hover or has_focus()) and not locked


func press() -> void:
	if locked:
		return
	if available():
		chosen.emit(id())
	else:
		LevelPaper.jolt(self)


func _gui_input(e: InputEvent) -> void:
	var mb := e as InputEventMouseButton
	if (mb != null and mb.pressed and mb.button_index == MOUSE_BUTTON_LEFT) or e.is_action_pressed(&"ui_accept"):
		accept_event()
		press()


func _draw() -> void:
	if available() and (on or _lit()):
		draw_rect(Rect2(Vector2.ZERO, size), Color(Pal.SCAB, 0.20 if on else 0.10))
	if _lit():
		draw_rect(Rect2(Vector2(1, 1), size - Vector2(2, 2)), Pal.SCAB if available() else Pal.FLESH_DARK, false, 2.0)


func _draw_box() -> void:
	_content.draw_rect(BOX, Pal.VOID, false, 4.0)
	if on:
		var r := BOX.grow(-10)
		_stroke(r.position, r.end, _mark_t / STROKE_S)
		_stroke(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y),
			(_mark_t - STROKE_S - STROKE_GAP_S) / STROKE_S)


func _stroke(from: Vector2, to: Vector2, k: float) -> void:
	if k > 0.0:
		_content.draw_line(from, from.lerp(to, smoothstep(0.0, 1.0, minf(k, 1.0))), Pal.BLOOD, 7.0)


func _process(delta: float) -> void:
	if on and _mark_t < 2.0 * STROKE_S + STROKE_GAP_S:
		_mark_t += delta
		_content.queue_redraw()
