# Ekrany jako dzieci CanvasLayer/Screens w main.tscn. show(id) instancjuje ekran z rejestru, back() wraca o poziom
# (Esc). Ekrany z PAUSING_SCREENS wolaja Hourglass.push_pause(id) przy otwarciu i pop_pause przy zamknieciu.
# instances_created – licznik instancji (test headless: zycie bez zadnej sceny).
class_name ScreenRouter
extends Node

## Ekrany z pauza piasku (powody z mechaniki/01 §2.2). M0: zaden.
const PAUSING_SCREENS: Array[StringName] = []

## Liczba zinstancjonowanych ekranow w procesie (wszystkie routery).
static var instances_created: int = 0

## Rodzic ekranow (CanvasLayer/Screens).
@export var screens_parent: Node = null

## id ekranu -> sciezka sceny.
var registry: Dictionary = {
	&"cellar": "res://scenes/cellar/cellar.tscn",
}
var _stack: Array[Dictionary] = []  # {id, node}


func register(id: StringName, scene_path: String) -> void:
	registry[id] = scene_path


func current() -> StringName:
	return _stack.back()["id"] if not _stack.is_empty() else &""


func depth() -> int:
	return _stack.size()


## Otwiera ekran na szczycie stosu. Poprzedni zostaje pod spodem (ukryty, gdy nowy nie jest nakladka).
func show(id: StringName, args: Dictionary = {}) -> Node:
	if not registry.has(id):
		push_error("ScreenRouter: nieznany ekran '%s'" % id)
		return null
	var scene_path: String = registry[id]
	if not ResourceLoader.exists(scene_path):
		push_warning("ScreenRouter: brak sceny %s (ekran '%s')" % [scene_path, id])
		return null
	var packed := load(scene_path) as PackedScene
	if packed == null:
		push_error("ScreenRouter: %s nie jest scena" % scene_path)
		return null
	var node := packed.instantiate()
	instances_created += 1
	if node.has_method(&"setup"):
		node.call(&"setup", args)
	var parent := screens_parent if screens_parent != null else self
	parent.add_child(node)
	_stack.append({"id": id, "node": node})
	if PAUSING_SCREENS.has(id):
		Hourglass.push_pause(id)
	return node


## Zamyka ekran ze szczytu (ekran bazowy zostaje). Zwraca false, gdy nie ma czego zamknac.
func back() -> bool:
	if _stack.size() <= 1:
		return false
	var top: Dictionary = _stack.pop_back()
	var id: StringName = top["id"]
	if PAUSING_SCREENS.has(id):
		Hourglass.pop_pause(id)
	(top["node"] as Node).queue_free()
	return true


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"ui_cancel") and back():
		get_viewport().set_input_as_handled()
