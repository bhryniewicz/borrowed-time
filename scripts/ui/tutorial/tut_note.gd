# Druk pani z Kadr (27.12.2026): papier firmy z czerwonym paskiem UNDEVIL INC. bez kodu, pod nim wpisuje się tekst
# punktu, niżej zadanie z odręczną kratką, którą po udanej czynności odhacza (`tick`). Licznik punktów drobno w rogu.
# Reszta jak w tut_bubble.gd (pisanie, wtrącone linie, DALEJ).
extends "res://scripts/ui/tutorial/tut_bubble.gd"

const PAPER := &"form_tutorial"
const PAPER_SLIM := &"form_tutorial_slim"
const CHECK := &"tut_point_a_check"
const SHADOW := Vector2(6, 8)
const HEAD_PX := 16
const TASK_PX := 20
const TASK_H := 50.0
const CHECK_SC := 0.8
const CHECK_BACK := Vector2(8, 6)  # kratka stoi w swojej klatce z zapasem
const COUNT_PX := 14
const COUNT_UP := 40.0  # od dołu druku
const SLIM_W := 300.0
const LOW := 150.0

var ticked := false
var _shade: NinePatchRect
var _firm: Label
var _head: Label
var _task: Label
var _box: TextureRect
var _tick_t := -1.0


func _init(w := 372.0, font_px := 22) -> void:
	super(PAPER if w > SLIM_W else PAPER_SLIM, w, font_px)
	name = "Note"
	mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_shade = ART.bubble(_id)
	_shade.position = SHADOW
	_shade.self_modulate = Color(Pal.VOID_DEEP, 0.6)
	add_child(_shade)
	move_child(_shade, 0)
	var band := ART.rect(UiAssets.entry(_id)["band"])
	band.size.x += w - ART.frame_px(_id).x
	_firm = LevelPaper.ink(tr("UI_FORM_COMPANY"), HEAD_PX, Pal.BONE, band.grow_individual(-10, 0, -10, 0))
	_firm.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_firm)
	_head = ART.typed("", COUNT_PX, Pal.FLESH_DARK, Rect2())
	add_child(_head)
	_task = ART.typed("", TASK_PX, Pal.BLOOD, Rect2())
	_task.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	add_child(_task)
	_box = TextureRect.new()
	_box.name = "Check"
	_box.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_box.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_box.size = ART.frame_px(CHECK) * CHECK_SC
	add_child(_box)
	next.kind = BUTTON.Kind.LOOP
	next.fit_size()


## Licznik i zadanie („” – bez kratki); przed `say`.
func set_plan(head: String, task: String) -> void:
	_head.text = head
	_task.text = task
	ticked = false
	_tick_t = -1.0
	_show_check(0)


## Samo zadanie, bez pisania kwestii od nowa.
func set_task(task: String) -> void:
	if task != _task.text and not ticked:
		_task.text = task
		_layout()


func _next_kind() -> int:
	return BUTTON.Kind.LOOP


func has_task() -> bool:
	return _task.text != ""


func tick() -> void:
	if _task.text == "" or ticked:
		return
	ticked = true
	finish()
	_tick_t = 0.0
	if Settings.reduce_motion:
		_show_check(99)


func _show_check(i: int) -> void:
	_box.texture = ART.cell(CHECK, clampi(i, 0, int(UiAssets.entry(CHECK)["frames"]) - 1))


func _process(delta: float) -> void:
	super(delta)
	if _tick_t >= 0.0 and not Settings.reduce_motion:
		_tick_t += delta
		_show_check(int(_tick_t * float(UiAssets.entry(CHECK)["fps"])))


func _layout() -> void:
	if _box == null:  # jeszcze w _init dymka
		return
	var m: Dictionary = UiAssets.entry(_id)["content_margin"]
	var x := float(m["left"])
	var w := width - x - float(m["right"])
	var y := float(m["top"])
	var h := text_height(w)
	_label.position = Vector2(x, y)
	_label.size = Vector2(w, h)
	y += h + 8.0
	var job := _task.text != "" and _foot
	_box.visible = job
	_task.visible = job
	if job:
		_box.position = Vector2(x, y) - CHECK_BACK
		var tx := x + _box.size.x - 8.0
		DocFont.apply(_task, ART.fit(DocFont.REGULAR, _task.text, TASK_PX, x + w - tx), false)
		_task.position = Vector2(tx, y)
		_task.size = Vector2(x + w - tx, TASK_H - 8.0)
		y += TASK_H
	if _foot and next.visible:
		var nx := x + w - next.size.x + 6.0
		if next.kind == BUTTON.Kind.ART_STRIP:
			nx = x + (w - next.size.x) * 0.5
		next.position = Vector2(nx, y).round()
		y += next.size.y
	elif _head.text != "":
		y += COUNT_PX
	size = Vector2(width, maxf(LOW, ceilf(y + float(m["bottom"]))))
	_head.position = Vector2(x, size.y - COUNT_UP)  # przy zadaniu z prawej, przy DALEJ z lewej
	_head.size = Vector2(w, COUNT_PX + 4.0)
	_head.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT if job else HORIZONTAL_ALIGNMENT_LEFT
	_bg.size = size
	_shade.size = size
