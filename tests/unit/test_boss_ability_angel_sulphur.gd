extends GutTest
# Aniol Siarki (boss_abilities/angel_sulphur.gd): zapowiedz, chmura na posadzce, zaklecie ja spala, postoj, zapis.

const Fight := preload("res://tests/fixtures/boss_fight.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Fx := preload("res://scripts/ui/boss_fx/angel_sulphur.gd")
const BOSS := "angel_sulphur"
const WIDE := {"boss_abilities.angel_sulphur.cloud_px": 100000}

var rec: RefCounted = null
var cfg: Dictionary = {}


func before_each() -> void:
	cfg = DB.boss_ability(BOSS).duplicate(true)
	rec = Recorder.new(["boss_ability_announced", "boss_ability_fired", "machine_disrupted"])


func after_each() -> void:
	GameAPI.clock_ui = false
	rec.call(&"stop")
	Fight.Flow.stop()


func _wait(s: float) -> void:
	GameAPI.advance(DB.balance.s_to_ticks(s))


func _of(ability: String) -> Array:
	return rec.call(&"of", "boss_ability_fired").filter(func(p: Dictionary) -> bool: return p["ability"] == ability)


func _until_cloud() -> void:
	assert_true(Fight.until_state("phase", "lead"))
	_wait(float(cfg["lead_s"]))
	assert_gt(float(Fight.state()["cloud_left_s"]), 0.0)


func test_preview_texts() -> void:
	Fight.start(BOSS)
	var j := Fight.json()
	assert_false(j["active"])
	assert_eq((j["preview"] as Array).size(), 2)
	assert_eq(Fight.text_errors(j["preview"]), [] as Array[String])


func test_warns_stands_then_leaves_a_cloud_that_ends() -> void:
	assert_lt(float(cfg["cloud_s"]), float(cfg["every_s"]))
	assert_true(Fight.fight(BOSS, WIDE))
	assert_true(Fight.until_state("phase", "lead"))
	var told: Dictionary = rec.call(&"of", "boss_ability_announced")[0]
	assert_eq(told["lead_s"], float(cfg["lead_s"]))
	assert_eq(Fight.text_errors([told]), [] as Array[String])
	var shown: Array = Fight.state()["targets"]
	assert_false(shown.is_empty())
	GameAPI.advance(1)
	var at := Fight.boss().dist
	GameAPI.advance(DB.balance.s_to_ticks(float(cfg["lead_s"])) - 2)
	assert_eq(Fight.boss().dist, at, "stoi w zapowiedzi")
	assert_eq(_of("sulphur_cloud").size(), 0)
	GameAPI.advance(1)
	assert_eq(_of("sulphur_cloud")[0]["machines"], shown)
	var m := Run.machines.get_inst(shown[0])
	assert_almost_eq(MachineSystem.Reach.slow_pct(m), float(cfg["slow_pct"]), 0.001)
	var place: Dictionary = Fight.state()["cloud"]
	_wait(2.0)
	assert_gt(Fight.boss().dist, at, "idzie dalej")
	assert_eq(Fight.state()["cloud"], place, "chmura zostaje")
	_wait(float(cfg["cloud_s"]))
	assert_eq(MachineSystem.Reach.slow_pct(m), 0.0)
	assert_eq([Fight.state()["targets"], Fight.state()["cloud"]], [[], {}])


func test_spell_burns_a_hanging_cloud() -> void:
	assert_true(Fight.fight(BOSS, WIDE))
	_until_cloud()
	var m := Run.machines.get_inst(Fight.state()["targets"][0])
	Run.battle._cast("mark", 1)
	assert_eq(MachineSystem.Reach.slow_pct(m), 0.0, "Maszyny wracaja od razu")
	assert_false(_of("sulphur_burned")[0]["early"])
	assert_eq(Fight.json()["damage_taken_mult"], float(cfg["burn_taken_mult"]))
	assert_eq(Fight.state()["cloud"], {})
	_wait(float(cfg["burn_s"]) + 0.1)
	assert_eq(Fight.json()["damage_taken_mult"], 1.0)
	Run.battle._cast("mark", 1)
	assert_eq(_of("sulphur_burned").size(), 1, "bez chmury nie ma czego spalic")


func test_spell_in_the_warning_stops_the_cloud_before_it_spreads() -> void:
	assert_true(Fight.fight(BOSS, WIDE))
	assert_true(Fight.until_state("phase", "lead"))
	Run.battle._cast("mark", 1)
	assert_true(_of("sulphur_burned")[0]["early"])
	assert_eq(Fight.json()["announced"], {})
	assert_eq(Fight.json()["speed_mult"], 1.0)
	_wait(float(cfg["lead_s"]) + 1.0)
	assert_eq(_of("sulphur_cloud").size(), 0)


## Z ekranem i zaplata na krecenie walka stoi az do decyzji; bez niej nie ma na co czekac.
func test_pause_only_when_the_player_can_answer() -> void:
	assert_true(Fight.fight(BOSS, WIDE))
	GameAPI.clock_ui = true
	Run.souls = 1000
	Run.blood = 1000
	assert_true(Fight.until_state("phase", "lead"))
	assert_true(Fight.json()["held"])
	_wait(10.0)
	assert_eq(Fight.state()["phase"], "lead", "stoi bez limitu czasu")
	assert_true(GameAPI.decide({"id": "boss_pass"})["ok"])
	_wait(float(cfg["lead_s"]))
	assert_eq(_of("sulphur_cloud").size(), 1)
	Run.souls = 0
	Run.blood = 0
	assert_true(Fight.until_state("phase", "lead"))
	assert_false(Fight.json()["held"])


func test_waits_without_a_machine_in_reach() -> void:
	assert_true(Fight.fight(BOSS, {"boss_abilities.angel_sulphur.cloud_px": 0.5}))
	_wait(float(cfg["every_s"]) + 2.0)
	assert_true(Fight.state()["waiting"])
	assert_eq(rec.call(&"count", "boss_ability_announced"), 0)


func test_save_keeps_the_cloud() -> void:
	assert_true(Fight.fight(BOSS, WIDE))
	_until_cloud()
	_wait(1.0)
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	_wait(20.0)
	var straight := JSON.stringify(Fight.json())
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	_wait(20.0)
	assert_eq(JSON.stringify(Fight.json()), straight)


func test_hud_rows_are_filled() -> void:
	var s := {"cloud_left_s": 0.0, "waiting": false, "next_in_s": 4.2, "burn_left_s": 1.5, "burn_pct": 50}
	assert_string_contains(Fx.cloud_text(s), "5")
	assert_string_contains(Fx.cloud_text(s.merged({"cloud_left_s": 2.1}, true)), "3")
	for t: String in [Fx.cloud_text(s.merged({"waiting": true}, true)), Fx.burn_text(s)]:
		assert_false(t.contains("{") or t.begins_with("BOSS_"), t)
