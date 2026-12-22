# Sonda stanów zakładek (22.12.2026): najechania, aktywne, inna otwarta, zablokowane + przejazd kursora do filmu.
# Użycie: godot … res://tests/scenes/panel_tab_hover_probe.tscn [--write-movie X.avi --fixed-fps 30] -- [--shots=<kat>]
extends "res://tests/scenes/panel_tab_active_probe.gd"

const IDS: Array[StringName] = [&"machines", &"shop", &"alembic"]


func _run() -> void:
	await _wait(0.3)
	_panel = _find(get_tree().root)
	GameAPI.start_life({"seed": 2})
	for a in GameAPI.available_actions():
		if a["id"] == &"skip_tutorial" and bool(a.get("enabled", false)):
			GameAPI.decide({"id": "skip_tutorial", "params": a.get("params", {})})
	await _wait(1.0)
	if _shots == "":
		await _film()
		get_tree().quit()
		return
	var tabs := _panel.tabs()
	_move(Vector2(700, 600))
	await _wait(0.3)
	_shot("rest")
	for id in IDS:
		_move(_center(id))
		await _wait(0.4)
		_shot("hover_%s" % id)
	for id in IDS:
		_click(_center(id))
		_move(Vector2(700, 600))
		await _wait(1.6)
		_shot("active_%s" % id)
	tabs.close()
	await _wait(1.4)
	tabs.set_process(false)
	for id in IDS:
		tabs.button(id).disabled = true
	await _wait(0.3)
	_shot("off")
	get_tree().quit()


## Kursor (rysowany – film nie nagrywa systemowego) jedzie po trzech łukach tam i z powrotem.
func _film() -> void:
	var layer := CanvasLayer.new()
	layer.layer = 100
	add_child(layer)
	var cur := Polygon2D.new()
	cur.polygon = PackedVector2Array([Vector2(0, 0), Vector2(0, 26), Vector2(7, 20), Vector2(18, 19)])
	cur.color = Pal.BONE
	layer.add_child(cur)
	var out := Vector2(1330, 760)
	var at := out
	for goal: Vector2 in [_center(IDS[0]), _center(IDS[1]), _center(IDS[2]), _center(IDS[1]), _center(IDS[0]), out]:
		for i in 18:
			var p := at.lerp(goal, smoothstep(0.0, 1.0, (i + 1) / 18.0))
			cur.position = p
			_move(p)
			await get_tree().process_frame
		at = goal
		for i in 22:
			await get_tree().process_frame
