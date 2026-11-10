# Ekrany jako dzieci CanvasLayer/Screens w main.tscn. show(id) instancjuje ekran z rejestru, back() wraca o poziom
# (Esc). Ekrany z PAUSING_SCREENS wolaja Hourglass.push_pause(id) przy otwarciu i pop_pause przy zamknieciu.
# instances_created – licznik instancji (test headless: zycie bez zadnej sceny).
# M12: kazda zmiana ekranu na szczycie -> EventBus screen_changed {id, from, depth} (muzyka per ekran – Audio,
# Analityk/samouczek). Esc (ui_cancel): back(); na ekranie bazowym zdarzenie idzie dalej (main.gd – menu pauzy).
# E7 (D185): dziecko `Transition` (scenes/ui/transition_layer.tscn) – przejścia v3 nad ekranami; słucha EventBus
# screen_opened/closed samo, API routera bez zmian, pauza piasku bez zmian.
class_name ScreenRouter
extends Node

## Ekrany z pauza piasku (powody z mechaniki/01 §2.2). M0: zaden.
const PAUSING_SCREENS: Array[StringName] = []

## Liczba zinstancjonowanych ekranow w procesie (wszystkie routery).
static var instances_created: int = 0

## Rodzic ekranow (CanvasLayer/Screens).
@export var screens_parent: Node = null
## M12: ekrany, ktorych Esc nie zdejmuje (menu pauzy/glowne, ostrzezenie, intro – obsluga w main.gd).
var esc_locked: Array[StringName] = []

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
	var prev := current()
	parent.add_child(node)
	_stack.append({"id": id, "node": node})
	_emit_changed(prev)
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
	_emit_changed(id)
	return true


## Zdejmuje wszystkie ekrany do bazowego (Piwnica). Zwraca liczbe zdjetych.
func back_to_base() -> int:
	var n := 0
	while back():
		n += 1
	return n


func _emit_changed(prev: StringName) -> void:
	EventBus.emit(&"screen_changed", {"id": String(current()), "from": String(prev), "depth": _stack.size()})


func _unhandled_input(event: InputEvent) -> void:
	if esc_locked.has(current()):
		return
	if event.is_action_pressed(&"ui_cancel") and back():
		get_viewport().set_input_as_handled()
