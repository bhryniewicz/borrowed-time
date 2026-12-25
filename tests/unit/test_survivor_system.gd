extends "res://tests/fixtures/legacy_test.gd"
# SurvivorSystem po 22.12.2026: Ocalony tylko z automatu – ocalenie w Maszynie go nie daje; spawn → recruited / brew,
# liczniki wyborow i zdarzenia do metryk.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	GameAPI.start_life({"seed": 61})
	rec = Recorder.new(["survivor_appeared", "survivor_decided", "victim_spared", "helper_recruited"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func test_machine_spare_gives_no_survivor() -> void:
	var m := Run.machines.build(&"glass_walk", true)
	for w: StringName in [&"medium", &"light", &"heavy", &"contrite"]:
		for i in 25:
			m.victims.append(Run.victims.make_victim(w, &"plain"))
			Run.resolve.resolve(m)
			m.victims.clear()
	assert_gt(rec.call(&"count", "victim_spared"), 0)
	assert_eq(rec.call(&"count", "survivor_appeared"), 0)
	assert_eq(Run.survivors.survivors_total, 0)


func test_recruit_from_reels_free() -> void:
	var sand := Run.sand_ticks
	var s := Run.survivors.spawn(10)
	var r := Run.helpers.recruit(s, &"executioner")
	assert_eq(int(r["survivor"]), s.id)
	assert_eq(Run.sand_ticks, sand, "bez ceny")
	assert_eq(rec.call(&"of", "survivor_appeared")[0]["from"], "reels")
	var d: Dictionary = rec.call(&"of", "survivor_decided")[0]
	assert_eq([d["choice"], d["class"], d["from"]], ["recruit", "executioner", "reels"])
	assert_true(bool(rec.call(&"of", "helper_recruited")[0]["free"]))


func test_choices_counted_in_summary() -> void:
	Run.survivors.brew(Run.survivors.spawn(10))
	assert_false(bool(Run.survivors.can_alembic()["ok"]))
	Run.helpers.recruit(Run.survivors.spawn(10), &"executioner")
	assert_eq(Run.snapshot()["survivors"], {"total": 2, "choices": {"alembic": 1, "recruit": 1}})
	assert_eq(GameAPI.end_life(&"test")["survivor_choices"], {"alembic": 1, "recruit": 1})


func test_old_actions_gone() -> void:
	Run.survivors.spawn(10)
	for id: String in ["survivor_alembic", "survivor_recruit", "alembic_insert"]:
		assert_eq(GameAPI.decide({"id": id, "params": {"survivor": 1}})["reason"], "not_available", id)
