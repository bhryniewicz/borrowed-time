extends GutTest
# Naczelnik pieczeci (boss_abilities/chain_brute.gd): zamach z zapowiedzia, fala w promieniu, przyspieszenie stworow.

const Fight := preload("res://tests/fixtures/boss_fight.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const BOSS := "chain_brute"

var rec: RefCounted = null
var cfg: Dictionary = {}


func before_each() -> void:
	cfg = DB.boss_ability(BOSS).duplicate(true)
	rec = Recorder.new(["boss_ability_announced", "boss_ability_fired", "machine_disrupted"])


func after_each() -> void:
	rec.call(&"stop")
	Fight.Flow.stop()


func test_preview_texts() -> void:
	Fight.start(BOSS)
	var rows: Array = Fight.json()["preview"]
	assert_eq(rows.size(), 2)
	assert_eq(rows[1]["args"]["pct"], roundi((float(cfg["rush_mult"]) - 1.0) * 100.0))
	assert_eq(Fight.text_errors(rows), [] as Array[String])


func test_warns_stands_then_wave_stops_machines_and_rushes_creatures() -> void:
	assert_true(Fight.fight(BOSS, {"boss_abilities.chain_brute.wave_px": 100000}))
	assert_true(Fight.until_state("phase", "windup"))
	var told: Array = rec.call(&"of", "boss_ability_announced")
	assert_eq([told.size(), told[0]["lead_s"]], [1, float(cfg["lead_s"])])
	assert_eq(Fight.text_errors([told[0]]), [] as Array[String])
	var shown: Array = Fight.state()["targets"]
	assert_eq(shown.size(), Run.machines.instances.size())
	GameAPI.advance(1)
	var at := Fight.boss().dist
	GameAPI.advance(DB.balance.s_to_ticks(float(cfg["lead_s"])) - 2)
	assert_eq(Fight.boss().dist, at, "stoi z uniesiona piescia")
	assert_eq(Fight.json()["creatures_speed_mult"], 1.0)
	GameAPI.advance(1)
	var hit: Dictionary = rec.call(&"of", "boss_ability_fired")[0]
	assert_eq([hit["ability"], hit["machines"]], ["floor_slam", shown])
	assert_eq(Fight.json()["creatures_speed_mult"], float(cfg["rush_mult"]))
	assert_true(MachineSystem.Reach.is_disabled(Run.machines.get_inst(shown[0])))
	GameAPI.advance(DB.balance.s_to_ticks(float(cfg["stun_s"])) + 1)
	assert_false(MachineSystem.Reach.is_disabled(Run.machines.get_inst(shown[0])))
	GameAPI.advance(DB.balance.s_to_ticks(float(cfg["rush_s"])))
	assert_eq(Fight.json()["creatures_speed_mult"], 1.0)


func test_machines_outside_the_wave_keep_working() -> void:
	assert_true(Fight.fight(BOSS, {"boss_abilities.chain_brute.wave_px": 0.5}))
	GameAPI.advance(DB.balance.s_to_ticks(float(cfg["every_s"]) + 2.0))
	assert_true(Fight.state()["waiting"], "czeka na Maszyne w zasiegu")
	assert_eq(rec.call(&"count", "boss_ability_fired"), 0)
	assert_eq(rec.call(&"of", "machine_disrupted").filter(
		func(p: Dictionary) -> bool: return p.get("boss", "") == BOSS), [])
