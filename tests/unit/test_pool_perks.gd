# Kazdy perk z phase.reward.pool na kazdym poziomie (1..max) naprawde dziala: liczba czytana przez gre (obrazenia, cena,
# czas, ladunki…) = baza +/× wartosc z PerkDef.levels. Nowy perk w puli bez pomiaru w PROBES = blad testu.
extends GutTest

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Levels := preload("res://scripts/systems/perk_levels.gd")
const JackpotPick := preload("res://scripts/systems/jackpot_pick.gd")
const GIFT := PhaseSystem.Encounter.Gift
const TRAP: StringName = &"horn_crusher"
const PAID := 100
const TOLERANCE := 0.01

## perk -> {sciezka z levels: [funkcja pomiaru, "add" (baza + wartosc) | "mult" (baza × wartosc)]}.
var _probes := {
	"careful_hands": {"effects.0.value": [_refund_share, "add"], "effects.1.value": [_refund_scrap, "add"]},
	"chalk_outline": {"effects.0.value": [func() -> float: return Run.machines.free_builds_left(), "add"]},
	"ripe_sinners": {"effects.0.value": [func() -> float: return Run.chute.wave_lead().count(&"hardened"), "add"]},
	"quartz_seed": {"effects.0.count": [func() -> float: return Run.crystal_count(&"quartz"), "add"]},
	"force_annex": {"effects.0.value": [func() -> float: return Run.traps.hit_damage(_trap()), "mult"]},
	"overtime_clause": {"effects.0.value": [func() -> float: return TrapSystem.interval_ticks(_trap()), "mult"]},
	"management_paragraph": {"effects.0.value": [_boss_taken, "mult"]},
	"purchasing_rule": {"effects.0.value": [func() -> float: return Run.counter.price(&"test_item"), "mult"]},
	"express_procedure": {"effects.0.value": [func() -> float: return Run.survivors.alembic_ticks(), "mult"]},
	"spare_forms": {"effects.0.value": [func() -> float: return BattleReelSystem.max_charges(), "add"]},
	"condolence_fee": {"effects.0.effect.value": [_wave_souls, "add"]},
}


func before_each() -> void:
	Flow.start()
	DB.counter_items.append({"id": "test_item", "price": {"mode": "fixed", "value": 1000}})


func after_each() -> void:
	DB.counter_items.pop_back()
	Flow.stop()


func _pool() -> Array:
	return DB.balance.get_value("phase.reward.pool")


func _trap() -> MachineSystem.MachineInst:
	for m in Run.machines.instances:
		if m.def_id == TRAP:
			return m
	return Run.machines.build(TRAP, true)


func _paid_trap() -> MachineSystem.MachineInst:
	var m := _trap()
	m.paid = {"blood": PAID, "souls": PAID}
	return m


func _refund_share() -> float:
	return Run.machines.dismantle_currency(_paid_trap())["blood"] / float(PAID)


func _refund_scrap() -> float:
	return Run.machines.dismantle_refund(DB.machine(TRAP) as MachineDef)


func _boss_taken() -> float:
	var v := Run.victims.make_victim(&"medium", &"plain")
	v.boss = &"main"
	return TrapSystem.taken_mult(v)


func _wave_souls() -> float:
	var before := Run.souls
	EventBus.emit(&"wave_cleared", {"depth": 1, "wave": 1, "kind": "wave"})
	return Run.souls - before


func test_every_level_of_every_pool_perk_works() -> void:
	for id: String in _pool():
		assert_true(_probes.has(id), "%s: dopisz pomiar" % id)
		if not _probes.has(id):
			continue
		var def := DB.perk(StringName(id)) as PerkDef
		var probes: Dictionary = _probes[id]
		assert_eq(probes.keys(), def.levels.keys(), id)
		var base := {}
		for path: String in probes:
			base[path] = float(probes[path][0].call())
		for n in range(1, def.max_level() + 1):
			assert_eq(Levels.advance(StringName(id), &"test")["level_to"], n, id)
			for path: String in probes:
				var v := float(def.levels[path][n - 1])
				var want: float = base[path] * v if probes[path][1] == "mult" else base[path] + v
				assert_almost_eq(float(probes[path][0].call()), want, maxf(TOLERANCE, absf(want) * TOLERANCE),
					"%s %s poziom %d" % [id, path, n])
		assert_false(Levels.can_upgrade(StringName(id)), id)


## Jackpot i Mentor przy pelnej puli: kazdy perk trafia na karte nowa i na kazde ulepszenie.
func test_jackpot_and_mentor_reach_every_pool_perk() -> void:
	DB.balance.override(GIFT.PATH + "variants", (DB.balance.get_value(GIFT.PATH + "variants") as Array).filter(
		func(v: Dictionary) -> bool: return v["id"] == "mentor"))
	for id: String in _pool():
		DB.balance.override("phase.reward.pool", [id])
		for n in range(1, (DB.perk(StringName(id)) as PerkDef).max_level() + 1):
			var cards := JackpotPick.roll()
			assert_eq(cards.map(func(c: Dictionary) -> Array: return [c["perk"], c["level_to"]]), [[id, n]])
			assert_eq(cards[0]["desc_args"].is_empty(), false, id)
			var gift := GIFT.draw()
			assert_eq([gift["reward"]["perk"], gift["reward"]["level_to"]], [id, n])
			GIFT.decide(gift, {})
			assert_eq(Run.perk_level(StringName(id)), n)
		assert_eq(JackpotPick.roll(), [] as Array[Dictionary], "%s na maksimum" % id)
		Run.perks.clear()


## Cala pula przez same jackpoty: konczy sie na limicie perkow, wszystkie na maksimum, potem nie ma czego dac.
func test_full_pool_ends_at_the_cap() -> void:
	var cap := int(DB.balance.get_value("phase.reward.max_perks"))
	assert_gt(_pool().size(), cap, "limit ma znaczenie")
	var steps := 0
	while JackpotPick.possible():
		var cards := JackpotPick.roll()
		assert_between(cards.size(), 1, int(DB.balance.get_value("reels.bonus.jackpot.choices")))
		Levels.advance(StringName(str(cards[-1]["perk"])), &"jackpot")
		steps += 1
		if steps > 1000:
			break
	assert_eq(Run.perks.size(), cap)
	assert_eq(steps, Run.perks.reduce(func(sum: int, id: StringName) -> int:
		return sum + (DB.perk(id) as PerkDef).max_level(), 0))
