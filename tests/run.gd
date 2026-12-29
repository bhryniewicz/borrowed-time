# Uruchamia wszystkie testy GUT headless: godot --headless -s tests/run.gd  (kod wyjscia = wynik testow).
# Zapis gracza i ustawienia sa wylaczone na czas testow (Save.enabled = false, Settings.persist = false).
# Q-228: wszystkie sciezki user:// gracza (save.json, run.json, settings.cfg) podmienione na testowe – testy, ktore
# wlaczaja Save.enabled, nie czytaja ani nie kasuja prawdziwego zapisu (test_user_isolation.gd pilnuje).
extends SceneTree

## tests/scenes (M3, Q-054): tylko pliki test_*.gd (Grafik + Mechanik); *_probe.gd to sceny do zrzutow.
const TEST_DIRS: Array[String] = ["res://tests/unit", "res://tests/stats", "res://tests/sim", "res://tests/scenes"]
## Pliki testow w user://test_tmp/<pid>/ – dwa procesy Godota naraz nie nadpisuja sobie zapisow i dziennikow.
const TMP := preload("res://tests/tmp_paths.gd")
## Magazyn tekstur atrapy renderera (headless) nie jest bezpieczny dla watkow: wczytywanie tasm automatu w tle
## (reel_grid.gd), gdy glowny watek tez laduje grafiki, daje losowo 'Parameter "t" is null'. Testy scen maja te tasmy
## w pamieci od poczatku, wiec watek nie powstaje; bez nich zostaje test, ktory sprawdza samo wczytywanie w tle.
const TAPES := "res://assets/anim/reels/reels.tres"
const TAPE_LOAD_TEST := "res://tests/scenes/test_reel_grid_tape_load.gd"

var _tapes: Resource = null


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
	# Wiele plikow wlacza GameAPI.sim_mode w before_each i nie zdejmuje – nastepny plik zaczyna od wartosci domyslnej.
	var api := root.get_node(^"/root/GameAPI")
	(runner.call(&"get_gut") as Object).connect(&"start_script", func(s: Object) -> void:
		api.set(&"sim_mode", false)
		_hold_tapes(str(s.get(&"path"))))
	runner.call(&"run_tests")


func _hold_tapes(script_path: String) -> void:
	if not script_path.begins_with("res://tests/scenes/") or script_path == TAPE_LOAD_TEST:
		_tapes = null
	elif _tapes == null:
		_tapes = load(TAPES)


func _finalize() -> void:
	_tapes = null
	TMP.clear()
