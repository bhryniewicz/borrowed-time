# WavePaths: sklad fali i wejscia losowane przed fala; zapowiedz (phase.incoming) = to, co weszlo.
extends GutTest

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const RoomLayout := preload("res://scripts/systems/room_layout.gd")
const ON := {"phase.paths.enabled": true}

var _arrived: Array = []


func before_each() -> void:
	_arrived = []
	EventBus.victim_arrived.connect(_on_arrived)
	Flow.start(ON)


func after_each() -> void:
	EventBus.victim_arrived.disconnect(_on_arrived)
	Flow.stop()


func _on_arrived(p: Dictionary) -> void:
	_arrived.append(p)


func _incoming() -> Dictionary:
	return Run.phase.to_json()["incoming"]


## {path_id/rodzaj: ile} z zapowiedzi.
static func _announced(incoming: Dictionary) -> Dictionary:
	var out := {}
	for p: Dictionary in incoming["paths"]:
		for k: Dictionary in p["kinds"]:
			out["%s/%s" % [p["path_id"], k["weight"]]] = k["count"]
	return out


## Zabija wszystko, co staje na sali, az do konca fali.
func _clear_wave() -> void:
	while Run.phase.is_fighting():
		GameAPI.advance(1)
		for v: VictimSystem.VictimInst in Run.chute.waiting():
			Run.traps.hurt(v, v.hp_max * 2.0, Run.machines.instances[0], &"single")


func test_first_wave_uses_one_entry_and_matches_forecast() -> void:
	var plan := _incoming()
	assert_eq([plan["state"], plan["kind"], plan["count"], plan["paths"].size(), plan["boss"]],
		["next", "wave", 3, 1, {}])
	Flow.act(&"start_wave")
	assert_eq(_incoming()["state"], "now")
	assert_eq(_announced(_incoming()), _announced(plan), "nikt jeszcze nie wszedl")
	_clear_wave()
	var got := {}
	for v: Dictionary in _arrived:
		var key := "%s/%s" % [v["path_id"], v["weight"]]
		got[key] = int(got.get(key, 0)) + 1
	assert_eq(got, _announced(plan))


func test_horde_announces_boss_entry() -> void:
	Flow.stop()
	Flow.start(ON, [[{"kind": "horde", "count": 6}], [{"kind": "horde", "count": 1}]])
	assert_true(Flow.until(PhaseSystem.HORDE_READY) or Run.phase.is_fighting())
	watch_signals(EventBus)
	var plan := _incoming()
	Flow.act(&"start_horde")
	var spawned: Dictionary = get_signal_parameters(EventBus, "boss_spawned")[0]
	assert_eq(plan["boss"], {"kind": "mini", "path_id": spawned["path_id"]})
	GameAPI.advance(1)
	var boss := Run.chute.victim_at_ring(Run.phase.boss_id)
	assert_eq(String(boss.path_id), spawned["path_id"])
	assert_eq(_incoming()["boss"], {}, "boss wszedl")
	assert_eq(Run.phase.to_json()["boss"]["bar_ticks_hp"], [50.0, 250.0])
	assert_eq(boss.speed, 45.0)


func test_same_seed_same_forecast() -> void:
	var first := JSON.stringify(_incoming())
	Flow.stop()
	Flow.start(ON)
	assert_eq(JSON.stringify(_incoming()), first)


func test_forecast_shows_summoned_kind() -> void:
	var path: String = _incoming()["paths"][0]["path_id"]
	for i in 3:
		Run.chute.summon(&"heavy", 1.0, &"test")
	assert_eq(_announced(_incoming()), {"%s/heavy" % path: 3})
	Flow.act(&"start_wave")
	GameAPI.advance(1)
	assert_eq(_arrived.map(func(v: Dictionary) -> String: return "%s/%s" % [v["path_id"], v["weight"]]),
		["%s/heavy" % path, "%s/heavy" % path])


func test_shuffle_keeps_the_list() -> void:
	Flow.act(&"start_wave")
	GameAPI.advance(1)
	var left := Run.chute.spawns.duplicate(true)
	Run.chute.shuffle_rings(&"test")
	assert_eq(Run.chute.spawns, left)
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		assert_eq(String(v.path_id), str(Run.phase.entry()["paths"][0]))


func test_save_in_the_middle_of_a_wave() -> void:
	Flow.act(&"start_wave")
	GameAPI.advance(30)
	var before := _run_json()
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	GameAPI.advance(200)
	assert_eq(Save.apply_run_dict(d), "")
	assert_eq(_run_json(), before)


## Snapshot zycia bez bestiariusza: spotkane stwory sa w Meta, wiec wczytanie zapisu zycia ich nie cofa.
func _run_json() -> String:
	var run: Dictionary = GameAPI.snapshot()["run"]
	var journal: Dictionary = run["journal"]
	run["journal"] = {"stats": journal["stats"]}
	return JSON.stringify(run)


func test_switched_off_keeps_old_shape() -> void:
	Flow.stop()
	Flow.start()
	assert_eq(_incoming(), {})
	assert_eq(GameAPI.snapshot()["run"]["room"], {})
	Flow.act(&"start_wave")
	GameAPI.advance(1)
	assert_false(_arrived.back().has("path_id"))
	assert_false(Run.phase.entry().has("spawns"))


func test_main_boss_opens_three_entries() -> void:
	Flow.stop()
	Flow.start(ON, [[{"kind": "wave", "count": 1}, {"kind": "horde", "count": 30}]])
	assert_true(Flow.until(PhaseSystem.HORDE_READY) or Run.phase.is_fighting())
	assert_eq(_incoming()["kind"], "main")
	assert_eq((Run.phase.entry()["paths"] as Array).size(), 3)
	assert_eq(_incoming()["count"], 30, "bez bossa")
	var total := 0
	for p: Dictionary in _incoming()["paths"]:
		var kinds := 0
		for k: Dictionary in p["kinds"]:
			kinds += int(k["count"])
		assert_eq(kinds, int(p["count"]), p["path_id"])
		total += kinds
	assert_eq(total, 30)
	assert_true((Run.phase.entry()["paths"] as Array).has(_incoming()["boss"]["path_id"]))
