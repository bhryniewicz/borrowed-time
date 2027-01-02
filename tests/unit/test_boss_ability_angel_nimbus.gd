extends GutTest
# Upadly Aniol NIMB-u (boss_abilities/angel_nimbus.gd): polisa na najblizsze stwory, zaklecia ja omijaja, bez obstawy
# zawiesza najdrozsza Maszyne, zapis.

const Ability := preload("res://scripts/systems/boss_abilities/angel_nimbus.gd")
const Fight := preload("res://tests/fixtures/boss_fight.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Fx := preload("res://scripts/ui/boss_fx/angel_nimbus.gd")
const BOSS := "angel_nimbus"
const WIDE := {"boss_abilities.angel_nimbus.aura_px": 100000}
const LONE := {"boss_abilities.angel_nimbus.aura_px": 0}

var rec: RefCounted = null
var cfg: Dictionary = {}


func before_each() -> void:
	cfg = DB.boss_ability(BOSS).duplicate(true)
	rec = Recorder.new(["boss_ability_announced", "boss_ability_fired"])


func after_each() -> void:
	rec.call(&"stop")
	Fight.Flow.stop()


func _wait(s: float) -> void:
	GameAPI.advance(DB.balance.s_to_ticks(s))


func _fired() -> Dictionary:
	return rec.call(&"of", "boss_ability_fired")[0]


## Do zapowiedzi, z duza iloscia zycia u stworow, zeby pulapki ich nie zabily.
func _until_lead(overrides: Dictionary) -> void:
	assert_true(Fight.fight(BOSS, overrides, 8))
	for i in DB.balance.s_to_ticks(40.0):
		if Fight.state()["phase"] == "lead":
			break
		for v: VictimSystem.VictimInst in Run.chute.waiting():
			if v.boss == &"":
				v.hp_max = 90000
				v.hp = 90000.0
		GameAPI.advance(1)
	assert_eq(Fight.state()["phase"], "lead")


func test_preview_texts() -> void:
	Fight.start(BOSS)
	var rows: Array = Fight.json()["preview"]
	assert_eq(rows.size(), 3)
	assert_eq(Fight.text_errors(rows), [] as Array[String])


func test_policy_covers_shown_creatures_against_traps_only() -> void:
	assert_lt(float(cfg["policy_s"]), float(cfg["every_s"]))
	_until_lead(WIDE)
	var told: Dictionary = rec.call(&"of", "boss_ability_announced")[0]
	assert_eq([told["ability"], told["lead_s"]], ["policy", float(cfg["lead_s"])])
	assert_eq(Fight.text_errors([told]), [] as Array[String])
	var shown: Array = Fight.state()["creatures"]
	assert_between(shown.size(), 1, int(cfg["creatures_max"]))
	_wait(float(cfg["lead_s"]))
	assert_eq([_fired()["ability"], _fired()["creatures"]], ["policy", shown])
	var ctx: RefCounted = Run.phase.ability.ctx
	var v := Run.chute.victim_at_ring(shown[0])
	assert_almost_eq(ctx.damage_factor(v), 1.0 - float(cfg["cover_pct"]), 0.001)
	assert_eq(ctx.damage_factor(v, true), 1.0, "zaklecie bije w pelni")
	assert_eq(ctx.damage_factor(Fight.boss()), 1.0, "sam nie jest ubezpieczony")
	var hp := v.hp
	Run.traps.hurt(v, 100.0, null, &"bolt")
	var by_spell := hp - v.hp
	hp = v.hp
	Run.traps.hurt(v, 100.0, Run.machines.instances[0], &"single")
	assert_almost_eq(hp - v.hp, by_spell * (1.0 - float(cfg["cover_pct"])), 0.01)
	_wait(float(cfg["policy_s"]) + 0.1)
	assert_eq(ctx.damage_factor(v), 1.0)
	assert_eq(Fight.state()["creatures"], [])


func test_killed_before_signing_drops_out() -> void:
	_until_lead(WIDE)
	var first: int = Fight.state()["creatures"][0]
	assert_true(Run.phase.ability.ctx.remove_creature(first))
	assert_false((Fight.state()["creatures"] as Array).has(first))
	_wait(float(cfg["lead_s"]))
	assert_false((_fired()["creatures"] as Array).has(first))


func test_alone_suspends_the_dearest_machine() -> void:
	_until_lead(LONE)
	var told: Dictionary = rec.call(&"of", "boss_ability_announced")[0]
	assert_eq(told["ability"], "suspend")
	assert_eq(Fight.text_errors([told]), [] as Array[String])
	var shown: Array = Fight.state()["targets"]
	assert_eq(shown.size(), 1)
	_wait(float(cfg["lead_s"]))
	var m := Run.machines.get_inst(shown[0])
	assert_true(MachineSystem.Reach.is_disabled(m))
	_wait(float(cfg["suspend_s"]) + 0.1)
	assert_false(MachineSystem.Reach.is_disabled(m))


func test_picks_nearest_creatures_and_dearest_working_machine() -> void:
	var a := Ability.new()
	var row := func(i: int, cost: int, alive: bool, off: bool) -> Dictionary:
		return {"index": i, "cost": cost, "alive": alive, "disabled": off}
	a.setup({"creatures_near": func(_at: Vector2, _px: float) -> Array: return range(8),
		"creature": func(id: int) -> Dictionary: return {"state": "out", "x": 80.0 - id * 10.0, "y": 0.0},
		"machines": func() -> Array: return [row.call(1, 10, true, false), row.call(2, 90, false, false),
			row.call(3, 80, true, true), row.call(4, 40, true, false), row.call(5, 40, true, false)]}, cfg)
	assert_eq(a._nearest(Vector2.ZERO), [7, 6, 5, 4, 3, 2, 1, 0].slice(0, int(cfg["creatures_max"])))
	assert_eq(a._dearest(), [4], "zepsuta i wylaczona odpadaja, remis = wczesniejsza")


func test_save_keeps_the_policy() -> void:
	_until_lead(WIDE)
	_wait(float(cfg["lead_s"]) + 1.0)
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	var cover: Dictionary = Run.phase.ability.ctx.cover.duplicate()
	assert_false(cover.is_empty())
	_wait(20.0)
	var straight := JSON.stringify(Fight.json())
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_eq(Run.phase.ability.ctx.cover, cover)
	_wait(20.0)
	assert_eq(JSON.stringify(Fight.json()), straight)


func test_hud_row_is_filled() -> void:
	var s := {"effect_left_s": 0.0, "next_in_s": 3.2, "kind": "", "creatures": [1, 2]}
	for x: Dictionary in [s, s.merged({"effect_left_s": 2.0, "kind": "policy"}, true),
			s.merged({"effect_left_s": 2.0, "kind": "suspend"}, true)]:
		var t := Fx.row_text(x)
		assert_false(t.contains("{") or t.begins_with("BOSS_"), t)
