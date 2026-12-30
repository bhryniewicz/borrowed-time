# Pulapki (25.12.2026, TrapSystem): kazdy z 16 efektow, krysztaly, przydzial stworow, zycie stworow, snapshot.
extends GutTest

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const PLANS := [[{"kind": "wave", "count": 5}, {"kind": "horde", "count": 1}]]
const HP := 1000.0

var _rec: RefCounted = null


func before_each() -> void:
	Flow.start({"phase.creature.walk_s": 0}, PLANS)
	Flow.act(&"start_wave")
	Run.phase.spawn_left_ticks = DB.balance.s_to_ticks(9999.0)
	Run.phase.to_spawn = 1  # fala trwa, ale nic nowego nie spada
	_rec = Recorder.new([&"trap_hit", &"trap_effect", &"enemy_killed", &"machine_hit"])


func after_each() -> void:
	_rec.call("stop")
	Flow.stop()


# --- pomocnicze ------------------------------------------------------------------------------------------------

## Stawia pulapki w miejscach 0, 1, 2… (zamiast startowej).
func _build(ids: Array) -> Array:
	for m in Run.machines.instances.duplicate():
		Run.machines.dismantle(m.id, &"test")
	return ids.map(func(id: Variant) -> MachineSystem.MachineInst: return Run.machines.build(StringName(str(id)), true))


## Stwor na pierwszym wolnym pierscieniu.
func _creature(attack: float = 0.0, hp: float = HP) -> VictimSystem.VictimInst:
	var v := Run.victims.make_victim(&"medium", &"plain")
	v.attack = attack
	TrapSystem.set_hp(v, hp)
	Run.chute.land_victim(v)
	return v


func _def(m: MachineSystem.MachineInst) -> MachineDef:
	return DB.machine(m.def_id) as MachineDef


func _seconds(s: float) -> void:
	GameAPI.advance(DB.balance.s_to_ticks(s))


## Do pierwszego zadzialania pulapki wlacznie.
func _one_shot(m: MachineSystem.MachineInst) -> void:
	GameAPI.advance(TrapSystem.interval_ticks(m))


func _json(m: MachineSystem.MachineInst) -> Dictionary:
	for d: Dictionary in Run.snapshot()["machines"]:
		if int(d["id"]) == m.id:
			return d
	return {}


func _lost(v: VictimSystem.VictimInst) -> float:
	return v.hp_max - v.hp


# --- atak ------------------------------------------------------------------------------------------------------

func test_single_hits_one_creature_at_its_trap() -> void:
	var m: MachineSystem.MachineInst = _build(["horn_crusher"])[0]
	var a := _creature()
	var b := _creature()
	_one_shot(m)
	assert_almost_eq(_lost(a), _def(m).damage, 0.01)
	assert_eq(_lost(b), 0.0)
	var hit: Dictionary = _rec.call("of", "trap_hit")[0]
	assert_eq([hit["machine"], hit["def"], hit["victim"], hit["killed"]], [m.id, "horn_crusher", a.id, false])


func test_splash_hits_everyone_at_this_trap_only() -> void:
	var t := _build(["salt_pump", "relic_mill"])
	var v := [_creature(), _creature(), _creature(), _creature()]  # pierscienie 0, 2 przy pompie; 1, 3 przy mlynie
	_one_shot(t[0])
	assert_gt(_lost(v[0]), 0.0)
	assert_eq(_lost(v[0]), _lost(v[2]))
	assert_eq([_lost(v[1]), _lost(v[3])], [0.0, 0.0])


func test_chain_jumps_with_falloff() -> void:
	var m: MachineSystem.MachineInst = _build(["fear_condenser"])[0]
	var v := [_creature(), _creature(), _creature(), _creature()]
	_one_shot(m)
	var d := _def(m)
	assert_almost_eq(_lost(v[0]), d.damage, 0.01)
	assert_almost_eq(_lost(v[1]), d.damage * d.power, 0.01)
	assert_almost_eq(_lost(v[2]), d.damage * d.power * d.power, 0.01)
	assert_eq(_lost(v[3]), 0.0, "najwyzej targets celow")


