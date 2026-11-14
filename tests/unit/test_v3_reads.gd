extends GutTest
# v3 (autor 09.11.2026) – odczyty dla UI bez nowych zasad: demon_phase (etap Niepokoju -> faza 1–3, dane
# demon.phase_by_stage), menu.circles (wybor Kregu), run.cellar_panel (Piwnica J4: 6 kart, drzwi Zaplecza, NEXT WAVE).

var ys: YearsSystem


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 5})
	Run.tutorial.skip_all()
	Run.demon.clear()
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
	ys.unrest_stage = 1
	ys.scene_state = YearsSystem.SCENE_DUE
	assert_eq(int(Run.snapshot()["demon_phase"]), 3, "Prog osiagniety -> faza 3")


func test_demon_phase_from_data() -> void:
	DB.balance.override("demon.phase_by_stage", [1, 2, 2, 3, 3])
	ys.unrest_stage = 1
	assert_eq(Run.demon.phase(), 2, "mapowanie z balance.json (wym. 7)")


func test_menu_circles_list() -> void:
	Meta.circle_unlocked = 2
	var circles: Array = GameAPI.snapshot()["menu"]["circles"]
	assert_eq(circles.size(), DB.circle_count())
	assert_true(bool(circles[0]["unlocked"]) and bool(circles[1]["unlocked"]))
	assert_false(bool(circles[2]["unlocked"]))
	assert_eq(circles[1]["stage_pcts"], DB.circle(2)["stage_pcts"])
	assert_true(circles[1].has("rule_args"))


func test_cellar_panel_fields() -> void:
	var p: Dictionary = Run.snapshot()["cellar_panel"]
	for k: String in ["build", "schematics", "helpers", "demon", "envelopes", "scar_tree", "backroom", "next_wave"]:
		assert_true(p.has(k), k)
	assert_eq(int(p["build"]["slots_total"]), Run.slots_total)
	assert_eq(int(p["build"]["slots_free"]), Run.slots_total - Run.slots_used)
	assert_eq(int(p["scar_tree"]["scars"]), Meta.scars)
	assert_almost_eq(float(p["next_wave"]["left_s"]), Run.chute.next_wave_s(), 0.001)
	assert_eq(p["envelopes"]["n"], 1, "przed zakupem – numer pierwszego zakupu")
	assert_eq(int(p["backroom"]["count"]), int(p["backroom"]["threshold"]) + int(p["backroom"]["trophies"])
		+ int(p["backroom"]["alembic_ready"]))
	var dn: Dictionary = p["demon"]["next"]
	assert_true(["fine_print", "schematic_offer", "counter_restock"].has(str(dn.get("kind", ""))))


func test_cellar_panel_envelope_number_after_buy() -> void:
	Run.blood = 5000
	Hourglass.add_sand(DB.balance.s_to_ticks(600.0), &"debug")
	var first := EnvelopeSystem.shop_defs()[0].id
	GameAPI.decide({"id": "buy_envelope", "params": {"envelope": String(first)}})
	var e: Dictionary = Run.snapshot()["cellar_panel"]["envelopes"]
	assert_true(bool(e["open"]))
	assert_eq(e["envelope"], String(first))
	assert_eq(int(e["n"]), 1, "sesja – numer otwarcia")
	for i in 10:
		var st := str(Run.envelopes.session.get("state", ""))
		if st == "":
			break
		var acts := GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
			return a["kind"] == GameAPI.KIND_ENVELOPE and bool(a["enabled"]) and a["id"] != &"reroll_envelope")
		GameAPI.decide({"id": acts[acts.size() - 1]["id"], "params": acts[acts.size() - 1]["params"]})
	e = Run.snapshot()["cellar_panel"]["envelopes"]
	assert_false(bool(e["open"]))
	assert_eq(int(e["n"]), 2, "po zakupie – NO. 2 nastepnego zakupu tej Koperty")
