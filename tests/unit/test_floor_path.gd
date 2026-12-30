extends GutTest
# Rodzaj glebszych pieter (FloorPath, pole PhaseSystem.paths) i bossowie glowni: szanse z wyborow, boss dna wedlug
# rodzaju, wagi losowych po drodze, osiagniecia w Meta, zapis.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Path := preload("res://scripts/systems/floor_path.gd")
const Pool := preload("res://scripts/systems/boss_pool.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const PLAN := [{"kind": "horde", "count": 1}]
const BASE := 1
const DEEP := 4
const WHO := "condemned"
const FINALS := {"hell": "lucifer", "nimbus": "angel_nimbus", "sulphur": "angel_sulphur", "wander": "most_wanted"}
const ROLLS := 10000

var rec: RefCounted
var _floors: Dictionary


func before_each() -> void:
	_floors = DB.floors
	rec = Recorder.new(["floor_descended", "floor_entered", "descend_offered"])
	_start()


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()
	DB.floors = _floors


func _start(life_seed: int = Flow.SEED) -> void:
	Flow.start({"phase.floors.base": BASE, "phase.floors.deep": DEEP}, [PLAN, PLAN, PLAN, PLAN], life_seed)
	Meta.boss_stamps = {WHO: {str(BASE): 1}}
	GameAPI.start_life({"seed": life_seed})


func _phase() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]


func _walked(list: Array[String]) -> Path:
	Run.phase.paths.walked = list
	return Run.phase.paths


func _pcts(to: int) -> Dictionary:
	var out := {}
	for o in Run.phase.paths.options(to):
		out[o["id"]] = o["pct"]
	return out


func _sign(id: String) -> void:
	Run.side_deals.voided.append(id)


func test_no_kind_down_to_base() -> void:
	assert_eq(Run.phase.paths.options(BASE), [] as Array[Dictionary])
	assert_eq(Run.phase.paths.options(DEEP + 1), [] as Array[Dictionary])
	assert_eq(_phase()["floor_path"], {"id": "", "name_key": "", "walked": []})


func test_no_hell_on_the_way_means_no_lucifer() -> void:
	_walked(["wander", "wander"])
	assert_eq(_pcts(DEEP), {"wander": 100})
	_walked(["wander", "hell"])
	assert_true(_pcts(DEEP).has("hell"), "wystarczy jedno pietro piekla")
	_walked(["wander"])
	assert_true(_pcts(DEEP - 1).has("hell"), "do piekla mozna jeszcze zejsc po drodze")


func test_firms_need_a_deal() -> void:
	for firm: Array in [["nimbus", "procedure", "sulphur"], ["sulphur", "valves", "nimbus"]]:
		Run.side_deals.voided.clear()
		_walked([])
		assert_false(_pcts(BASE + 1).has(firm[0]))
		_sign(firm[1])
		var one: int = _pcts(BASE + 1)[firm[0]]
		assert_false(_pcts(BASE + 1).has(firm[2]))
		_walked([firm[0]])
		assert_gt(int(_pcts(BASE + 2)[firm[0]]), one, "przebyte pietro podnosi szanse")


func test_percents_are_whole_and_sum_to_100() -> void:
	_sign("procedure")
	for walked: Array in [[], ["hell"], ["nimbus", "hell"], ["wander", "nimbus"]]:
		var list: Array[String] = []
		list.assign(walked)
		_walked(list)
		var sum := 0
		var chance := 0.0
		for o in Run.phase.paths.options(DEEP):
			sum += int(o["pct"])
			chance += float(o["chance"])
			assert_almost_eq(float(o["chance"]) * 100.0, float(o["pct"]), 1.0)
			assert_eq([o["boss"], o["boss_name"]], [FINALS[o["id"]], Pool.info(FINALS[o["id"]])["name_key"]])
		assert_eq(sum, 100)
		assert_almost_eq(chance, 1.0, 0.0001)


func test_roll_matches_shown_chance() -> void:
	_sign("procedure")
	_walked(["hell"])
	var shown := Run.phase.paths.options(BASE + 2)
	var hits := {}
	for i in ROLLS:
		_walked(["hell"])
		var id := Run.phase.paths.walk(BASE + 2)
		hits[id] = int(hits.get(id, 0)) + 1
	for o in shown:
		assert_eq(o["boss"], "", "na pietrze po drodze boss jest losowy")
		assert_almost_eq(hits[o["id"]] / float(ROLLS), float(o["chance"]), 0.015, o["id"])


