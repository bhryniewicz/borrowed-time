# Sonda podglądu „minęły Lata” (YearsScrollPreview, 17.12.2026): wejście, najechanie na każdy papirus po kolei
# (zdarzenia myszy wpychane do viewportu), wybór środkowego (Kajdany), powrót do wejścia, wybór prawego (Pakt), koniec.
# Użycie: godot --path . res://tests/scenes/years_scroll_probe.tscn --write-movie <out>.avi --fixed-fps 60
#   (`-- --still` – sama klatka po wejściu: --write-movie <out>.png --fixed-fps 5 --quit-after 12)
extends Control

const PREVIEW := preload("res://scenes/ui/years_scroll_preview.tscn")
## [czas s, akcja, papirus]
const SCRIPT_STEPS := [
	[2.3, "hover", 0], [3.1, "hover", 1], [3.9, "hover", 2], [4.6, "hover", 1], [5.0, "click", 1],
	[8.6, "hover", 2], [9.2, "click", 2], [11.4, "hover", 0], [12.2, "end", 0],
]

var _p: YearsScrollPreview
var _t := 0.0
var _step := 0
var _still := false


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_still = "--still" in OS.get_cmdline_user_args()
	_p = PREVIEW.instantiate() as YearsScrollPreview
	add_child(_p)


func _process(delta: float) -> void:
	_t += delta
	if _still or _step >= SCRIPT_STEPS.size():
		return
	var st: Array = SCRIPT_STEPS[_step]
	if _t < float(st[0]):
		return
	_step += 1
	var sc := _p.scrolls()
	var i := int(st[2])
	match str(st[1]):
		"hover":
			if i < sc.size():
				_mouse(sc[i].get_global_rect().get_center() + Vector2(0, 40))
		"click":
			if i < sc.size():
				var at := sc[i].get_global_rect().get_center() + Vector2(0, 40)
				_mouse(at)
				_click(at)
		"end":
			get_tree().quit()


func _mouse(at: Vector2) -> void:
	var m := InputEventMouseMotion.new()
	m.position = at
	m.global_position = at
	get_viewport().push_input(m)


func _click(at: Vector2) -> void:
	for pressed in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = pressed
		b.position = at
		b.global_position = at
		get_viewport().push_input(b)
