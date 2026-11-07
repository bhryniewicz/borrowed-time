# Klawisze debug M9 (brief M9 – lista plików; tylko build debug, wyłącznie przez GameAPI.decide – te same akcje co
# boty z --allow-debug): F10 = `debug_add_years` (+n lat z `debug.years_step`), Shift+F10 = `debug_set_circle`
# (kolejny Krąg z listy akcji – po ostatnim pierwszy). Pozostałe F-klawisze obsługuje main.gd.
class_name DebugKeys
extends Node


func _unhandled_input(event: InputEvent) -> void:
	if not OS.is_debug_build() or not event is InputEventKey:
		return
	var k := event as InputEventKey
	if not k.pressed or k.echo or k.keycode != KEY_F10:
		return
	if k.shift_pressed:
		_next_circle()
	else:
		_decide_first(&"debug_add_years")
	get_viewport().set_input_as_handled()


func _decide_first(id: StringName) -> void:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == id and bool(a.get("enabled", false)):
			GameAPI.decide({"id": id, "params": a["params"]})
			return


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
