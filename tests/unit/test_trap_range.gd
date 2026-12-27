# Zasieg pulapek (27.12.2026): cele w promieniu i ich kolejnosc, wybuch, lancuch, promien, klatka, dobijanie, bicie
# najblizszej Maszyny. Bez drog (test_trap_system) pulapki siegaja calej sali.
extends GutTest

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Room := preload("res://scripts/systems/room_layout.gd")


func before_each() -> void:
	Flow.start({"phase.paths.enabled": true})


func after_each() -> void:
	Flow.stop()


func _sala(rows: Array) -> Array:
	for k in Run.chute.rings.size():
		Run.chute.rings[k] = null
	var out: Array = []
	for i in rows.size():
		var v := Run.victims.make_victim(&"medium", &"plain")
		TrapSystem.set_hp(v, 100.0)
		v.path_id = &"e"
		v.dist = rows[i]
		v.attack = 1.0
		Run.chute.rings[i] = v
		out.append(v)
	return out


func _trap(def: StringName, slot: int) -> MachineSystem.MachineInst:
	return Run.machines.build(def, true, slot)


func _of_effect(effect: StringName) -> StringName:
	for d: MachineDef in DB.all(&"machines"):
		if d.effect == effect:
			return d.id
	return &""


func test_range_single_and_order() -> void:
	var m := _trap(_of_effect(&"single"), 6)
	var el := Room.entry_len(&"e")
	# obchod od join 7: 0 px = (1151,580); 1300 px dalej = lewa strona sali
	var v := _sala([el + 10.0, el + 1300.0, el + 60.0, -20.0])
	assert_eq(Run.traps._reachable(m), [v[2], v[0]])
	assert_eq(Run.traps._strike_targets(m)[0], v[2])
	assert_true(TrapSystem.in_range(m, v[0]))
	assert_false(TrapSystem.in_range(m, v[1]))
	_sala([el + 1300.0])
	assert_false(Run.traps.act(m), "bez celu zostaje naladowana")


func test_splash_chain_beam_hold() -> void:
	var el := Room.entry_len(&"e")
	var sp := _trap(_of_effect(&"splash"), 6)
	var v := _sala([el + 60.0, el, el + 1300.0])
	assert_eq(Run.traps._strike_targets(sp).slice(0, 2), [v[0], v[1]])
	assert_false(Run.traps._strike_targets(sp).has(v[2]))
	var ch := _trap(_of_effect(&"chain"), 6 + 2)
	v = _sala([el + 1300.0, el + 60.0, el])
	assert_eq(Run.traps._strike_targets(ch), [v[1], v[2]], "skok najwyzej chain_px")
	var be := _trap(_of_effect(&"beam"), 4)
	v[0].hp = 900.0
	v[2].hp = 200.0
	assert_eq(Run.traps._strike_targets(be)[0], v[2])
	var ho := _trap(_of_effect(&"hold"), 2)
	v[0].attack = 99.0
	v[1].attack = 5.0
	assert_true(Run.traps.act(ho))
	assert_true(v[1].is_held())
	assert_false(v[0].is_held())
	var bu := _trap(_of_effect(&"burn_all"), 1)
	assert_eq(TrapSystem.range_of(bu), 0.0)
	assert_eq(Run.traps._strike_targets(bu).size(), 3)


func test_assignments_nearest() -> void:
	var a := _trap(&"salt_pump", 6)
	var el := Room.entry_len(&"e")
	var v := _sala([el, el + 1300.0, -5.0])
	var list := MachineHealth.assignments()
	assert_eq(list.size(), 1)
	assert_eq([list[0]["victim"], list[0]["machine"]], [v[0], a])


func test_execute_only_in_range() -> void:
	var m := _trap(_of_effect(&"execute"), 6)
	var el := Room.entry_len(&"e")
	var v := _sala([el + 1300.0])
	v[0].hp = 1.0
	assert_false(Run.traps.act(m), "slaby stwor po drugiej stronie sali zostaje")
	v[0].dist = el
	assert_true(Run.traps.act(m))


func test_range_follows_a_moved_trap() -> void:
	var m := _trap(_of_effect(&"single"), 6)
	var v := _sala([Room.entry_len(&"e") + 1300.0])
	assert_false(TrapSystem.in_range(m, v[0]))
	assert_true(GameAPI.decide({"id": "move_machine", "params": {"machine": m.id, "slot": 5}})["ok"])
	assert_true(TrapSystem.in_range(m, v[0]))


func test_every_attack_effect_has_a_range_or_hits_the_whole_room() -> void:
	for k: String in DB.balance.get_value("phase.paths.range_px"):
		assert_ne(_of_effect(StringName(k)), &"", "range_px.%s: zadna pulapka nie ma takiego efektu" % k)
