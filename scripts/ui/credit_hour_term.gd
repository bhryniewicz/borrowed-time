# CreditHourTerm – jeden warunek na druku działu kadr: kratka, ikona, nazwa z ceną (`label_key` ze snapshotu) i zdanie
# skutku. Niespełniony warunek jest wyszarzony i nie da się go zaznaczyć; najechanie / fokus dopisuje powód
# (`why`). Klik, Enter albo numer → `chosen`. Nic nie liczy.
class_name CreditHourTerm
extends Control

signal chosen(id: String)

const SIZE := Vector2(828, 98)
const BOX := Rect2(16, 27, 44, 44)
const ICON := Rect2(80, 13, 92, 72)
const NAME_X := 192.0
const NAME_PX := 36
const TEXT_PX := 23
const TIGHT_H := 70.0  # ciaśniejszy wiersz, gdy na druku jest klauzula losowa
const WHY_W := 210.0  # powód blokady przy prawej krawędzi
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
var _title: Label
var _up := 0.0  # o tyle wyżej leży treść w ciaśniejszym wierszu


func _init(p_term: Dictionary, run: Dictionary, tight := false) -> void:
	term = p_term
	name = "Term_" + id()
	size = Vector2(SIZE.x, TIGHT_H) if tight else SIZE
	_up = 14.0 if tight else 0.0
	focus_mode = Control.FOCUS_ALL
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if available() else Control.CURSOR_FORBIDDEN
	_content = Control.new()
	_content.size = size
	_content.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_content.modulate.a = 1.0 if available() else OFF_A
	_content.draw.connect(_draw_box)
	add_child(_content)
	var box := Rect2(90, 4, 72, 62) if tight else ICON
	var icon := UiAssets.boxed(_icon(), box.size)
	icon.position = box.position
	icon.size = box.size
	_content.add_child(icon)
	var label := tr(str(term.get("label_key", ""))).format(term.get("label_args", {}))
	var pull := 2.0 if tight else 0.0  # nazwa i opis bliżej siebie
	var w := SIZE.x - NAME_X - 12
	var title := LevelPaper.ink(label, NAME_PX, Pal.INK, Rect2(NAME_X, 14 - _up + pull, w, 44))
	DocFont.apply(title, NAME_PX)
	_content.add_child(title)
	_title = title
	var desc := LevelPaper.body(_desc(run), Pal.SCAB_DEEP, Rect2(NAME_X, 57 - _up - pull, w, 32))
	DocFont.apply(desc, TEXT_PX)
	_content.add_child(desc)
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


func _desc(run: Dictionary) -> String:
	match str(term.get("kind", "")):
		"blood":
			return tr("UI_CREDIT_DESC_BLOOD").format({"have": int(run.get("blood", 0))})
		"crystal":
			var d := DB.crystal(StringName(str(term.get("crystal", ""))))
			return tr("UI_CREDIT_DESC_CRYSTAL").format({"name": tr(d.name_key)}) if d != null \
				else tr("UI_CREDIT_DESC_CRYSTAL_NONE")
	return tr("UI_CREDIT_DESC_SHACKLE")


## Cena tego warunku razy `k` (atrapa makiety klauzuli losowej – prawdziwą liczbę poda CreditSystem).
func price(k: int) -> String:
	var args: Dictionary = (term.get("label_args", {}) as Dictionary).duplicate()
	if args.has("n"):
		args["n"] = int(args["n"]) * k
	return tr(str(term.get("label_key", ""))).format(args)


## Podwójna kara: stara cena skreślona, nowa w zdaniu pod spodem.
func strike(new_price: String) -> void:
	var font := _title.get_theme_font(&"font")
	var w := font.get_string_size(_title.text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, NAME_PX).x
	var y := _title.position.y + 21.0
	var line := Line2D.new()
	line.points = [Vector2(NAME_X - 8, y + 4), Vector2(NAME_X + w * 0.5, y - 1), Vector2(NAME_X + w + 8, y + 2)]
	line.width = 5.0
	line.default_color = Pal.BLOOD
	line.antialiased = true
	_content.add_child(line)
	var desc := _content.get_child(_title.get_index() + 1) as Label
	desc.text = new_price
	desc.uppercase = true
	desc.position.y -= 3
	desc.add_theme_color_override(&"font_color", Pal.BLOOD)
	DocFont.apply(desc, 28, true)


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
	var box := Rect2(BOX.position - Vector2(0, _up), BOX.size)
	_content.draw_rect(box, Pal.VOID, false, 4.0)
	if on:
		var r := box.grow(-10)
		_content.draw_line(r.position, r.end, Pal.BLOOD, 7.0)
		_content.draw_line(Vector2(r.end.x, r.position.y), Vector2(r.position.x, r.end.y), Pal.BLOOD, 7.0)
