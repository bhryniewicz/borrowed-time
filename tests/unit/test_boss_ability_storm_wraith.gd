extends GutTest
# Inkasent pradu (boss_abilities/storm_wraith.gd): ladowanie z zapowiedzia, skoki lancucha, przerwa, zapis.

const Ability := preload("res://scripts/systems/boss_abilities/storm_wraith.gd")
const Fight := preload("res://tests/fixtures/boss_fight.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const BOSS := "storm_wraith"

var rec: RefCounted = null
var cfg: Dictionary = {}


func before_each() -> void:
	cfg = DB.boss_ability(BOSS).duplicate(true)
	rec = Recorder.new(["boss_ability_announced", "boss_ability_fired", "machine_disrupted"])


func after_each() -> void:
	rec.call(&"stop")
	Fight.Flow.stop()


## Lancuch dla Maszyn w jednym rzedzie, boss w zerze.
func _chain(xs: Array, broken: Array = []) -> Array:
	var a := Ability.new()
	a.setup({"boss_pos": func() -> Vector2: return Vector2.ZERO, "machines": func() -> Array:
		return range(xs.size()).map(func(i: int) -> Dictionary:
			return {"index": i, "x": float(xs[i]), "y": 0.0, "alive": not broken.has(i)})}, cfg)
	return a._find_chain()


func test_chain_goes_to_the_nearest_and_stops_at_a_gap() -> void:
	var reach := float(cfg["reach_px"])
	var jump := float(cfg["jump_px"])
	assert_eq(_chain([10.0 + jump, 10.0, 10.0 + jump * 2.0]), [1, 0, 2], "po kolei, najblizsza poprzedniej")
	assert_eq(_chain([10.0, 11.0 + jump]), [0], "za duza przerwa urywa lancuch")
	assert_eq(_chain([reach + 1.0]), [], "pierwsza za daleko od bossa")
	assert_eq(_chain([1.0, 2.0, 3.0, 4.0, 5.0]).size(), int(cfg["targets_max"]))
	assert_eq(_chain([1.0, 2.0], [0]), [1], "zepsuta nie przewodzi")


func test_preview_texts() -> void:
	Fight.start(BOSS)
	var j := Fight.json()
	assert_false(j["active"])
	assert_eq((j["preview"] as Array).size(), 2)
	assert_eq(Fight.text_errors(j["preview"]), [] as Array[String])


func test_warns_stands_then_switches_off_shown_machines() -> void:
	assert_true(Fight.fight(BOSS, {"boss_abilities.storm_wraith.reach_px": 100000}))
	assert_true(Fight.until_state("phase", "charge"))
	var told: Array = rec.call(&"of", "boss_ability_announced")
	assert_eq([told.size(), told[0]["lead_s"]], [1, float(cfg["lead_s"])])
	assert_eq(Fight.text_errors([told[0]]), [] as Array[String])
	var shown: Array = Fight.state()["targets"]
	assert_between(shown.size(), 1, int(cfg["targets_max"]))
	GameAPI.advance(1)
	var at := Fight.boss().dist
	GameAPI.advance(DB.balance.s_to_ticks(float(cfg["lead_s"])) - 2)
	assert_eq(Fight.boss().dist, at, "stoi, gdy sie laduje")
	assert_eq(rec.call(&"count", "boss_ability_fired"), 0)
	GameAPI.advance(1)
	var hit: Dictionary = rec.call(&"of", "boss_ability_fired")[0]
	assert_eq([hit["ability"], hit["machines"]], ["discharge", shown])
	assert_eq(Fight.state()["since_s"], 0.0)
	assert_true(MachineSystem.Reach.is_disabled(Run.machines.get_inst(shown[0])))
	GameAPI.advance(DB.balance.s_to_ticks(float(cfg["disable_s"])) + 1)
	assert_false(MachineSystem.Reach.is_disabled(Run.machines.get_inst(shown[0])))
	assert_eq(Fight.state()["targets"], [])
	assert_gt(Fight.boss().dist, at)


func test_waits_without_a_machine_in_reach() -> void:
	assert_true(Fight.fight(BOSS, {"boss_abilities.storm_wraith.reach_px": 0.5}))
	GameAPI.advance(DB.balance.s_to_ticks(float(cfg["every_s"]) + 2.0))
	assert_true(Fight.state()["waiting"])
	assert_eq(rec.call(&"count", "boss_ability_announced"), 0)
