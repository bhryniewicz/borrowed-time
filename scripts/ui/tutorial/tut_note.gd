# Notatka pani z Kadr: wydarta kartka na pinezce (`tut_point_a_note`), punkt programu, kwestia i zadanie z odręczną
# kratką, którą po udanej czynności odhacza (`tick`). Reszta jak w tut_bubble.gd (pisanie, wtrącone linie, przyciski).
extends "res://scripts/ui/tutorial/tut_bubble.gd"

const PAPER := &"tut_point_a_note"
const CHECK := &"tut_point_a_check"
const HEAD_AT := Vector2(62, 20)
const HEAD_PX := 16
const HEAD_H := 28.0
const TASK_PX := 20
const TASK_H := 50.0
const CHECK_SC := 0.8
const CHECK_BACK := Vector2(8, 6)  # kratka stoi w swojej klatce z zapasem
const PIN := Vector2(26, 18)
const SLIM_W := 300.0  # węższa kartka ma mniejszy margines
const SLIM_X := Vector2(30, 26)
const TILT := -0.8  # stopnie; przechyla się sam papier
const LOW := 150.0

var ticked := false
var _head: Label
var _task: Label
var _box: TextureRect
var _tick_t := -1.0


func _init(w := 372.0, font_px := 22) -> void:
	super(PAPER, w, font_px)
	name = "Note"
	_bg.pivot_offset = PIN
	_bg.rotation_degrees = TILT
	_head = ART.typed("", HEAD_PX, Pal.BLOOD, Rect2(HEAD_AT, Vector2(w - 100.0, 22.0)))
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


## Nagłówek i zadanie („” – bez kratki); przed `say`.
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
	var m: Dictionary = UiAssets.entry(PAPER)["content_margin"]
	var x := float(m["left"]) if width > SLIM_W else SLIM_X.x
	var w := width - x - (float(m["right"]) if width > SLIM_W else SLIM_X.y)
	var y := float(m["top"]) + HEAD_H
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
	if _foot:
		var foot := maxf(skip.size.y, next.size.y if next.visible else 0.0)
		skip.px = ART.fit(DocFont.REGULAR, skip.text, 15, w - (next.size.x + 10.0 if next.visible else 0.0))
		skip.fit_size()
		skip.position = Vector2(x, y + (foot - skip.size.y) * 0.5).round()
		next.position = Vector2(x + w - next.size.x + 6.0, y + (foot - next.size.y) * 0.5).round()
		y += foot
	size = Vector2(width, maxf(LOW, ceilf(y + float(m["bottom"]))))
	_bg.size = size
