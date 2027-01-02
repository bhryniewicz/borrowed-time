extends GutTest
# Kapelan zakladowy (boss_abilities/censer_priest.gd): staly rytm kadzielnicy, leczenie rannych w dymie i bossa.

const Ability := preload("res://scripts/systems/boss_abilities/censer_priest.gd")
const Fight := preload("res://tests/fixtures/boss_fight.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const BOSS := "censer_priest"

var rec: RefCounted = null
var cfg: Dictionary = {}
var boss_healed: Array = []


func before_each() -> void:
	cfg = DB.boss_ability(BOSS).duplicate(true)
	rec = Recorder.new(["boss_ability_announced", "boss_ability_fired", "boss_healed"])
	boss_healed = []


func after_each() -> void:
	rec.call(&"stop")
	Fight.Flow.stop()


func test_preview_texts() -> void:
	Fight.start(BOSS)
	var rows: Array = Fight.json()["preview"]
	assert_eq(rows.size(), 2)
	assert_eq(Fight.text_errors(rows), [] as Array[String])


func test_steady_rhythm_with_a_warning_before_every_swing() -> void:
	assert_true(Fight.fight(BOSS))
	GameAPI.advance(DB.balance.s_to_ticks(float(cfg["every_s"]) * 3.0) + 1)
	assert_eq(rec.call(&"count", "boss_ability_fired"), 3)
	assert_eq(rec.call(&"count", "boss_ability_announced"), 3)
	var told: Dictionary = rec.call(&"of", "boss_ability_announced")[0]
	assert_eq(told["lead_s"], float(cfg["lead_s"]))
	assert_eq(Fight.text_errors([told]), [] as Array[String])


## Prawdziwa walka: ranny stwor w dymie zdrowieje, zdrowy i za daleki nie, a zycie nie przekracza pelnego.
func test_heals_only_hurt_creatures_in_the_smoke() -> void:
	assert_true(Fight.fight(BOSS, {}, 6))
	var ctx: RefCounted = Run.phase.ability.ctx
	var out: Array = []
	for i in DB.balance.s_to_ticks(20.0):
		out = ctx.Creatures.on_floor().filter(func(c: VictimSystem.VictimInst) -> bool: return c.path_id != &"")
		if out.size() >= 2:
			break
		GameAPI.advance(1)
	assert_gte(out.size(), 2)
	var one: VictimSystem.VictimInst = out[0]
	var at: Vector2 = ctx.RoomLayout.pos(one)
	for v: VictimSystem.VictimInst in out:
		v.hp = v.hp_max
	one.hp = one.hp_max * 0.5
	assert_eq(ctx.heal_creatures(at + Vector2(500, 0), 10.0, 0.25), [], "za daleko")
	assert_eq(ctx.heal_creatures(at, 100000.0, 0.25), [one.id], "tylko ranny, bez bossa")
	assert_almost_eq(one.hp, one.hp_max * 0.75, 0.01)
	ctx.heal_creatures(at, 100000.0, 0.9)
	assert_eq(one.hp, float(one.hp_max))


func _swing_with(healed: Array) -> void:
	var a := Ability.new()
	a.setup({"boss_pos": func() -> Vector2: return Vector2.ZERO, "boss_hp_max": func() -> float: return 1000.0,
		"heal_creatures": func(_at: Vector2, _px: float, _pct: float) -> Array: return healed,
		"heal_boss": func(n: float) -> float:
			boss_healed.append(n)
			return n,
		"emit": func(_e: String, _d: Dictionary) -> void: pass}, cfg)
	a._swing()


func test_boss_heals_per_healed_creature_up_to_a_cap() -> void:
	_swing_with([])
	assert_eq(boss_healed, [], "pusty dym nic nie leczy")
	_swing_with([1, 2])
	_swing_with(range(50))
	assert_almost_eq(float(boss_healed[0]), 20.0 * float(cfg["boss_heal_pct"]), 0.001)
	assert_almost_eq(float(boss_healed[1]), 10.0 * float(cfg["boss_heal_max_pct"]), 0.001)
