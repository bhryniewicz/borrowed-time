# Beben (Ruletka, M7): czolo bebna jako pikselowe kolo ASH-LIGHT z konturem VOID i komorami ui_icon_chamber_* ×2
# w szesciokacie; komora strzalu u gory (wskaznik ui_icon_wheel_pointer). Naboje = wybrana opcja (1/3/5).
# Obrot skokowo o jedna komore (spin_to), coraz wolniej; reduce_motion – od razu. Liczba komor z TrapDef.roulette_slots.
class_name DrumView
extends Control

signal stopped

const CHAMBER_EMPTY := preload("res://assets/sprites/ui/ui_icon_chamber_empty.png")
const CHAMBER_LOADED := preload("res://assets/sprites/ui/ui_icon_chamber_loaded.png")
const POINTER := preload("res://assets/sprites/ui/ui_icon_wheel_pointer.png")
const ICON_SCALE := 2
const RING := 22
const FACE := 33

var slots: int = 6
var loaded: Array[bool] = []
## Komora pod wskaznikiem (u gory).
var top: int = 0
var _icons: Array[TextureRect] = []


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size = Vector2(FACE * 2 + 2, FACE * 2 + 12)
	size = custom_minimum_size


func setup(slot_count: int) -> void:
	slots = maxi(slot_count, 1)
	for c in get_children():
		remove_child(c)
		c.queue_free()
	_icons.clear()
	var outline := PixelDisc.new().setup(Pal.VOID, FACE + 1)
	outline.position = Vector2(0, 10)
	add_child(outline)
	var face := PixelDisc.new().setup(Pal.ASH_LIGHT, FACE)
	face.position = Vector2(1, 11)
	add_child(face)
	var hub := PixelDisc.new().setup(Pal.VOID, 4)
	hub.position = Vector2(FACE + 1 - 4, FACE + 11 - 4)
	add_child(hub)
	for i in slots:
		var r := UiUtil.sprite(CHAMBER_EMPTY, ICON_SCALE)
		add_child(r)
		_icons.append(r)
	var ptr := UiUtil.sprite(POINTER, ICON_SCALE)
	ptr.position = Vector2(FACE + 1 - POINTER.get_width(), 0)
	add_child(ptr)
	set_bullets(1)


## Wybor opcji: k nabojow w kolejnych komorach (od komory pod wskaznikiem w prawo – czytelny podglad ryzyka).
func set_bullets(k: int) -> void:
	loaded.clear()
	for i in slots:
		loaded.append(i < k)
	top = slots - 1 if k < slots else 0
	_layout()


func _layout() -> void:
	var c := Vector2(FACE + 1, FACE + 11)
	var half := Vector2(CHAMBER_EMPTY.get_size()) * ICON_SCALE / 2.0
	for i in slots:
		# Pozycja i liczona wzgledem komory pod wskaznikiem (top) – obrot = przesuniecie top.
		var k := posmod(i - top, slots)
		var a := TAU * float(k) / float(slots)
		var p := c + Vector2(sin(a), -cos(a)) * RING - half
		_icons[i].position = p.round()
		_icons[i].texture = CHAMBER_LOADED if loaded[i] else CHAMBER_EMPTY


## Obrot do komory pustej (bullet = false) albo z nabojem; ostatecznie stopped.
func spin_to(bullet: bool) -> void:
	var target := top
	for k in slots:
		var i := posmod(top + 3 + k, slots)
		if loaded[i] == bullet:
			target = i
			break
	if Settings.reduce_motion or not is_inside_tree():
		top = target
		_layout()
		stopped.emit()
		return
	var steps := slots * 2 + posmod(target - top, slots)
	var tw := create_tween()
	for s in steps:
		tw.tween_interval(0.03 + 0.12 * pow(float(s) / float(steps), 3.0))
		tw.tween_callback(func() -> void:
			top = (top + 1) % slots
			_layout())
	tw.tween_callback(func() -> void: stopped.emit())
