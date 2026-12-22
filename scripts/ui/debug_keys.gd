# Klawisz debug (tylko build debug, wyłącznie przez GameAPI.decide – ta sama akcja co boty z --allow-debug):
# F10 = `debug_set_circle` (kolejny Krąg z listy akcji – po ostatnim pierwszy). Pozostałe F-klawisze – main.gd.
class_name DebugKeys
extends Node


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not event is InputEventKey:
		return
	var k := event as InputEventKey
	if not k.pressed or k.echo or k.keycode != KEY_F10:
		return
	_next_circle()
	get_viewport().set_input_as_handled()


## Kolejny Krąg po `Meta.circle_unlocked` (akcja bieżącego Kręgu jest zablokowana – `chosen`).
func _next_circle() -> void:
	var opts: Array[Dictionary] = []
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"debug_set_circle" and bool(a.get("enabled", false)):
			opts.append(a)
	if opts.is_empty():
		return
	var pick: Dictionary = opts[0]
	for a in opts:
		if int(a["params"]["circle"]) > Meta.circle_unlocked:
			pick = a
			break
	GameAPI.decide({"id": &"debug_set_circle", "params": pick["params"]})
