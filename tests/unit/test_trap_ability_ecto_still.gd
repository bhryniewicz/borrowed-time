# Umiejetnosc Destylatora ektoplazmy: Destylat.
extends GutTest

const Flow := preload("res://tests/fixtures/ability_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const TRAP := "ecto_still"
## Sasiad, ktory sam nie bije i nie leczy.
const QUIET := "sin_archive"
const HITTER := "horn_crusher"

var _rec: RefCounted = null


func before_each() -> void:
	Flow.start(TRAP)
	_rec = Recorder.new([&"trap_ability_ready", &"trap_ability_cast", &"trap_ability_ended", &"trap_buffed",
		&"machine_repaired", &"trap_hit"])


func after_each() -> void:
	_rec.call("stop")
	Flow.stop()


func _param(name: String) -> float:
	return float(DB.trap_ability(TRAP)["params"][name])


func _need() -> int:
	return int(DB.trap_ability(TRAP)["trigger"]["n"])


func _kill(n: int) -> void:
	for i in n:
		var v := Flow.creature()
		Run.traps.hurt(v, v.hp, null, &"test")


func _buffs(m: MachineSystem.MachineInst) -> Array:
	return Flow.json(m)["buffs"].map(func(b: Dictionary) -> String: return b["id"])


func _break(m: MachineSystem.MachineInst) -> void:
	m.hp = 0.0
	Run.machines.break_down(m)


func _last_cast() -> Dictionary:
	return _rec.call("of", "trap_ability_cast").back()


func test_kills_fire_it_and_count_starts_over() -> void:
	var t := Flow.build([QUIET, TRAP, QUIET])
	GameAPI.advance(1)
	_kill(_need() - 1)
	Flow.seconds(1.0)
	assert_eq(_rec.call("count", "trap_ability_cast"), 0)
	assert_eq(Flow.json(t[1])["ability"]["count"], _need() - 1)
	_kill(1)
	GameAPI.advance(1)
	assert_eq(_rec.call("count", "trap_ability_ready"), 1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)
	var cast := _last_cast()
	assert_eq([cast["machine"], cast["trap"], cast["ability"], cast["targets"], cast["machines"], cast["duration"]],
		[t[1].id, TRAP, "distillate", [], [t[0].id, t[2].id], 0.0])
	assert_eq(cast["extra"], {"mode": "haste"})
	assert_eq(Flow.json(t[1])["ability"]["count"], 0)
	_kill(_need())
	GameAPI.advance(1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 2, "odnawia sie")


func test_revives_one_broken_neighbour_first() -> void:
	var t := Flow.build([QUIET, TRAP, QUIET])
	_break(t[0])
	_break(t[2])
	assert_true(Flow.fire(t[1]))
	assert_eq([_last_cast()["extra"], _last_cast()["machines"]], [{"mode": "revive"}, [t[0].id]])
	assert_false(MachineHealth.is_broken(t[0]))
	assert_almost_eq(t[0].hp, t[0].hp_max * _param("revive"), 0.01)
	assert_true(MachineHealth.is_broken(t[2]), "tylko jedna na raz")
	var fixed: Dictionary = _rec.call("of", "machine_repaired")[0]
	assert_eq([fixed["machine"], fixed["by"], fixed["was_broken"]], [t[0].id, "ability", true])
	assert_true(Flow.fire(t[1]))
	assert_false(MachineHealth.is_broken(t[2]), "druga przy nastepnym odpaleniu, przed naprawa pierwszej")


func test_heals_only_damaged_neighbours_up_to_full() -> void:
	var t := Flow.build([QUIET, TRAP, QUIET])
	t[0].hp = t[0].hp_max * 0.5
	var before: float = t[0].hp
	assert_true(Flow.fire(t[1]))
	assert_eq([_last_cast()["extra"], _last_cast()["machines"]], [{"mode": "heal"}, [t[0].id]])
	assert_almost_eq(t[0].hp - before, _param("heal"), 0.01)
	assert_eq(_buffs(t[2]), [], "cala nie dostaje nic, gdy ktos jest uszkodzony")
	t[0].hp = t[0].hp_max - _param("heal") * 0.5
	assert_true(Flow.fire(t[1]))
	assert_eq(t[0].hp, float(t[0].hp_max), "nie ponad pelne zycie")


func test_haste_expires_and_does_not_stack() -> void:
	var t := Flow.build([QUIET, TRAP])
	var base := Run.machines.speed(t[0])
	assert_true(Flow.fire(t[1]))
	assert_almost_eq(Run.machines.speed(t[0]), base * (1.0 + _param("haste")), 0.001)
	assert_eq(_buffs(t[1]), [], "sam destylator nic nie dostaje")
	Flow.seconds(_param("buff_s") * 0.5)
	assert_true(Flow.fire(t[1]))
	assert_almost_eq(Run.machines.speed(t[0]), base * (1.0 + _param("haste")), 0.001)
	Flow.seconds(_param("buff_s") - 0.1)
	assert_eq(_buffs(t[0]), ["haste"], "drugie odpalenie liczy czas od nowa")
	Flow.seconds(0.2)
	assert_eq(_buffs(t[0]), [])
	assert_almost_eq(Run.machines.speed(t[0]), base, 0.001)
	assert_eq(_rec.call("count", "trap_ability_ended"), 0, "jednorazowa")


func test_waits_loaded_without_neighbours_in_reach() -> void:
	var t := Flow.build([TRAP, QUIET, QUIET])
	Run.machines.dismantle(t[1].id, &"test")
	_break(t[2])
	assert_false(Flow.fire(t[0]), "zepsuta stoi za daleko")
	assert_true(Flow.json(t[0])["ability"]["ready"])
	assert_true(MachineHealth.is_broken(t[2]))
	Run.machines.build(StringName(QUIET), true)
	GameAPI.advance(1)
	assert_eq(_rec.call("count", "trap_ability_cast"), 1)


## Ta sama walka z umiejetnoscia i bez: po zabojstwach zepsuta prasa znow bije.
func test_revive_changes_the_fight() -> void:
	assert_eq(_fight(true, _work_s() + 1.0), [1, 0] as Array[int])


## Cala prasa bije wczesniej: w czasie miedzy cyklem przyspieszonym a zwyklym.
func test_haste_changes_the_fight() -> void:
	var fast := _work_s() / (1.0 + _param("haste"))
	assert_eq(_fight(false, (fast + _work_s()) * 0.5), [1, 0] as Array[int])


func _work_s() -> float:
	return (DB.machine(StringName(HITTER)) as MachineDef).work_time_s


## Uderzenia prasy w `s` sekund od zabojstw: [z umiejetnoscia, bez].
func _fight(broken: bool, s: float) -> Array[int]:
	var out: Array[int] = []
	for on: bool in [true, false]:
		Flow.stop()
		Flow.start(TRAP, {"phase.traps.abilities": on})
		var t := Flow.build([HITTER, TRAP])
		GameAPI.advance(1)
		if broken:
			_break(t[0])
		_kill(_need())
		Flow.creature()
		_rec.call("clear")
		Flow.seconds(s)
		out.append(_rec.call("of", "trap_hit").filter(
			func(p: Dictionary) -> bool: return p["machine"] == t[0].id).size())
	return out
