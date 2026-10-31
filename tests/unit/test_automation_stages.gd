# Etapy automatyzacji (AutomationSystem, M6): odblokowanie, naprawa (4), Warsztat (5), Konstruktor (6), Kolejka (7).
extends GutTest

const World := preload("res://tests/fixtures/m2_world.gd")
const W6 := preload("res://tests/fixtures/m6_world.gd")

var au: Node


func before_each() -> void:
	W6.reset()
	var a := W6.automation()
	au = a[0]
	if a[1]:
		autofree(au)
	au.reset()
	watch_signals(Events)


func after_each() -> void:
	W6.restore()


func _unlock(stat_name: StringName) -> void:
	Run.add_modifier(W6.SRC, stat_name, 1.0)


func test_stage_unlocking() -> void:
	assert_true(au.is_stage_unlocked(au.STAGE_MANUAL))
	for s in range(au.STAGE_EXECUTIONER, au.STAGE_COUNT + 1):
		assert_false(au.is_stage_unlocked(s), "etap %d zablokowany na starcie" % s)
	W6.add_helper(&"executioner")
	assert_true(au.is_stage_unlocked(au.STAGE_EXECUTIONER))
	assert_false(au.is_stage_unlocked(au.STAGE_CONFESSOR))
	W6.add_helper(&"confessor")
	assert_true(au.is_stage_unlocked(au.STAGE_CONFESSOR))
	_unlock(&"automation_repair")
	_unlock(&"automation_queue")
	assert_eq(au.unlocked_stages(), [1, 2, 3, 4, 7] as Array[int])
	assert_false(au.is_stage_unlocked(0))
	assert_false(au.is_stage_unlocked(8))


func test_automation_unlocked_on_new_life() -> void:
	au.reset()
	assert_signal_not_emitted(Events, "automation_unlocked")
	_unlock(&"automation_build")
	au.reset()
	assert_signal_emitted_with_parameters(Events, "automation_unlocked", [au.STAGE_BUILD])
	au.reset()
	assert_signal_emit_count(Events, "automation_unlocked", 1, "tylko nowe etapy")


func test_auto_repair_only_when_unlocked() -> void:
	assert_true(W6.build(0, World.PENDULUM))
	W6.break_trap(0)
	Run.add_parts(&"chain", 5)
	Run.add_parts(&"rusty_spring", 5)
	au.tick(0.1)
	assert_true(Run.nest(0).broken)
	_unlock(&"automation_repair")
	au.tick(0.1)
	assert_false(Run.nest(0).broken)
	assert_signal_emitted_with_parameters(Events, "trap_repaired", [0])


func test_craft_part_intent() -> void:
	Run.blood = 100
	assert_false(au.can_craft(&"chain"), "Warsztat zablokowany")
	W6.unlock_workshop()  # M8: Klucz do Warsztatu
	var cost: int = au.craft_cost(&"chain")
	assert_gt(cost, 0)
	var before := Run.part_count(&"chain")
	assert_true(au.craft_part(&"chain"))
	assert_eq(Run.part_count(&"chain"), before + 1)
	assert_eq(Run.blood, 100 - cost)
	assert_signal_emitted_with_parameters(Events, "part_crafted", [&"chain"])
	Run.blood = cost - 1
	assert_false(au.craft_part(&"chain"))
	assert_eq(au.craft_cost(&"nope"), -1)


func test_workshop_crafts_on_interval_lowest_part() -> void:
	W6.unlock_workshop()  # M8: Klucz do Warsztatu
	Run.blood = 100
	Run.parts = {&"chain": 5, &"rusty_spring": 5, &"wire": 0, &"clockwork": 5, &"vial": 5}  # M7: nowe czesci z zapasem
	au.tick(Run.stat(&"workshop_craft_s") * 0.5)
	assert_signal_not_emitted(Events, "part_crafted")
	au.tick(Run.stat(&"workshop_craft_s") * 0.5)
	assert_signal_emitted_with_parameters(Events, "part_crafted", [&"wire"])


func test_workshop_prefers_needed_part() -> void:
	W6.unlock_workshop()  # M8: Klucz do Warsztatu
	_unlock(&"automation_build")
	assert_true(au.set_auto_build(0, World.PENDULUM))
	Run.parts = {&"chain": 2, &"rusty_spring": 0, &"wire": 0}
	assert_eq(au.workshop_target(), &"rusty_spring", "brakuje sprezyny do Wahadla")


