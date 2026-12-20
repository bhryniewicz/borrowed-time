# Uruchamia wszystkie testy GUT headless: godot --headless -s tests/run.gd  (kod wyjscia = wynik testow).
# Zapis gracza i ustawienia sa wylaczone na czas testow (Save.enabled = false, Settings.persist = false).
# Q-228: wszystkie sciezki user:// gracza (save.json, run.json, settings.cfg) podmienione na testowe – testy, ktore
# wlaczaja Save.enabled, nie czytaja ani nie kasuja prawdziwego zapisu (test_user_isolation.gd pilnuje).
extends SceneTree

## tests/scenes (M3, Q-054): tylko pliki test_*.gd (Grafik + Mechanik); *_probe.gd to sceny do zrzutow.
const TEST_DIRS: Array[String] = ["res://tests/unit", "res://tests/stats", "res://tests/sim", "res://tests/scenes"]
## Pliki testow w user://test_tmp/<pid>/ – dwa procesy Godota naraz nie nadpisuja sobie zapisow i dziennikow.
const TMP := preload("res://tests/tmp_paths.gd")


func _initialize() -> void:
	_main.call_deferred()


func _main() -> void:
	await process_frame
	TMP.clear()  # pozostalosci po procesie o tym samym pid
	var save := root.get_node(^"/root/Save")
	save.set(&"enabled", false)
	save.set(&"path", TMP.path("test_save.json"))
	save.set(&"run_path", TMP.path("test_run.json"))  # setter czysci pamiec podreczna read_run()
	var settings := root.get_node(^"/root/Settings")
	settings.set(&"persist", false)
	settings.set(&"path", TMP.path("test_settings.cfg"))
	# D250: okna samouczka wylaczone w testach (kwestie jak dymki – stare testy nie czekaja na tutorial_next).
	# Testy okna (test_tutorial_modal.gd) wlaczaja je w before_each i przywracaja w after_each.
	(load("res://scripts/systems/tutorial_system.gd") as GDScript).set(&"modal_enabled", false)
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
	# Opcjonalnie jeden test (fragment nazwy): GUT_TEST_NAME="test_bonus_trigger".
	var name_part := OS.get_environment("GUT_TEST_NAME")
	if name_part != "":
		opts["unit_test_name"] = name_part
	var runner: Node = (load("res://addons/gut/gui/GutRunner.tscn") as PackedScene).instantiate()
	runner.call(&"set_gut_config", config)
	root.add_child(runner)
	runner.call(&"run_tests")


func _finalize() -> void:
	TMP.clear()
