extends GutTest
# Alembik – 3 komory (17.12.2026, AlembicChambers): komory = kotly (start + kupione do cauldrons_max), zamkniete
# "locked" z cena, alembic_insert {chamber, kind survivor, id} do wybranej komory, alembic_inserted, snapshot
# alembic.chambers / candidates, zapis zycia w toku (SaveCodec).

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	DB.balance.override("levels.waves.1.1", 0)  # poziom bez konca: bez Kajdan od fal i bez wygranej
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	DB.balance.override("hourglass.start_sand", 900)
	GameAPI.start_life({"seed": 71})
	rec = Recorder.new(["alembic_inserted", "alembic_started", "alembic_ready", "alembic_collected"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _card(weight: StringName = &"medium") -> SurvivorSystem.SurvivorInst:
	return Run.survivors.on_survivor(Run.machines.instances[0], Run.victims.make_victim(weight, &"plain"))


func _insert_actions(id: int) -> Array[Dictionary]:
	return GameAPI.available_actions().filter(func(a: Dictionary) -> bool:
		return a["id"] == &"alembic_insert" and int(a["params"]["id"]) == id)


func _open_all() -> void:
	Run.souls = 10000
	while Run.survivors.cauldrons.size() < Run.survivors.cauldrons_max():
		Run.survivors.buy_cauldron()


func test_three_chambers_in_snapshot() -> void:
	var a: Dictionary = Run.snapshot()["alembic"]
	var ch: Array = a["chambers"]
	assert_eq(ch.size(), 3, "3 komory (start + kupowane)")
	assert_eq(ch.size(), Run.survivors.cauldrons_max())
	assert_eq(ch[0]["state"], "empty")
	assert_eq(ch[1]["state"], "locked")
	assert_eq(int(ch[1]["unlock_cost"]), Run.survivors.next_cauldron_cost())
	assert_eq(int(ch[2]["unlock_cost"]), -1, "cena tylko przy pierwszej zamknietej")
	assert_null(ch[0]["occupant"])


func test_insert_actions_per_chamber_with_why() -> void:
	var s := _card()
	var acts := _insert_actions(s.id)
	assert_eq(acts.size(), 3)
	assert_true(bool(acts[0]["enabled"]))
	assert_eq(acts[1]["why_disabled"], AlembicChambers.WHY_LOCKED)
	assert_true((acts[0]["preview"] as Dictionary).has("table"))
	assert_eq(float(acts[0]["preview"]["time_s"]), DB.balance.ticks_to_s(Run.survivors.alembic_ticks()))
	var r := GameAPI.decide({"id": "alembic_insert", "params": {"chamber": 1, "kind": "survivor", "id": s.id}})
	assert_false(bool(r["ok"]), "zamknieta komora")
	assert_eq(r["reason"], "not_available")


func test_insert_into_chosen_chamber() -> void:
	_open_all()
	var s := _card()
	var r := GameAPI.decide({"id": "alembic_insert", "params": {"chamber": 2, "kind": "survivor", "id": s.id}})
	assert_true(bool(r["ok"]))
	assert_eq(Run.survivors.cauldrons[2].survivor, s)
	assert_false(Run.survivors.cauldrons[0].occupied())
	var ev: Dictionary = rec.call(&"of", "alembic_inserted")[0]
	assert_eq(int(ev["chamber"]), 2)
	assert_eq(ev["kind"], "survivor")
	assert_eq(int(ev["id"]), s.id)
	assert_eq(ev["from"], "card")
	assert_eq(rec.call(&"count", "alembic_started"), 1, "stare zdarzenie zostaje")
	var ch: Array = Run.snapshot()["alembic"]["chambers"]
	assert_eq(ch[2]["state"], "brewing")
	assert_eq(int(ch[2]["occupant"]["id"]), s.id)
	assert_eq(ch[2]["occupant"]["name"], "WEIGHT_MEDIUM")
	assert_eq(int(ch[2]["yield_preview"]["souls_x3"]),
		s.souls_value * int(DB.balance.get_value("survivors.alembic_souls_mult", 1)))
	assert_eq(_insert_actions(s.id).size(), 0, "nie jest juz kandydatem")


func test_busy_chamber_and_collect() -> void:
	DB.balance.override("survivors.alembic_weights.common",
		{"souls_x3": 0, "quartz": 0, "garnet": 100, "onyx": 0, "opal": 0})
	var s1 := _card()
	GameAPI.decide({"id": "alembic_insert", "params": {"chamber": 0, "kind": "survivor", "id": s1.id}})
	var s2 := _card()
	assert_eq(_insert_actions(s2.id)[0]["why_disabled"], AlembicChambers.WHY_BUSY)
	GameAPI.advance(Run.survivors.alembic_ticks())
	var ch: Array = Run.snapshot()["alembic"]["chambers"]
	assert_eq(ch[0]["state"], "ready")
	assert_eq(ch[0]["result"], "garnet")
	assert_almost_eq(float(ch[0]["progress"]), 1.0, 0.0001)
	assert_true(bool(GameAPI.decide({"id": "alembic_collect", "params": {"cauldron": 0}})["ok"]))
	assert_eq(Run.crystal_count(&"garnet"), 1)
	assert_eq(Run.snapshot()["alembic"]["chambers"][0]["state"], "empty")


func test_candidates_threshold_and_card() -> void:
	var s := _card(&"innocent")
	var c: Array = Run.snapshot()["alembic"]["candidates"]
	assert_eq(c.size(), 1)
	assert_eq(c[0]["kind"], "survivor")
	assert_eq(c[0]["where"], "card")
	assert_eq(c[0]["rare_kind"], "innocent")
	GameAPI.advance(s.decide_left_ticks)
	c = Run.snapshot()["alembic"]["candidates"]
	assert_eq(c[0]["where"], "threshold", "rzadki po czasie na Progu – dalej kandydat")


func test_progress_and_eta() -> void:
	var s := _card()
	GameAPI.decide({"id": "alembic_insert", "params": {"chamber": 0, "kind": "survivor", "id": s.id}})
	var total := Run.survivors.alembic_ticks()
	GameAPI.advance(total / 2)
	var ch: Dictionary = Run.snapshot()["alembic"]["chambers"][0]
	assert_almost_eq(float(ch["progress"]), 0.5, 0.01)
	assert_almost_eq(float(ch["eta_s"]), DB.balance.ticks_to_s(total - total / 2), 0.001)


func test_save_roundtrip_chambers() -> void:
	_open_all()
	var s := _card()
	GameAPI.decide({"id": "alembic_insert", "params": {"chamber": 1, "kind": "survivor", "id": s.id}})
	GameAPI.advance(10)
	var before: Array = Run.snapshot()["alembic"]["chambers"]
	var d := Save.run_to_dict()
	assert_eq(Save.apply_run_dict(d), "")
	var after: Array = Run.snapshot()["alembic"]["chambers"]
	assert_eq(after.size(), 3)
	assert_eq(after[1]["state"], "brewing")
	assert_eq(int(after[1]["occupant"]["id"]), s.id)
	assert_almost_eq(float(after[1]["eta_s"]), float(before[1]["eta_s"]), 0.001)
