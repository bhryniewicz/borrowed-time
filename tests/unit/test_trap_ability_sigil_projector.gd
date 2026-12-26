# Umiejetnosc Projektora sigili: Ladunek sasiadow.
extends GutTest

const Flow := preload("res://tests/fixtures/ability_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TRAP := "sigil_projector"
## Sasiad, ktory bije jednego stwora.
const STRIKER := "horn_crusher"
## Sasiad, ktory sam nie bije.
const QUIET := "sin_archive"

var _rec: RefCounted = null


func before_each() -> void:
	Flow.start(TRAP)
	_rec = Recorder.new([&"trap_ability_ready", &"trap_ability_cast", &"trap_ability_ended", &"trap_buffed",
		&"trap_hit"])


func after_each() -> void:
	_rec.call("stop")
	Flow.stop()


func _param(name: String) -> float:
	return float(DB.trap_ability(TRAP)["params"][name])


func _trigger(name: String) -> float:
	return float(DB.trap_ability(TRAP)["trigger"][name])


func _base_damage() -> int:
	return roundi((DB.machine(StringName(STRIKER)) as MachineDef).damage)


func _charged_damage() -> int:
	return roundi(_base_damage() * (1.0 + _param("power")))


func _hits(m: MachineSystem.MachineInst) -> Array:
	return _rec.call("of", "trap_hit").filter(func(p: Dictionary) -> bool: return p["machine"] == m.id).map(
		func(p: Dictionary) -> int: return int(p["damage"]))


func _charges(m: MachineSystem.MachineInst) -> int:
	for b: Dictionary in Flow.json(m)["buffs"]:
		if b["id"] == "charged":
			return int(b["charges"])
	return 0


func test_timer_charges_only_striking_neighbours() -> void:
	# siatka 5×3: projektor w miejscu 1, obok 0 i 2; miejsce 3 jest za daleko
	var t := Flow.build([STRIKER, TRAP, QUIET, STRIKER])
	Flow.creature()
	Flow.seconds(_trigger("first_s") - 0.1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 0)
	Flow.seconds(0.2)
	assert_eq(_rec.call("count", "trap_ability_ready"), 1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	var cast: Dictionary = _rec.call("of", "trap_ability_cast")[0]
	assert_eq([cast["machine"], cast["trap"], cast["ability"], cast["targets"], cast["machines"], cast["duration"]],
		[t[1].id, TRAP, "neighbor_charge", [], [t[0].id], 0.0])
	assert_eq(_rec.call("count", "trap_buffed"), 1)
	var buffed: Dictionary = _rec.call("of", "trap_buffed")[0]
	assert_eq([buffed["machine"], buffed["buff"], buffed["charges"], buffed["source"]],
		[t[0].id, "charged", int(_param("charges")), t[1].id])
	assert_eq([_charges(t[1]), _charges(t[2]), _charges(t[3])], [0, 0, 0])


func test_fires_again_after_full_interval() -> void:
	Flow.build([STRIKER, TRAP])
	Flow.creature()
	Flow.seconds(_trigger("first_s") + _trigger("every_s") - 0.1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	Flow.seconds(0.3)
	assert_eq(_rec.call("count", "trap_ability_cast"), 2)
	assert_eq(_rec.call("count", "trap_ability_ended"), 0, "jednorazowa")


func test_next_strikes_hit_harder_then_back_to_normal() -> void:
	DB.balance.override("trap_abilities.sigil_projector.params.buff_s", 60.0)
	var t := Flow.build([STRIKER, TRAP])
	Flow.creature()
	assert_true(Flow.fire(t[1]))
	var before := _hits(t[0]).size()
	var n := int(_param("charges"))
	assert_eq(_charges(t[0]), n)
	for i in n:
		Run.traps.act(t[0])
		assert_eq(_charges(t[0]), n - 1 - i, "kazde uderzenie gasi jeden ladunek")
	Run.traps.act(t[0])
	var expected: Array = []
	for i in n:
		expected.append(_charged_damage())
	expected.append(_base_damage())
	assert_eq(_hits(t[0]).slice(before), expected)
	assert_eq(_hits(t[1]), [], "projektor sam nie razi")


func test_waits_loaded_for_creature_and_striker() -> void:
	var alone: MachineSystem.MachineInst = Flow.build([TRAP, QUIET])[0]
	Flow.creature()
	assert_false(Flow.fire(alone), "sasiad nie bije")
	assert_eq(Flow.json(alone)["ability"]["ready_in_s"], 0.0)
	Flow.stop()
	Flow.start(TRAP)
	var t := Flow.build([STRIKER, TRAP])
	assert_false(Flow.fire(t[1]), "pusta sala")
	assert_eq(_charges(t[0]), 0)
	Flow.creature()
	GameAPI.advance(1)
	assert_eq(_charges(t[0]), int(_param("charges")))


func test_broken_neighbour_gets_nothing() -> void:
	var t := Flow.build([STRIKER, TRAP])
	Flow.creature()
	Run.machines.break_down(t[0])
	assert_false(Flow.fire(t[1]))
	assert_eq(_rec.call("count", "trap_buffed"), 0)


func test_unused_charge_expires() -> void:
	var t := Flow.build([STRIKER, TRAP])
	var v := Flow.creature()
	Flow.fire(t[1])
	Run.chute.take(v.id)  # nie ma kogo bic
	Flow.seconds(_param("buff_s") - 0.2)
	assert_eq(_charges(t[0]), int(_param("charges")))
	Flow.seconds(0.3)
	assert_eq(_charges(t[0]), 0)
	Flow.creature()
	var before := _hits(t[0]).size()
	Run.traps.act(t[0])
	assert_eq(_hits(t[0]).slice(before), [_base_damage()])


func test_recast_refills_without_stacking() -> void:
	var t := Flow.build([STRIKER, TRAP])
	Flow.creature()
	Flow.fire(t[1])
	Run.traps.act(t[0])
	assert_eq(_charges(t[0]), int(_param("charges")) - 1)
	assert_true(Flow.fire(t[1]))
	assert_eq(_charges(t[0]), int(_param("charges")))
	var before := _hits(t[0]).size()
	Run.traps.act(t[0])
	assert_eq(_hits(t[0]).slice(before), [_charged_damage()])


## Ta sama walka z umiejetnoscia i bez: sasiad zadaje wiecej, dokladnie o premie z wykorzystanych ladunkow.
func test_changes_the_fight() -> void:
	var dealt: Array[float] = []
	for on: bool in [true, false]:
		Flow.stop()
		Flow.start(TRAP, {"phase.traps.abilities": on})
		Flow.build([STRIKER, TRAP])
		var v := Flow.creature(0.0, 5000.0)
		Flow.seconds(_trigger("first_s") + _param("buff_s"))
		dealt.append(v.hp_max - v.hp)
	assert_gt(dealt[1], 0.0)
	assert_almost_eq(dealt[0] - dealt[1], _base_damage() * _param("power") * _param("charges"), 0.01)