func test_beam_burns_the_healthiest() -> void:
	var m: MachineSystem.MachineInst = _build(["sacred_light"])[0]
	var a := _creature()
	var big := _creature(0.0, HP * 5)
	_seconds(2.0)
	assert_almost_eq(_lost(big), _def(m).damage * 2.0 / _def(m).work_time_s, 0.01)
	assert_eq(_lost(a), 0.0)
	assert_eq(_json(m)["beam_target"], big.id)


func test_burn_all_reaches_the_whole_hall() -> void:
	var t := _build(["cleansing_furnace", "relic_mill"])
	var v := [_creature(), _creature(), _creature()]
	_one_shot(t[0])
	for x: VictimSystem.VictimInst in v:
		assert_gt(_lost(x), 0.0)


func test_execute_finishes_the_weak_for_souls() -> void:
	var m: MachineSystem.MachineInst = _build(["soul_separator"])[0]
	var healthy := _creature()
	var weak := _creature()
	var boss := _creature()
	boss.boss = &"mini"
	weak.hp = weak.hp_max * _def(m).power
	boss.hp = 1.0
	var souls := Run.souls
	_one_shot(m)
	assert_eq(Run.souls, souls, "Dusze czekaja na koniec fali")
	assert_eq(Run.phase.loot.totals(), {"souls": _def(m).souls})
	assert_eq(Run.chute.ring_of(weak.id), -1)
	assert_ne(Run.chute.ring_of(healthy.id), -1)
	assert_ne(Run.chute.ring_of(boss.id), -1, "bossa sie nie dobija")
	assert_eq(_rec.call("of", "enemy_killed")[0]["cause"], "execute")


# --- wzmocnienia -----------------------------------------------------------------------------------------------

func test_weaken_all_raises_damage_for_a_while() -> void:
	var bell: MachineSystem.MachineInst = _build(["exorcism_bell"])[0]
	var v := _creature()
	_one_shot(bell)
	assert_true(v.is_weak())
	assert_true(v.to_json()["weakened"])
	assert_almost_eq(TrapSystem.taken_mult(v), 1.0 + _def(bell).power, 0.001)
	_seconds(_def(bell).effect_s + 0.1)
	assert_eq(TrapSystem.taken_mult(v), 1.0)


func test_buff_neighbors_only_adjacent() -> void:
	var t := _build(["horn_crusher", "relic_mill", "horn_crusher", "horn_crusher"])
	var base := _def(t[0]).damage
	var up := 1.0 + _def(t[1]).power
	assert_almost_eq(Run.traps.hit_damage(t[0]), base * up, 0.01)
	assert_almost_eq(Run.traps.hit_damage(t[2]), base * up, 0.01)
	assert_almost_eq(Run.traps.hit_damage(t[3]), base, 0.01, "dwa miejsca dalej")


func test_stacking_buff_grows_to_cap_and_resets_on_floor() -> void:
	var t := _build(["horn_crusher", "sin_archive"])
	var v := _creature(0.0, 1.0)
	_one_shot(t[0])
	assert_eq(Run.chute.ring_of(v.id), -1)
	assert_almost_eq(Run.traps.stack_bonus, _def(t[1]).power, 0.0001)
	assert_almost_eq(Run.traps.hit_damage(t[0]), _def(t[0]).damage * (1.0 + _def(t[1]).power), 0.01)
	var cap := float(DB.balance.get_value("phase.traps.stack_cap"))
	for i in ceili(cap / _def(t[1]).power) + 5:
		Run.traps.hurt(_creature(0.0, 1.0), 5.0, t[0], &"single")
	assert_almost_eq(Run.traps.stack_bonus, cap, 0.0001)
	Run.traps.enter_floor()
	assert_eq(Run.traps.stack_bonus, 0.0)


# --- obrona ----------------------------------------------------------------------------------------------------

