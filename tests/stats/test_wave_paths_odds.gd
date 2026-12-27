# Losowanie wejsc (WavePaths): liczba czynnych wejsc wg phase.paths.active i udzial wejscia domowego (home_share).
extends GutTest

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const WavePaths := preload("res://scripts/systems/wave_paths.gd")
const N := 10000
const TOLERANCE := 0.02


func before_each() -> void:
	Flow.start({"phase.paths.enabled": true})


func after_each() -> void:
	Flow.stop()


func test_active_entries_follow_weights() -> void:
	DB.balance.override("phase.paths.active.wave", {"1": 0.2, "2": 0.5, "3": 0.3})
	var got := {1: 0, 2: 0, 3: 0}
	for i in N:
		got[WavePaths._draw_paths("wave", false).size()] += 1
	assert_almost_eq(got[1] / float(N), 0.2, TOLERANCE)
	assert_almost_eq(got[2] / float(N), 0.5, TOLERANCE)
	assert_almost_eq(got[3] / float(N), 0.3, TOLERANCE)
	assert_eq(WavePaths._draw_paths("wave", true).size(), int(DB.balance.get_value("phase.paths.first_wave_paths")))
	assert_eq(WavePaths._draw_paths("mini", false).size(), 2)
	assert_eq(WavePaths._draw_paths("main", false).size(), 3)


## Jeden rodzaj na trzech wejsciach: domowym idzie home_share, reszta rowno po wszystkich czynnych (takze domowym).
func test_home_share() -> void:
	var share := float(DB.balance.get_value("phase.paths.home_share"))
	var home := 0
	var waves := 100
	var count := 100
	for i in waves:
		var entry := {"count": count, "elite": count, "elite_weight": "heavy"}
		WavePaths.ensure(entry, "main", false)
		var per_path := {}
		for s: Dictionary in entry["spawns"]:
			per_path[s["path_id"]] = int(per_path.get(s["path_id"], 0)) + 1
		home += int(per_path.values().max())
	assert_almost_eq(home / float(waves * count), share + (1.0 - share) / 3.0, TOLERANCE)
