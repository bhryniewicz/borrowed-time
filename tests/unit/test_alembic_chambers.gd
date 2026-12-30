extends GutTest
# Alembik – 3 komory (17.12.2026, AlembicChambers): komory = kotly, wszystkie otwarte
# od startu zycia, Ocalony z automatu do pierwszej wolnej, alembic_inserted, snapshot alembic.chambers, zapis.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	DB.balance.override("hourglass.start_sand", 900)
	DB.balance.override("phase.clock.runs_in_prep", true)  # zegar leci przed fala (stojacy zegar: test_play_wait)
	GameAPI.start_life({"seed": 71})
	rec = Recorder.new(["alembic_inserted", "alembic_started", "alembic_ready", "alembic_collected"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _put(souls_value: int = 10) -> SurvivorSystem.SurvivorInst:
	var s := Run.survivors.spawn(souls_value)
	Run.survivors.brew(s)
	return s


func test_three_chambers_in_snapshot() -> void:
	var a: Dictionary = Run.snapshot()["alembic"]
	var ch: Array = a["chambers"]
	assert_eq(ch.size(), 3, "3 komory")
	for c: Dictionary in ch:
		assert_eq(c["state"], "empty")
		assert_null(c["occupant"])


func test_brew_takes_first_free_chamber() -> void:
	_put()
	var s := _put()
	assert_eq(Run.survivors.cauldrons[1].survivor, s)
	var ev: Dictionary = rec.call(&"of", "alembic_inserted")[1]
	assert_eq(int(ev["chamber"]), 1)
	assert_eq(ev["kind"], "survivor")
	assert_eq(int(ev["id"]), s.id)
	assert_eq(ev["from"], "reels")
	assert_eq(rec.call(&"count", "alembic_started"), 2)
	var ch: Array = Run.snapshot()["alembic"]["chambers"]
	assert_eq(ch[1]["state"], "brewing")
	assert_eq(int(ch[1]["occupant"]["id"]), s.id)
	assert_eq(ch[1]["occupant"]["name"], "ALEMBIC_OCCUPANT_SURVIVOR")
	assert_eq(int(ch[1]["yield_preview"]["souls_x3"]),
		s.souls_value * int(DB.balance.get_value("survivors.alembic_souls_mult", 1)))


func test_busy_chamber_and_collect() -> void:
	DB.balance.override("survivors.alembic_weights.common",
		{"quartz": 0, "garnet": 100, "amethyst": 0, "onyx": 0, "opal": 0})
	for i in 3:
		_put()
	assert_eq(Run.survivors.can_alembic()["why"], SurvivorSystem.WHY_NO_CAULDRON)
	GameAPI.advance(Run.survivors.alembic_ticks())
	var ch: Array = Run.snapshot()["alembic"]["chambers"]
	assert_eq(ch[0]["state"], "ready")
	assert_eq(ch[0]["result"], "garnet")
	assert_almost_eq(float(ch[0]["progress"]), 1.0, 0.0001)
	assert_true(bool(GameAPI.decide({"id": "alembic_collect", "params": {"cauldron": 0}})["ok"]))
	assert_eq(Run.crystal_count(&"garnet"), 1)
	assert_eq(Run.snapshot()["alembic"]["chambers"][0]["state"], "empty")


func test_progress_and_eta() -> void:
	_put()
	var total := Run.survivors.alembic_ticks()
	GameAPI.advance(total / 2)
	var ch: Dictionary = Run.snapshot()["alembic"]["chambers"][0]
	assert_almost_eq(float(ch["progress"]), 0.5, 0.01)
	assert_almost_eq(float(ch["eta_s"]), DB.balance.ticks_to_s(total - total / 2), 0.001)


func test_save_roundtrip_chambers() -> void:
	var s := _put()
	GameAPI.advance(10)
	var before: Array = Run.snapshot()["alembic"]["chambers"]
	var d := Save.run_to_dict()
	assert_eq(Save.apply_run_dict(d), "")
	var after: Array = Run.snapshot()["alembic"]["chambers"]
	assert_eq(after.size(), 3)
	assert_eq(after[0]["state"], "brewing")
	assert_eq(int(after[0]["occupant"]["id"]), s.id)
	assert_almost_eq(float(after[0]["eta_s"]), float(before[0]["eta_s"]), 0.001)


## Zapis sprzed 29.12.2026: jeden kociol i licznik kupionych – po wczytaniu 3 kotly, zajety bez zmian.
func test_old_save_with_one_cauldron_gets_three() -> void:
	var s := _put()
	GameAPI.advance(10)
	var left := Run.survivors.cauldrons[0].left_ticks
	Run.survivors.cauldrons.resize(1)
	var d := Save.run_to_dict()
	var st: Dictionary = JSON.to_native(d["state"])
	st["systems"]["survivors"]["cauldrons_bought"] = 0
	d["state"] = JSON.from_native(st)
	assert_eq(Save.apply_run_dict(JSON.parse_string(JSON.stringify(d))), "")
	assert_eq(Run.survivors.cauldrons.size(), 3)
	assert_eq(Run.survivors.free_cauldrons(), 2)
	assert_eq(Run.survivors.cauldrons[0].survivor.id, s.id)
	assert_eq(Run.survivors.cauldrons[0].left_ticks, left)
