# Sonda części ręcznego spustu w Sklepie (Cewka Spustowa, Klucz Zwalniający; 28.12.2026) – plansza dla autora.
# Prawdziwy przystanek Sklepu; półka jest losowana (CounterSystem.new_stop) do skutku, aż leży na niej część.
# Kolejno: pierwsza część → najechanie → zakup → nowa półka z drugą → najechanie → zakup.
# godot --path . res://tests/scenes/trigger_parts_shop_probe.tscn --write-movie X.png --fixed-fps 5 -- [--lang=pl|en]
# Na stdout `MARK <nazwa> <klatka>`.
extends "res://tests/scenes/phase_hud_probe.gd"

const DRAWS := 400
const COIL := &"trigger_coil"
const KEY := &"release_key"


func _setup() -> void:
	DB.floors = DB.floors.merged({"plans": [PLAN], "generator": false}, true)
	GameAPI.start_life({"seed": 5, "overrides": {"phase.enabled": true, "phase.transitions.start_title": false}})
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
	await _show_part(COIL, KEY)
	await _show_part(KEY, COIL)
	get_tree().quit()


func _show_part(id: StringName, other: StringName) -> void:
	for i in DRAWS:
		if Run.counter.shelf.has(id) and not Run.counter.shelf.has(other):
			break
		Run.counter.new_stop()
	print("SHELF ", Run.counter.shelf, " ", Run.counter.part_chances())
	await _wait(1.4)
	_shop().hover("w:" + String(id))
	await _wait(1.2)
	_mark("hover_" + String(id))
	await _wait(0.4)
	_shop().buy("w:" + String(id))
	await _wait(1.0)
	print("OWNED ", BattleReelSystem.BattleTrigger.owned())
	_mark("bought_" + String(id))
	await _wait(0.4)
	_shop().hover("")


func _shop() -> ShopScreen:
	return get_tree().root.find_children("*", "ShopScreen", true, false).pop_front() as ShopScreen


func _mark(n: String) -> void:
	print("MARK %s %d" % [n, Engine.get_frames_drawn()])
