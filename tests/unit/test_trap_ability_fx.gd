# Efekty umiejętności pułapek (scripts/ui/trap_abilities/): każdy skrypt się wczytuje, taśmy z data/trap_ability_fx/
# mają pliki o zgodnym rozmiarze, a dyspozytor pokazuje odpalenie, barierę i sprząta po sobie.
extends GutTest

const Flow := preload("res://tests/fixtures/ability_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const DIR := "res://scripts/ui/trap_abilities/"
const DATA := "res://data/trap_ability_fx/"
const TRAP := "seal_generator"


func after_each() -> void:
	Settings.reduce_motion = false
	Flow.stop()


func test_scripts_load() -> void:
	for f in DirAccess.get_files_at(DIR):
		if not f.ends_with(".gd"):
			continue
		var s := load(DIR + f) as GDScript
		assert_true(s != null and s.can_instantiate(), "%s się kompiluje" % f)
		if not f.begins_with("_"):
			assert_not_null(DB.machine(StringName(f.get_basename())), "%s = id pułapki" % f)
			assert_true(s.new().has_method("play_cast"), "%s dziedziczy po _base.gd" % f)


func test_tapes_match_files() -> void:
	assert_true(DirAccess.dir_exists_absolute(DATA), "katalog efektów")
	for f in DirAccess.get_files_at(DATA):
		if not f.ends_with(".json"):
			continue
		var d: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(DATA + f))
		for t: String in d.get("tapes", {}):
			var c: Dictionary = d["tapes"][t]
			var tex := load(str(c["texture"])) as Texture2D
			assert_not_null(tex, "%s: %s ma plik" % [f, t])
			if tex != null:
				assert_eq(tex.get_width(), int(c["frame_w"]) * int(c["frames"]), "%s: szerokość %s" % [f, t])
			assert_lt(int(c.get("hit_frame", 0)), int(c["frames"]), "%s: hit_frame %s" % [f, t])


## Prawdziwa Piwnica: odpalenie tworzy ścianę, koniec ją zdejmuje, start nowego życia czyści wszystko.
func _run_wall(calm: bool) -> void:
	Settings.reduce_motion = calm
	Flow.start(TRAP)
	var m: MachineSystem.MachineInst = Flow.build([TRAP, "sin_archive"])[0]
	var cellar := CELLAR.instantiate()
	add_child_autofree(cellar)
	Flow.creature()
	await wait_process_frames(2)
	var hub: Control = cellar._ability_fx
	assert_true(Flow.fire(m), "odpaliła się")
	await wait_process_frames(3)
	var id := int(Run.traps.field.zones[0].id)
	var wall: Control = hub.zone_view(id)
	assert_not_null(wall, "ściana stoi")
	assert_eq(wall.traps.size(), 2, "osłania dwie pułapki")
	assert_gt(wall._plates.size(), 0, "ma płyty")
	assert_eq(hub._says.size(), 1, "dymek z nazwą")
	assert_true(hub.floor_view.view(m.id)._ability.visible, "wskaźnik gotowości")
	Run.traps.field.end_zone(Run.traps.field.zones[0], &"broken")
	assert_null(hub.zone_view(id), "rozbita schodzi z planszy")
	await wait_process_frames(2)
	assert_eq(hub.wall.keep.size(), 0, "nikt nie wisi na pierścieniu")
	hub.clear()
	assert_eq(hub._runs.size() + hub._says.size() + hub._zones.size(), 0, "posprzątane")


func test_wall() -> void:
	await _run_wall(false)


func test_wall_calm() -> void:
	await _run_wall(true)


## Pułapka bez skryptu dostaje ogólny błysk, brak pliku json nie przeszkadza.
func test_default_fx() -> void:
	Flow.start(TRAP)
	var m: MachineSystem.MachineInst = Flow.build([TRAP])[0]
	var cellar := CELLAR.instantiate()
	add_child_autofree(cellar)
	Flow.creature()
	await wait_process_frames(2)
	var hub: Control = cellar._ability_fx
	hub.clear()
	hub.trap_dir = "res://brak/"
	hub.data_dir = "res://brak/"
	assert_true(Flow.fire(m), "odpaliła się")
	await wait_process_frames(2)
	assert_eq((hub._runs[m.id]["fx"].get_script() as GDScript).resource_path, DIR + "_base.gd", "efekt ogólny")
	assert_not_null(hub.zone_view(int(Run.traps.field.zones[0].id)), "ogólny widok strefy")
