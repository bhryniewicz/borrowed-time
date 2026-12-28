extends GutTest
# Pula losowych bossow (BossPool, pole PhaseSystem.bosses): bez powtorzen, pietro base = main, glebia z puli, zapis,
# snapshot i zdarzenia. Czas bossa zostaje przy rodzaju (mini | main); zycie losowego: phase.boss.random_hp.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Pool := preload("res://scripts/systems/boss_pool.gd")
const BASE := 5
const DEEP := 8
const FIELDS := ["id", "name_key", "intro_key", "splash", "figure", "pool"]

var rec: RefCounted


func before_each() -> void:
	rec = Recorder.new(["boss_started", "boss_spawned", "floor_entered"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _phase() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]


func _draw_run(life_seed: int) -> Array[String]:
	Rng.set_seed(life_seed)
	var pool: Pool = Pool.new()
	var out: Array[String] = []
	for d in range(1, DEEP + 1):
		pool.enter_floor(d, BASE)
		out.append(pool.floor_id)
	return out


func test_no_repeats_and_main_on_base_floor() -> void:
	var first := {}
	for s in 200:
		var run := _draw_run(s)
		assert_eq(run[BASE - 1], "main")
		var others := run.filter(func(id: String) -> bool: return id != "main")
		assert_eq(others.size(), DEEP - 1, "glebia tez z puli")
		for id: String in others:
			assert_eq(others.count(id), 1)
			assert_eq(Pool.info(id)["pool"], "random")
		first[run[0]] = true
	assert_eq(first.size(), Pool.ids("random").size(), "kazdy moze stac na 1. pietrze")
	assert_eq(_draw_run(7), _draw_run(7), "ten sam seed = ci sami")


func test_pool_starts_over_when_empty() -> void:
	Rng.set_seed(3)
	var pool: Pool = Pool.new()
	var n := Pool.ids("random").size()
	var got: Array[String] = []
	for i in n * 2:
		pool.enter_floor(i + 1, 0)
		got.append(pool.floor_id)
	for id in Pool.ids("random"):
		assert_eq([got.slice(0, n).count(id), got.slice(n).count(id)], [1, 1])


func test_data_and_texts() -> void:
	assert_eq(DB.validate().filter(func(m: String) -> bool: return m.contains("bosses.json")), [])
	for b: Dictionary in DB.bosses:
		for k: String in ["name_key", "intro_key"]:
			assert_ne(tr(str(b[k])), str(b[k]))


func test_snapshot_and_events() -> void:
	Flow.start()
	var p := _phase()
	assert_eq([p["phase"], p["boss"]["pool"], p["boss"]["hp"], p["boss"]["victim"]], ["prep_start", "random", 0, -1])
	for f: String in FIELDS:
		assert_eq(p["boss"][f], p["floor_boss"][f])
		assert_ne(str(p["boss"][f]), "")
	var id: String = p["floor_boss"]["id"]
	assert_eq(rec.call(&"of", "floor_entered")[0]["boss"], id)
	assert_true(Flow.until(PhaseSystem.HORDE))
	p = _phase()
	assert_eq([p["boss"]["id"], p["floor_boss"]["id"]], ["mini", id], "horda w srodku pietra: zwykly mini-boss")
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_eq(_phase()["boss"]["id"], id, "po walce znowu boss pietra")
	assert_true(Flow.act(&"stay_floor"))
	assert_true(Flow.until(PhaseSystem.HORDE))
	p = _phase()
	assert_eq([p["boss"]["id"], p["boss"]["kind"], p["boss"]["hp_max"]], [id, "mini", 2], "liczby z rodzaju")
	var started: Array = rec.call(&"of", "boss_started")
	assert_eq(started.map(func(e: Dictionary) -> String: return e["id"]), ["mini", id])
	assert_eq([started[1]["figure"], started[1]["victim"]], [p["boss"]["figure"], Run.phase.boss_id])
	assert_eq(rec.call(&"of", "boss_spawned")[1]["id"], id)


## Mini-boss w srodku pietra i losowy z konca pietra maja osobne zycie; poziom trudnosci mnozy oba.
func test_random_and_mini_have_own_hp() -> void:
	var h := {"kind": "horde", "count": 1}
	var hp := {"phase.boss.mini_hp": 900, "phase.boss.random_hp": 2500, "phase.boss.main_hp": 5500}
	for row: Array in [[[[h, h], [h]], "mini", 900], [[[h], [h]], "random", 2500], [[[h]], "main", 5500]]:
		for mult: float in [1.0, 1.5]:
			Flow.start(hp, row[0])
			Run.effects.add_mod(&"creature_hp_mult", &"mult", mult, &"test")
			assert_true(Flow.until(PhaseSystem.HORDE))
			var boss: Dictionary = _phase()["boss"]
			assert_eq([boss["pool"], boss["hp_max"]], [row[1], roundi(row[2] * mult)])
			Flow.stop()


func test_random_hp_is_validated() -> void:
	DB.balance.override("phase.boss.random_hp", 0)
	assert_true(DB.validate().any(func(m: String) -> bool: return m.contains("phase.boss.random_hp")))
	DB.reset_overrides()


func test_base_floor_is_main_in_game() -> void:
	Flow.start()
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_true(Flow.act(&"descend_floor"))
	assert_eq([Run.phase.depth, _phase()["floor_boss"]["id"]], [2, "main"])
	assert_true(Flow.until(PhaseSystem.HORDE))
	assert_eq([_phase()["boss"]["id"], _phase()["boss"]["kind"]], ["main", "main"])


func test_save_keeps_drawn() -> void:
	Flow.start({"phase.floors.base": 1})
	Run.phase.bosses.enter_floor(1, 0)
	var used := Run.phase.bosses.used.duplicate()
	var before := JSON.stringify(_phase())
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_eq([Run.phase.bosses.used, JSON.stringify(_phase())], [used, before])


## Zycie zapisane przed pula bossow: pietro base dostaje fabularnego, inne losowego.
func test_old_save_draws() -> void:
	Flow.start()
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_true(Flow.act(&"descend_floor"))
	var d := Save.run_to_dict()
	var st: Dictionary = JSON.to_native(d["state"])
	(st["systems"]["phase"] as Dictionary).erase("bosses")
	d["state"] = JSON.from_native(st)
	assert_true(bool(GameAPI.resume_from_save(JSON.parse_string(JSON.stringify(d)))["ok"]))
	assert_eq(_phase()["floor_boss"]["id"], "main")
