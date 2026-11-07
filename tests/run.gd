# Uruchamia wszystkie testy GUT headless: godot --headless -s tests/run.gd  (kod wyjscia = wynik testow).
# Zapis gracza i ustawienia sa wylaczone na czas testow (Save.enabled = false, Settings.persist = false).
extends SceneTree

## tests/scenes (M3, Q-054): tylko pliki test_*.gd (Grafik + Mechanik); *_probe.gd to sceny do zrzutow.
const TEST_DIRS: Array[String] = ["res://tests/unit", "res://tests/stats", "res://tests/sim", "res://tests/scenes"]


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	await process_frame
	var save := root.get_node(^"/root/Save")
	save.set(&"enabled", false)
	save.set(&"path", "user://test_save.json")
	var settings := root.get_node(^"/root/Settings")
	settings.set(&"persist", false)
	settings.set(&"path", "user://test_settings.cfg")
	var config: Variant = load("res://addons/gut/gut_config.gd").new()
	var opts: Dictionary = config.get(&"options")
	opts["dirs"] = TEST_DIRS
	opts["include_subdirs"] = true
	opts["prefix"] = "test_"
	opts["suffix"] = ".gd"
	opts["should_exit"] = true
	opts["log_level"] = 1
	opts["hide_orphans"] = true
	# Opcjonalnie wybrane pliki: GUT_TESTS="res://tests/unit/test_x.gd,res://tests/unit/test_y.gd".
	var only := OS.get_environment("GUT_TESTS")
	if only != "":
		opts["dirs"] = []
		opts["tests"] = Array(only.split(","))
	var runner: Node = (load("res://addons/gut/gui/GutRunner.tscn") as PackedScene).instantiate()
	runner.call(&"set_gut_config", config)
	root.add_child(runner)
	runner.call(&"run_tests")