func test_workshop_skips_parts_of_unknown_schematics() -> void:
	# Decyzja autora 2026-10-27: bez celu Konstruktora tylko czesci znanych schematow.
	W6.unlock_workshop()  # M8: Klucz do Warsztatu
	var saved: Array[StringName] = Meta.schematics.duplicate()
	Meta.schematics.erase(&"wheel_1")
	Meta.schematics.erase(&"vials_1")
	Run.parts = {&"chain": 5, &"rusty_spring": 5, &"wire": 5, &"clockwork": 0, &"vial": 0}
	var known: Dictionary = au.known_schematic_parts()
	assert_false(known.has(&"clockwork"), "bez schematu Kola")
	assert_false(known.has(&"vial"), "bez schematu Fiolek")
	var t: StringName = au.workshop_target()
	assert_ne(t, &"clockwork")
	assert_ne(t, &"vial")
	assert_true(known.has(t), "cel z czesci znanych schematow")
	Meta.schematics.append(&"wheel_1")
	assert_eq(au.workshop_target(), &"clockwork", "Kolo odkryte -> mechanizm (najmniej)")
	Meta.schematics.append(&"vials_1")
	Run.parts[&"clockwork"] = 3
	assert_eq(au.workshop_target(), &"vial", "Fiolki odkryte -> fiolka (najmniej)")
	Meta.schematics.assign(saved)


func test_workshop_target_empty_when_no_known_schematic_parts() -> void:
	W6.unlock_workshop()  # M8: Klucz do Warsztatu
	DB._defs[&"schematics"] = {}  # brak znanych schematow (DB.reload w W6.restore)
	assert_true(au.known_schematic_parts().is_empty())
	assert_eq(au.workshop_target(), &"")
	Run.blood = 100
	au.tick(Run.stat(&"workshop_craft_s"))
	assert_signal_not_emitted(Events, "part_crafted")


func test_auto_build_target_validation() -> void:
	assert_false(au.set_auto_build(0, &"nope"))
	assert_false(au.set_auto_build(99, World.PENDULUM))
	assert_true(au.set_auto_build(0, World.PENDULUM))
	assert_eq(au.auto_build_target(0), World.PENDULUM)
	assert_signal_emitted_with_parameters(Events, "auto_build_changed", [0, World.PENDULUM])
	assert_true(au.set_auto_build(0, &""))
	assert_eq(au.auto_build_target(0), &"")


func test_constructor_builds_empty_nest() -> void:
	assert_true(au.set_auto_build(0, World.PENDULUM))
	Run.add_parts(&"chain", 4)
	Run.add_parts(&"rusty_spring", 2)
	au.tick(0.1)
	assert_false(Run.nest(0).has_trap(), "etap 6 zablokowany")
	_unlock(&"automation_build")
	au.tick(0.1)
	assert_true(Run.nest(0).has_trap())
	assert_signal_emitted_with_parameters(Events, "trap_built", [0, World.PENDULUM])
	assert_false(Hourglass.is_paused(), "auto-budowa bez okna i pauzy")


func test_constructor_rebuilds_broken_without_repair_stage() -> void:
	_unlock(&"automation_build")
	assert_true(W6.build(0, World.PENDULUM))
	assert_true(au.set_auto_build(0, World.PENDULUM))
	W6.break_trap(0)
	Run.add_parts(&"chain", 4)
	Run.add_parts(&"rusty_spring", 2)
	au.tick(0.1)
	assert_signal_emitted(Events, "trap_dismantled")
	assert_true(Run.nest(0).has_trap())
	assert_false(Run.nest(0).broken)


func test_player_build_sets_target_when_constructor_unlocked() -> void:
	_unlock(&"automation_build")
	assert_true(W6.build(0, World.PENDULUM))
	if not Events.trap_built.is_connected(au._on_trap_built):
		au._on_trap_built(0, World.PENDULUM)
	assert_eq(au.auto_build_target(0), World.PENDULUM)


func test_queue_admits_to_sin_match_first() -> void:
	Run.add_modifier(W6.SRC, &"start_nests", 1.0)
	Run.reset_life()
	Hourglass.start_life()
	assert_true(W6.build(0, World.PENDULUM))
	assert_true(W6.build(1, World.TRAPDOOR))
	VictimSystem.spawn_victim()
	var greed := Run.nest(1).trap().sin_bonus.id
	Run.queue[0]["sin"] = greed
	au.tick(0.1)
	assert_eq(Run.queue.size(), 1, "etap 7 zablokowany")
	_unlock(&"automation_queue")
	au.tick(0.1)
	assert_true(Run.queue.is_empty())
	assert_true(Run.nest(1).has_victim(), "SIN MATCH ma pierwszenstwo")
	assert_false(Run.nest(0).has_victim())


func test_auto_build_persists_in_meta_dict() -> void:
	assert_true(au.set_auto_build(2, World.SCALE))
	var d := Meta.to_dict()
	Meta.auto_build.clear()
	Meta.from_dict(JSON.parse_string(JSON.stringify(d)))
	assert_eq(Meta.auto_build.get(2, &""), World.SCALE)
