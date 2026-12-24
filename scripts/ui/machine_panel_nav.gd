# MachinePanelNav – dwie delikatne strzałki po bokach Maszyny na karcie (autor 24.12.2026: zamiast rzędu miniatur):
# sam pikselowy grot `bone_shade` z obrysem `void`, bez koła i ramki; najechany – `bone`, wciśnięty – `flesh`.
# Klik = sąsiednia stojąca Maszyna (kolejność jak w snapshocie, w kółko). Stoi jedna – strzałek nie ma.
# Węzeł stoi w środku Maszyny; siatka grotu ×4 – ta sama co bryły na scenie. Tylko wygląd.
class_name MachinePanelNav
extends Control

## Strzałka w lewo (−1) albo w prawo (1).
signal chosen(delta: int)

const PX := 4.0
const REACH := 296.0  # od środka Maszyny do środka grotu
const HIT := Vector2(84, 148)  # pole kliknięcia – większe niż grot
## Grot w prawo: X – obrys, O – wypełnienie.
const ROWS: Array[String] = [
	"XXXX......",
	"XOOXX.....",
	"XXOOXX....",
	".XXOOXX...",
	"..XXOOXX..",
	"...XXOOXX.",
	"....XXOOXX",
	".....XXOOX",
	"....XXOOXX",
	"...XXOOXX.",
	"..XXOOXX..",
	".XXOOXX...",
	"XXOOXX....",
	"XOOXX.....",
	"XXXX......",
]

var _count := 0
var _hot := 0
var _down := 0


func _init() -> void:
	name = "Nav"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for dir: int in [-1, 1]:
		var c := Control.new()
		c.name = "Next" if dir > 0 else "Prev"
		c.size = HIT
		c.position = Vector2(REACH * dir, 0) - HIT * 0.5
		c.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
		c.draw.connect(_draw_arrow.bind(c, dir))
		c.mouse_entered.connect(_point.bind(c, dir, true))
		c.mouse_exited.connect(_point.bind(c, dir, false))
		c.gui_input.connect(_on_input.bind(c, dir))
		add_child(c)


## `machines` – wpisy snapshotu, `current` – numer sztuki na karcie; w dymku nazwa sąsiedniej Maszyny.
func setup(machines: Array, current: int) -> void:
	_count = machines.size()
	visible = _count > 1
	if not visible:
		return
	var ids := machines.map(func(m: Dictionary) -> int: return int(m["id"]))
	for dir: int in [-1, 1]:
		var m: Dictionary = machines[posmod(ids.find(current) + dir, _count)]
		var def := DB.machine(StringName(str(m["def"]))) as MachineDef
		(get_child(0 if dir < 0 else 1) as Control).tooltip_text = tr(def.name_key)


func count() -> int:
	return _count


func _on_input(e: InputEvent, c: Control, dir: int) -> void:
	var mb := e as InputEventMouseButton
	if mb == null or mb.button_index != MOUSE_BUTTON_LEFT:
		return
	_down = dir if mb.pressed else 0
	c.queue_redraw()
	if mb.pressed:
		AudioHub.play("ui_click")
		chosen.emit(dir)


func _point(c: Control, dir: int, on: bool) -> void:
	_hot = dir if on else (0 if _hot == dir else _hot)
	if on:
		AudioHub.play("ui_hover")
	c.queue_redraw()


func _draw_arrow(c: Control, dir: int) -> void:
	var col := Pal.BONE_SHADE
	if _down == dir:
		col = Pal.FLESH
	elif _hot == dir:
		col = Pal.BONE
	var w := ROWS[0].length()
	var at := ((HIT - Vector2(w, ROWS.size()) * PX) * 0.5).round()
	for y in ROWS.size():
		for x in w:
			var k := ROWS[y][x if dir > 0 else w - 1 - x]
			if k != ".":
				c.draw_rect(Rect2(at + Vector2(x, y) * PX, Vector2(PX, PX)), col if k == "O" else Pal.VOID)
