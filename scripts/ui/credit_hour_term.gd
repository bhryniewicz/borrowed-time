# CreditHourTerm – jeden warunek na druku działu kadr: kratka, ikona, nazwa z ceną (`label_key` ze snapshotu) i zdanie
# skutku. Niespełniony warunek jest wyszarzony i nie da się go zaznaczyć; najechanie / fokus pokazuje dymek z powodem
# (`why`). Klik, Enter albo numer → `chosen`. Nic nie liczy.
class_name CreditHourTerm
extends Control

signal chosen(id: String)

const SIZE := Vector2(804, 98)
const BOX := Rect2(16, 27, 44, 44)
const ICON := Rect2(80, 13, 92, 72)
const NAME_X := 192.0
const TIP_W := 236.0
const OFF_A := 0.42
const ICONS := {"blood": &"icon_blood", "shackle": &"counter_item_shackles"}

var term: Dictionary
var on := false:
	set(v):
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


func _init(p_term: Dictionary, run: Dictionary) -> void:
	term = p_term
	name = "Term_" + id()
	size = SIZE
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if available() else Control.CURSOR_FORBIDDEN
	_content = Control.new()
	_content.size = SIZE
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.modulate.a = 1.0 if available() else OFF_A
	_content.draw.connect(_draw_box)
	add_child(_content)
	var icon := UiAssets.boxed(_icon(), ICON.size)
	icon.position = ICON.position
	icon.size = ICON.size
	_content.add_child(icon)
	var label := tr(str(term.get("label_key", ""))).format(term.get("label_args", {}))
	_content.add_child(LevelPaper.ink(label, 32, Pal.VOID, Rect2(NAME_X, 10, SIZE.x - NAME_X - 12, 44)))
	_content.add_child(LevelPaper.body(_desc(run), Pal.SCAB_DEEP, Rect2(NAME_X, 54, SIZE.x - NAME_X - 12, 32)))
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
	_tip = LevelPaper.tip(LevelPaper.why(term.get("why", {})), TIP_W)
	_tip.position = Vector2(SIZE.x - TIP_W - 16, 27)
	add_child(_tip)


func _icon() -> StringName:
	if str(term.get("kind", "")) == "crystal":
		var cid := str(term.get("crystal", ""))
		return StringName("icon_crystal_" + (cid if cid != "" else "quartz"))
	return ICONS.get(str(term.get("kind", "")), &"icon_blood")


func _desc(run: Dictionary) -> String:
	match str(term.get("kind", "")):
		"blood":
			return tr("UI_CREDIT_DESC_BLOOD").format({"have": int(run.get("blood", 0))})
		"crystal":
			var d := DB.crystal(StringName(str(term.get("crystal", ""))))
			return tr("UI_CREDIT_DESC_CRYSTAL").format({"name": tr(d.name_key)}) if d != null \
				else tr("UI_CREDIT_DESC_CRYSTAL_NONE")
	return tr("UI_CREDIT_DESC_SHACKLE")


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
		draw_rect(Rect2(Vector2.ZERO, SIZE), Color(Pal.SCAB, 0.20 if on else 0.10))
	if _lit():
		draw_rect(Rect2(Vector2(1, 1), SIZE - Vector2(2, 2)), Pal.SCAB if available() else Pal.FLESH_DARK, false, 2.0)


func _draw_box() -> void:
	_content.draw_rect(BOX, Pal.VOID, false, 4.0)
	if on:
		var r := BOX.grow(-10)
		_content.draw_line(r.position, r.end, Pal.BLOOD, 7.0)
		_content.draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), Pal.BLOOD, 7.0)