func test_shield_absorbs_part_of_hits() -> void:
	var t := _build(["horn_crusher", "sigil_projector", "relic_mill", "relic_mill"])
	assert_almost_eq(TrapSystem.shield(t[0]), _def(t[1]).power, 0.001)
	assert_eq(TrapSystem.shield(t[1]), 0.0, "siebie nie oslania")
	assert_eq(TrapSystem.shield(t[3]), 0.0)
	_creature(10.0)  # pierscien 0 -> pulapka 0
	_seconds(1.0)
	assert_almost_eq(t[0].hp_max - t[0].hp, 10.0 * (1.0 - _def(t[1]).power), 0.01)
	assert_true(_json(t[0])["shielded"])


func test_slow_weakens_attacks_and_walking() -> void:
	var clock: MachineSystem.MachineInst = _build(["penance_clock"])[0]
	var v := _creature(10.0)
	v.walk_left = 100.0
	_seconds(1.0)
	var pace := 1.0 - _def(clock).power
	assert_almost_eq(v.walk_left, 100.0 - DB.balance.s_to_ticks(1.0) * pace, 0.01)
	assert_eq(clock.hp, float(clock.hp_max), "w drodze nie bije")
	v.walk_left = 0.0
	_seconds(1.0)
	assert_almost_eq(clock.hp_max - clock.hp, 10.0 * pace, 0.01)
	assert_true(v.to_json()["slowed"])


func test_hold_stops_attack_and_exposes() -> void:
	var cage: MachineSystem.MachineInst = _build(["resonance_cage"])[0]
	cage.hp = HP
	var weak := _creature(1.0)
	var strong := _creature(20.0)
	_one_shot(cage)
	assert_true(strong.is_held())
	assert_false(weak.is_held())
	assert_eq(_json(cage)["held_victim"], strong.id)
	assert_eq(MachineHealth.attacks().map(func(a: Dictionary) -> int: return a["victim"]), [weak.id])
	assert_eq(TrapSystem.taken_mult(strong), float(DB.balance.get_value("phase.traps.held_damage_mult")))
	_seconds(_def(cage).effect_s + 0.1)
	assert_false(strong.is_held())


func test_hold_boss_is_shorter() -> void:
	var cage: MachineSystem.MachineInst = _build(["resonance_cage"])[0]
	cage.hp = HP
	var boss := _creature(20.0)
	boss.boss = &"mini"
	_one_shot(cage)
	var left := DB.balance.ticks_to_s(boss.held_until - Run.life_time_ticks)
	assert_almost_eq(left, _def(cage).effect_s * float(DB.balance.get_value("phase.traps.boss_hold_mult")), 0.06)


func test_taunt_pulls_creatures_from_neighbours() -> void:
	var t := _build(["horn_crusher", "mist_compressor", "horn_crusher", "horn_crusher"])
	for i in 4:
		_creature(5.0)
	var to := MachineHealth.attacks().map(func(a: Dictionary) -> int: return a["machine"])
	assert_eq(to, [t[1].id, t[1].id, t[1].id, t[3].id])
	assert_eq(t[1].hp_max, roundi(100 * _def(t[1]).hp_mult))


func test_repair_neighbors_heals_only_damaged() -> void:
	var t := _build(["horn_crusher", "ecto_still"])
	_creature()
	_one_shot(t[1])
	assert_eq(_rec.call("of", "trap_effect").filter(
		func(p: Dictionary) -> bool: return p["effect"] == "repair_neighbors").size(), 0)
	t[0].hp = 50.0
	_seconds(3.0)
	assert_almost_eq(t[0].hp, 50.0 + 3 * _def(t[1]).power, _def(t[1]).power + 0.01)
	t[0].hp = t[0].hp_max - 0.5
	_seconds(3.0)
	assert_eq(t[0].hp, float(t[0].hp_max))


func test_immune_blocks_damage_for_a_while() -> void:
	var t := _build(["horn_crusher", "seal_generator"])
	var v := _creature()
	_one_shot(t[1])
	assert_true(_json(t[0])["immune"])
	assert_false(_json(t[1])["immune"])
	v.attack = 10.0
	_seconds(1.0)
	assert_eq(t[0].hp, float(t[0].hp_max))
	_seconds(_def(t[1]).effect_s)
	assert_lt(t[0].hp, float(t[0].hp_max))


