extends GutTest
# v3 (autor 09.11.2026) – odczyty dla UI bez nowych zasad: demon_phase (etap Niepokoju -> faza 1–3, dane
# demon.phase_by_stage), menu.circles (wybor Kregu), run.cellar_panel (Piwnica J4: 6 kart, drzwi Zaplecza, NEXT WAVE).

var ys: YearsSystem


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 5})
	ys = Run.years_sys


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func test_demon_phase_by_stage() -> void:
	var expect := [1, 1, 1, 2, 2, 3, 3]  # feedback 14.11.2026: 6 etapow
	for stage in expect.size():
		ys.unrest_stage = stage
		assert_eq(int(Run.snapshot()["demon_phase"]), int(expect[stage]), "etap %d" % stage)
		assert_eq(int(Run.snapshot()["demon"]["phase"]), int(expect[stage]))


func test_demon_phase_from_data() -> void:
	DB.balance.override("demon.phase_by_stage", [1, 2, 2, 3, 3])
	ys.unrest_stage = 1
	assert_eq(Run.demon.phase(), 2, "mapowanie z balance.json (wym. 7)")


func test_cellar_panel_fields() -> void:
	var p: Dictionary = Run.snapshot()["cellar_panel"]
	for k: String in ["build", "schematics", "helpers", "demon", "scar_tree"]:
		assert_true(p.has(k), k)
	assert_eq(int(p["build"]["slots_total"]), Run.slots_total)
	assert_eq(int(p["build"]["slots_free"]), Run.slots_total - Run.slots_used)
	assert_eq(int(p["scar_tree"]["scars"]), Meta.scars)
	assert_false(p.has("next_wave"), "NEXT WAVE usuniete 19.12.2026")
	var dn: Dictionary = p["demon"]["next"]
	assert_eq(str(dn.get("kind", "")), "counter_restock")
