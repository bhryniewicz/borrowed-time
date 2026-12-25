extends GutTest
# Typy efektow na czas i na ladunki (EffectSystem.M8_TYPES, effects_catalog.json → implemented): ladunki
# (charges/on/where), set, zegary, delayed, postoj Maszyn, przyzwania, przetasowanie, rozbiorka.
# Do 22.12.2026 uzywaly ich Karty Losu (usuniete) – typy zostaja w silniku jako klocki dla perkow.

const Calm := preload("res://tests/fixtures/calm.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const SRC: StringName = &"test:fx"

var rec: Recorder = null


func before_each() -> void:
	Calm.apply()
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 5})
	Hourglass.add_sand(DB.balance.s_to_ticks(600.0), &"debug")


func after_each() -> void:
	if rec != null:
		rec.stop()
		rec = null
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _fx(effect: Dictionary) -> bool:
	return Run.effects.apply_effect(effect, SRC)


func _build(id: StringName) -> MachineSystem.MachineInst:
	Run.slots_total = 15
	Run.schematics.grant(id, SchematicSystem.SOURCE_DEBUG)
	return Run.machines.build(id, true)


func test_all_types_implemented() -> void:
	for t: StringName in EffectSystem.M8_TYPES:
		assert_true(EffectSystem.is_implemented(t), "%s implemented" % t)
	for t2: String in ["free_envelope", "shield_bad_card"]:
		assert_false(EffectSystem.is_implemented(StringName(t2)), "%s usuniety z Kopertami" % t2)


func test_sand_rate_timed_and_stopped_sand() -> void:
	assert_true(_fx({"type": "sand_rate_mult_timed", "value": 2, "duration_s": 15}))
	assert_almost_eq(Run.effects.stat(&"sand_rate_mult"), 2.0, 0.001)
	assert_true(_fx({"type": "stop_sand_timed", "duration_s": 45}))
	assert_false(Hourglass.is_paused(), "to nie pauza")
	var s0 := Run.sand_ticks
	GameAPI.advance(20)
	assert_eq(Run.sand_ticks, s0, "zatrzymana Klepsydra + szybszy piasek = 0")


func test_stall_random_active_machine() -> void:
	rec = Recorder.new(["machine_stalled"])
	var stall := {"type": "machine_stall_timed", "target": "random_active", "duration_s": 20}
	assert_false(_fx(stall), "bez pracujacej – nic")
	var m := Run.machines.instances[0]
	m.state = MachineSystem.ACTIVE
	assert_true(_fx(stall))
	assert_eq(int(rec.of("machine_stalled")[0]["machine"]), m.id)
	assert_true(Run.machines.is_stalled(m), "stoi")
	GameAPI.advance(DB.balance.s_to_ticks(21.0))
	assert_false(Run.machines.is_stalled(m), "po 0:20 rusza")


func test_stall_family() -> void:
	_fx({"type": "machine_stall_timed", "target": "tesla", "duration_s": 45})
	assert_almost_eq(float(Run.machines.family_stall_until[&"tesla"]), float(DB.balance.s_to_ticks(45.0)), 2.0)


func test_delayed_effect_and_pause() -> void:
	var s0 := Run.sand_ticks
	_fx({"type": "delayed", "delay_s": 2, "effect": {"type": "add_sand_instant", "value": 60}})
	Hourglass.push_pause(&"debug")
	GameAPI.advance(DB.balance.s_to_ticks(5.0))
	assert_eq(Run.effects.timers.size(), 1, "w pauzie licznik stoi")
	Hourglass.pop_pause(&"debug")
	GameAPI.advance(DB.balance.s_to_ticks(2.0) + 1)
	assert_gt(Run.sand_ticks, s0, "efekt po czasie")


func test_brittle_next_crystal() -> void:
	_fx({"type": "stat_mod", "stat": "crystal_brittle", "op": "add", "value": 1, "charges": 1, "on": "crystal_insert"})
	var m := _build(&"exorcism_bell")
	Run.add_crystal(&"quartz", 2, &"test")
	assert_true(bool(Run.machines.insert_crystal(m.id, &"quartz").get("brittle", false)), "peka")
	assert_eq(m.crystal, &"")
	Run.machines.insert_crystal(m.id, &"quartz")
	assert_eq(m.crystal, &"quartz", "nastepny juz nie")


func test_dismantle_weakest() -> void:
	rec = Recorder.new(["machine_dismantled"])
	var fx := {"type": "dismantle_weakest", "min_tier": 2}
	assert_false(_fx(fx), "bez tier II+ – nic")
	var m := _build(&"exorcism_bell")
	var scrap := Run.scrap
	assert_true(_fx(fx))
	assert_eq(Run.machines.get_inst(m.id), null, "rozebrana")
	assert_eq(Run.scrap, scrap, "zero zwrotu")
	assert_eq(rec.of("machine_dismantled").back()["cause"], "curse")


func test_timed_price_mult() -> void:
	_fx({"type": "timed_stat_mod", "stat": "price_mult_all", "op": "mult", "value": 1.25, "duration_s": 60})
	assert_almost_eq(Run.effects.stat(&"price_mult_all"), 1.25, 0.001)
	GameAPI.advance(DB.balance.s_to_ticks(61.0))
	assert_eq(Run.effects.stat(&"price_mult_all"), 1.0, "1:00")


func test_summon_next_victim() -> void:
	_fx({"type": "summon_next_victim", "weight": "heavy", "value_mult": 1.5})
	Calm.land(2)
	var found := Run.chute.rings.filter(func(v: VictimSystem.VictimInst) -> bool: return v != null and v.summoned)
	assert_eq(found.size(), 1)
	assert_eq((found[0] as VictimSystem.VictimInst).weight_id, &"heavy")


func test_shuffle_rings_new_wave() -> void:
	Calm.land(2)
	var before := Run.chute.waiting().map(func(v: VictimSystem.VictimInst) -> int: return v.id)
	_fx({"type": "shuffle_rings"})
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		assert_false(before.has(v.id), "na pierscieniach nowa fala")
	assert_eq(Run.chute.waiting().size(), Run.chute.rings.size())


func test_same_source_refreshes() -> void:
	var fx := {"type": "machine_speed_timed", "value": 0.8, "duration_s": 30}
	_fx(fx)
	GameAPI.advance(DB.balance.s_to_ticks(10.0))
	_fx(fx)
	assert_almost_eq(Run.effects.stat(&"machine_cycle_mult"), 0.8, 0.001, "odswieza, nie sumuje (E6)")