func test_share_damage_splits_equally() -> void:
	var t := _build(["horn_crusher", "curse_splitter", "horn_crusher"])
	_creature(30.0)  # pierscien 0 -> pulapka 0
	_seconds(1.0)
	for m: MachineSystem.MachineInst in t:
		assert_almost_eq(m.hp_max - m.hp, 10.0, 0.01)


# --- krysztaly -------------------------------------------------------------------------------------------------

func test_quartz_shortens_interval_and_strengthens_auras() -> void:
	var t := _build(["horn_crusher", "relic_mill"])
	var before := TrapSystem.interval_ticks(t[0])
	var power := TrapSystem.power(t[1])
	var rate := float(DB.balance.get_value("crystals.trap_quartz_rate"))
	t[0].crystal = &"quartz"
	t[1].crystal = &"quartz"
	assert_eq(TrapSystem.interval_ticks(t[0]), roundi(before * rate))
	assert_almost_eq(TrapSystem.power(t[1]), power / rate, 0.001)


func test_garnet_and_amethyst_raise_damage_or_effect() -> void:
	var t := _build(["horn_crusher", "exorcism_bell", "resonance_cage"])
	var garnet := 1.0 + float(DB.balance.get_value("crystals.trap_garnet_power"))
	var hold := TrapSystem.effect_ticks(t[2])
	for m: MachineSystem.MachineInst in t:
		m.crystal = &"garnet"
	assert_almost_eq(Run.traps.hit_damage(t[0]), _def(t[0]).damage * garnet, 0.01)
	assert_almost_eq(TrapSystem.power(t[1]), _def(t[1]).power * garnet, 0.001)
	assert_eq(TrapSystem.effect_ticks(t[2]), roundi(hold * garnet), "bez sily rosnie czas trwania")
	t[0].crystal = &"amethyst"
	assert_almost_eq(Run.traps.hit_damage(t[0]),
		_def(t[0]).damage * (1.0 + float(DB.balance.get_value("crystals.trap_amethyst_power"))), 0.01)


func test_onyx_can_strike_twice() -> void:
	var m: MachineSystem.MachineInst = _build(["horn_crusher"])[0]
	DB.balance.override("crystals.trap_onyx_double", 1.0)
	m.crystal = &"onyx"
	var v := _creature()
	_one_shot(m)
	assert_almost_eq(_lost(v), 2.0 * _def(m).damage, 0.01)


func test_opal_extends_reach() -> void:
	var t := _build(["horn_crusher", "horn_crusher", "relic_mill", "horn_crusher"])
	var a := _creature()
	var b := _creature()
	assert_eq(TrapSystem.neighbors(t[2]).size(), 2)
	t[2].crystal = &"opal"
	assert_eq(TrapSystem.neighbors(t[2]).size(), 3)
	t[0].crystal = &"opal"
	Run.traps.act(t[0])
	assert_gt(_lost(a), 0.0)
	assert_gt(_lost(b), 0.0, "drugi cel")


func test_every_crystal_does_something_in_every_trap() -> void:
	for d: MachineDef in DB.all(&"machines"):
		for c: CrystalDef in DB.all(&"crystals"):
			var m: MachineSystem.MachineInst = _build([d.id])[0]
			var before := _fingerprint(m)
			m.crystal = c.id
			assert_ne(_fingerprint(m), before, "%s w %s" % [c.id, d.id])


func _fingerprint(m: MachineSystem.MachineInst) -> Array:
	return [TrapSystem.interval_ticks(m), Run.traps.hit_damage(m), TrapSystem.power(m), TrapSystem.effect_ticks(m),
		TrapSystem.reach_add(m), m.crystal_value(&"trap_double_chance"), TrapSystem.crystal_power(m)]


# --- stwory, stan, snapshot -------------------------------------------------------------------------------------