func test_final_boss_follows_the_kind() -> void:
	var pool: Pool = Pool.new()
	for id: String in FINALS:
		pool.enter_floor(8, 5, id, true)
		assert_eq(pool.floor_id, FINALS[id])
		pool.enter_floor(5, 5, id)
		assert_eq(pool.floor_id, "main", "pietro base zawsze Audytor")


func test_kind_weights_random_bosses() -> void:
	var count := func(path: String) -> int:
		var n := 0
		for i in 2000:
			var pool: Pool = Pool.new()
			pool.enter_floor(6, 5, path)
			if Pool.info(pool.floor_id)["pool"] != "random":
				fail_test("boss spoza puli random")
			n += int(pool.floor_id == "iron_stoker")
		return n
	assert_gt(int(count.call("hell")), int(count.call("nimbus")) * 2)


func test_main_bosses() -> void:
	var main := DB.bosses.filter(func(b: Dictionary) -> bool: return Pool.is_main(b["id"]))
	assert_eq(main.size(), 5)
	assert_false(Pool.is_main("iron_stoker"))
	DB.floors = _floors
	assert_eq(DB.validate(), [] as Array[String])
	Run.phase.bosses.floor_id = "lucifer"
	assert_eq(Run.phase.ability_boss(), "iron_stoker", "zastepczo umiejetnosc pierwowzoru")
	Run.phase.ability.prepare(Run.phase.ability_boss())
	assert_eq([_phase()["boss"]["id"], _phase()["boss"]["ability"]["id"]], ["lucifer", "iron_stoker"])


## Prawdziwe zejscie na dno: dokument z szansami, rodzaj w zdarzeniach i snapshocie, zapis w trakcie, wpis w Meta.
func test_whole_way_down() -> void:
	for life_seed in 4:
		rec.call(&"stop")
		rec = Recorder.new(["floor_descended", "floor_entered", "descend_offered"])
		_start(life_seed)
		for d in range(BASE, DEEP):
			assert_true(Flow.until(PhaseSystem.OFFER))
			var p := _phase()
			assert_eq(p["offer"]["paths"], p["ahead"]["paths"])
			assert_eq(rec.call(&"of", "descend_offered").back()["paths"], p["offer"]["paths"])
			var ids: Array = p["offer"]["paths"].map(func(o: Dictionary) -> String: return o["id"])
			assert_true(Flow.act(PhaseSystem.ACTION_DESCEND))
			var now: Dictionary = _phase()["floor_path"]
			assert_true(ids.has(now["id"]))
			assert_eq(now["walked"].size(), d + 1 - BASE)
			assert_eq(rec.call(&"of", "floor_descended").back()["path"], now["id"])
			assert_eq(rec.call(&"of", "floor_entered").back()["path"], now["id"])
		var p := _phase()
		var boss: String = FINALS[p["floor_path"]["id"]]
		assert_eq(p["floor_boss"]["id"], boss)
		if boss == "lucifer":
			assert_true((p["floor_path"]["walked"] as Array).slice(0, -1).has("hell"))
		var before := JSON.stringify(p)
		assert_eq(Save.apply_run_dict(JSON.parse_string(JSON.stringify(Save.run_to_dict()))), "")
		assert_eq(JSON.stringify(_phase()), before)
		Flow.until(PhaseSystem.OFFER)
		assert_false(Run.is_alive)
		assert_eq(Meta.main_bosses_beaten, {"main": 1, boss: 1})


func test_certain_boss_is_named_in_the_goal() -> void:
	_walked(["wander", "wander"])
	Run.phase.depth = DEEP - 1
	Run.phase.phase = PhaseSystem.OFFER
	assert_eq(_phase()["offer"]["goal"]["boss_name"], "UI_BOSS_MOST_WANTED_NAME")


func test_old_life_counts_deep_floors_as_plain() -> void:
	Run.phase.paths.fill(DEEP - 1)
	assert_eq(Run.phase.paths.walked, ["wander", "wander"] as Array[String])


func test_beaten_main_bosses_in_meta() -> void:
	Meta.main_bosses_beaten = {"main": 2, "lucifer": 1}
	var d: Dictionary = JSON.parse_string(JSON.stringify(Meta.to_dict()))
	Meta.load_from_dict(d)
	assert_eq(Meta.main_bosses_beaten, {"main": 2, "lucifer": 1})
	d.erase("main_bosses_beaten")
	d["boss_stamps"] = {WHO: {str(BASE): 2, str(DEEP): 1}, "butcher": {str(BASE): 1}}
	Meta.load_from_dict(d)
	assert_eq(Meta.main_bosses_beaten, {"main": 3}, "stary zapis: pieczatki pietra base")
