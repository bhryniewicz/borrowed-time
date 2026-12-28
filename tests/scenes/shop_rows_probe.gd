# Sonda rzędu Sklepu (28.12.2026): prawdziwy przystanek Sklepu, kolejno liczba towarów i stan resetu z CASES.
# godot --path . res://tests/scenes/shop_rows_probe.tscn --fixed-fps 10 -- --shots=<katalog> [--lang=pl|en]
extends "res://tests/scenes/phase_hud_probe.gd"

## [towary, reset: available | used | none, najechany kamień]
const CASES: Array[Array] = [[3, "available", "reset"], [3, "none", ""], [4, "used", ""], [5, "used", ""],
	[5, "none", ""], [6, "available", ""], [7, "available", ""], [7, "used", ""], [7, "none", ""]]


func _setup() -> void:
	DB.floors = DB.floors.merged({"plans": [PLAN], "generator": false}, true)
	GameAPI.start_life({"seed": 5, "overrides": {"phase.enabled": true, "phase.transitions.start_title": false,
		"phase.time_sources": ["counter:hour_vial", "counter:bloodletting"]}})
	Run.earn(&"blood", 900, &"probe")
	Run.earn(&"souls", 400, &"probe")
	_build_traps()
	for l: Node in get_tree().root.find_children("*", "Label", true, false):
		if l.get_script() != null and str((l.get_script() as Script).resource_path).ends_with("debug_overlay.gd"):
			(l as Label).hide()
	_skip_to(PhaseSystem.SHOP, 1, 1)
	while _shop() == null or SceneTransition3D.covering(get_tree()):
		await get_tree().process_frame
	await _wait(1.0)
	for c in CASES:
		await _case(int(c[0]), str(c[1]), str(c[2]))
	get_tree().quit()


func _case(n: int, reset: String, over: String) -> void:
	DB.balance.override("counter.shelf_by_floor", [n])
	DB.balance.override("counter.reset_chance", 0.0 if reset == "none" else 1.0)
	Run.counter.reset_floor = 0
	Run.counter.shelf.clear()
	Run.counter.new_stop()
	if reset == "used":
		Run.counter.reset_floor = CounterSystem.floor_no()
	_shop().refresh()
	_shop().hover(over)
	await _wait(1.0)
	print("CASE ", n, " ", reset, " ", Run.counter.shelf, " ", Run.counter.reset_state())
	get_viewport().get_texture().get_image().save_png("%s/s_%d_%s.png" % [_arg["shots"], n, reset])
	_shop().hover("")


func _shop() -> ShopScreen:
	return get_tree().root.find_children("*", "ShopScreen", true, false).pop_front() as ShopScreen