func test_creature_hp_from_rank_and_depth() -> void:
	var v := Run.victims.make_victim(&"heavy", &"plain")
	Run.chute.land_victim(v)
	assert_eq(v.hp_max, roundi((DB.victim(&"heavy") as VictimDef).hp))
	Run.phase.depth = 3
	var deep := Run.victims.make_victim(&"heavy", &"plain")
	Run.chute.land_victim(deep)
	var mults: Array = DB.balance.get_value("phase.creature.depth_hp_mult")
	assert_eq(deep.hp_max, roundi((DB.victim(&"heavy") as VictimDef).hp * float(mults[2])))


func test_kill_frees_ring_and_counts() -> void:
	var m: MachineSystem.MachineInst = _build(["horn_crusher"])[0]
	var v := _creature(0.0, 5.0)
	var kills := Run.kills
	_one_shot(m)
	assert_eq(Run.kills, kills + 1)
	assert_eq(Run.life.victims_processed, 1)
	assert_true(Run.chute.waiting().is_empty())
	var e: Dictionary = _rec.call("of", "enemy_killed")[0]
	assert_eq([e["victim"], e["machine"], e["def"], e["cause"], e["ring"]], [v.id, m.id, "horn_crusher", "trap", 0])


func test_loaded_trap_waits_for_a_target() -> void:
	var m: MachineSystem.MachineInst = _build(["horn_crusher"])[0]
	_seconds(20.0)
	assert_eq(m.work_left_ticks, 0)
	var v := _creature()
	GameAPI.advance(1)
	assert_gt(_lost(v), 0.0)


func test_broken_and_stalled_traps_do_nothing() -> void:
	var t := _build(["horn_crusher", "relic_mill", "relic_mill"])
	assert_gt(Run.traps.bonus(t[0]), 0.0)
	Run.machines.break_down(t[1])
	assert_eq(Run.traps.bonus(t[0]), 0.0)
	Run.machines.restore(t[1])
	t[1].stall_until_tick = Run.life_time_ticks + 100
	assert_eq(Run.traps.bonus(t[0]), 0.0)


func test_traps_never_take_victims() -> void:
	_build(["horn_crusher"])
	_creature()
	assert_true(Flow.action(&"place_victim").is_empty())


func test_trap_works_only_in_battle() -> void:
	var m := Run.machines.instances[0]
	GameAPI.advance(1)
	assert_eq(m.state, MachineSystem.ACTIVE)
	Run.phase.to_spawn = 0
	GameAPI.advance(2)
	assert_eq(Run.phase.phase, PhaseSystem.CLEARED, "po fali oprozniona sala")
	assert_eq(m.state, MachineSystem.IDLE)


func test_snapshot_fields() -> void:
	var m: MachineSystem.MachineInst = _build(["fear_condenser"])[0]
	_creature()
	var j := _json(m)
	for k: String in ["id", "def", "family", "tier", "hp", "hp_max", "broken", "progress", "role", "effect", "interval_s",
			"damage", "dps", "power", "effect_s", "targets", "reach", "bonus_pct", "stacks_pct", "neighbors", "working",
			"shield_pct", "shielded", "immune", "immune_left_s", "fx_victims", "beam_target", "held_victim"]:
		assert_has(j, k)
	assert_eq([j["family"], j["role"], j["effect"]], ["tesla", "attack", "chain"])
	var ring: Dictionary = Run.snapshot()["chute"]["rings"][0]
	for k: String in ["hp", "hp_max", "walking", "slowed", "weakened", "held", "marked"]:
		assert_has(ring, k)


func test_sixteen_traps_four_per_family() -> void:
	var effects := {}
	var families := {}
	for d: MachineDef in DB.all(&"machines"):
		effects[d.effect] = true
		families[d.family] = int(families.get(d.family, 0)) + 1
	assert_eq(effects.size(), MachineDef.EFFECTS.size())
	assert_eq(families, {&"mech": 4, &"tesla": 4, &"ecto": 4, &"seal": 4})
