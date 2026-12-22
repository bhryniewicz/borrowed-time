extends GutTest
# M9 §12: Scena Demona – tylko continue_scene, kolejnosc krokow (1 kwestia, 2 −10% Progu, 3 Ostatnie Kajdany),
# ekran przez screen_opened (Q-170), pole sceny w snapshot.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Fx := preload("res://tests/fixtures/shackle_fixtures.gd")

var rec: Recorder = null
var ys: YearsSystem


func before_each() -> void:
	DB.balance.override("years.enabled", true)  # 21.12.2026: Lata wylaczone w danych – test starej mechaniki
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Fx.install()
	GameAPI.start_life({"seed": 99})
	Run.tutorial.skip_all()
	ys = Run.years_sys
	Hourglass.add_sand(DB.balance.s_to_ticks(3000.0), &"debug")
	# Progi juz zaliczone – od razu Scena.
	for i in ys.stages_done.size():
		ys.stages_done[i] = true


func after_each() -> void:
	if rec != null:
		rec.stop()
		rec = null
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func test_only_continue_action() -> void:
	ys.add_years(100.0, &"test")
	# M12: open_menu (kind menu – Esc) jest zawsze; poza nim tylko continue_scene.
	var ids: Array = GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return a["kind"] != GameAPI.KIND_MENU).map(func(a: Dictionary) -> String: return String(a["id"]))
	assert_eq(ids, ["continue_scene"])
	assert_eq(GameAPI.decide({"id": "noop"})["reason"], "not_available")


func test_steps_order() -> void:
	rec = Recorder.new(["demon_scene_started", "demon_scene_step", "demon_scene_ended", "years_changed",
		"screen_opened", "screen_closed"])
	EventBus.emit(&"victim_died", {"trial": false})
	ys.add_years(100.0, &"test")
	assert_eq(rec.of("screen_opened").back()["id"], "demon_scene")
	var sj: Dictionary = (Run.snapshot()["years_state"] as Dictionary)["scene"]
	assert_eq(int(sj["step"]), 1)
	assert_eq(sj["line_key"], "DEMON_SCENE_1")
	assert_eq(Run.years, 100.0, "krok 1 – jeszcze bez zmian")
	GameAPI.decide({"id": "continue_scene"})
	assert_eq(Run.years, 90.0, "krok 2 – −10")
	assert_eq(ys.finals.size(), 0)
	GameAPI.decide({"id": "continue_scene"})
	assert_eq(ys.finals, [&"slaughterhouse_shut"], "krok 3 – Ostatnie wg top tagu kill")
	GameAPI.decide({"id": "continue_scene"})
	assert_eq(rec.count("demon_scene_ended"), 1)
	assert_eq(rec.of("screen_closed").back()["id"], "demon_scene")
	var steps: Array = rec.of("demon_scene_step").map(func(p: Dictionary) -> int: return int(p["step"]))
	assert_eq(steps, [2, 3])
	assert_true(ys.to_json()["scene_done"])
