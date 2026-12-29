extends GutTest
# Zaklecia do odblokowania (battle_reels.unlock): Wyscig szczurow (hall_brawl.gd), Wspolna wina (shared_blame.gd),
# Burza mozgow (field.precharge), Bomba zegarowa (hall_bomb.gd) – wlacznik, dzialanie, pauza, koniec fali, zapis.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const AbilityFlow := preload("res://tests/fixtures/ability_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const POOL: Array[String] = ["rat_race", "shared_blame", "brainstorm", "time_bomb"]
const RAT := "rat_race"
const BLAME := "shared_blame"
const STORM := "brainstorm"
const BOMB := "time_bomb"
const HallBomb := preload("res://scripts/systems/hall_bomb.gd")
const RoomLayout := preload("res://scripts/systems/room_layout.gd")
const PATHS := {"phase.paths.enabled": true}
const HP := 100000.0
const PLANS := [[{"kind": "horde", "count": 30}], [{"kind": "horde", "count": 1}]]

var rec: RefCounted = null


func before_each() -> void:
	rec = Recorder.new(["spell_cast", "trap_hit", "enemy_killed", "machine_hit", "hall_brawl_started", "hall_brawl_hit",
		"hall_brawl_ended", "shared_blame_started", "shared_blame_paid", "shared_blame_ended", "trap_abilities_charged",
		"hall_bomb_placed", "hall_bomb_ticked", "hall_bomb_exploded", "hall_bomb_removed"])


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


## Horda z bossem i co najmniej trzema twardymi zwyklymi.
func _horde(overrides: Dictionary = {}) -> void:
	Flow.start({"phase.boss.mini_hp": int(HP)}.merged(overrides, true), PLANS)
	assert_true(Flow.until(PhaseSystem.HORDE))
	while _crowd().size() < 3 or _boss() == null:
		GameAPI.advance(1)
	Run.phase.spawn_left_ticks = DB.balance.s_to_ticks(9999.0)
	for v in _crowd():
		TrapSystem.set_hp(v, HP)
	for m in Run.machines.instances:
		m.work_left_ticks = TrapSystem.interval_ticks(m)  # swiezo po uderzeniu
		m.work_total_ticks = m.work_left_ticks
	rec.call(&"clear")


func _crowd() -> Array:
	return Run.chute.waiting().filter(func(v: VictimSystem.VictimInst) -> bool: return v.boss == &"" and v.dist >= 0.0)


func _boss() -> VictimSystem.VictimInst:
	return Run.chute.victim_at_ring(Run.phase.boss_id)


func _num(id: String, key: String) -> float:
	return float(DB.balance.get_value("battle_reels.spells.%s.effect.%s" % [id, key]))


func _ticks(id: String, key: String) -> int:
	return DB.balance.s_to_ticks(_num(id, key))


func _dealt(id: String, victim: int) -> int:
	var out := 0
	for p: Dictionary in rec.call(&"of", "trap_hit"):
		if str(p["effect"]) == "spell:" + id and int(p["victim"]) == victim:
			out += int(p["damage"])
	return out


func _last(event: String) -> Dictionary:
	return rec.call(&"of", event).back()


# --- pula --------------------------------------------------------------------------------------------------------

func test_pool_is_locked_by_default() -> void:
	assert_eq(DB.balance.get_value("battle_reels.unlock.pool"), POOL)
	assert_eq(DB.balance.get_value("battle_reels.unlock.active"), [])
	assert_eq(BattleReelSystem.validate(), [] as Array[String])
	for id in POOL:
		assert_true(BattleReelSystem.is_locked(id))
		assert_false(BattleReelSystem.meter_ids().has(id), id)
		assert_false(BattleReelSystem.symbol_ids().has(id), id)
	_horde({"battle_reels.fuel": "currency"})
	Run.blood = 100000
	for i in 60:
		assert_true(Flow.act(&"battle_pull"))
		for id in POOL:
			assert_false(Run.battle.grid.has(id), id)


func test_active_spell_falls_and_casts_itself() -> void:
	for id in POOL:
		_horde({"battle_reels.unlock.active": [id], "battle_reels.slots.open": 8,
			"battle_reels.symbols": [{"id": id, "weight": 1, "spell": id}]})
		Run.blood = 1000
		assert_eq(BattleReelSystem.meter_ids(), [id] as Array[String])
		assert_true(Flow.act(&"battle_pull"))
		assert_eq(str(_last("spell_cast")["id"]), id)
		assert_true(bool(_last("spell_cast")["applied"]) or id == STORM, id)
		Flow.stop()


func test_unlocked_spell_needs_a_free_slot() -> void:
	DB.balance.override("battle_reels.unlock.active", [RAT])
	assert_eq(BattleReelSystem.validate().size(), 1, "siedem slotow zajetych")
	DB.balance.override("battle_reels.slots.open", 8)
	assert_eq(BattleReelSystem.validate(), [] as Array[String])
	DB.balance.override("battle_reels.unlock", {"pool": ["nope"], "active": [RAT]})
	assert_eq(BattleReelSystem.validate().size(), 3, "zla pula, wlaczone spoza puli, za malo slotow")


func test_texts_icons_and_numbers() -> void:
	var was := TranslationServer.get_locale()
	for id in POOL:
		for lang: String in ["pl", "en"]:
			TranslationServer.set_locale(lang)
			var key := "UI_SPELL_%s_NAME" % id.to_upper()
			assert_ne(tr(key), key)
			var d := BattleReelSystem.spell_desc(id)
			assert_false(d.contains("{") or d.contains("UI_SPELL"), d)
		assert_true(UiAssets.has(StringName(BattleReelSystem.spell_icon(id))), id)
	TranslationServer.set_locale(was)
	assert_string_contains(BattleReelSystem.spell_desc(BLAME), "%d%%" % roundi(_num(BLAME, "value") * 100.0))


# --- Wyscig szczurow ---------------------------------------------------------------------------------------------

func test_rat_race_creatures_beat_each_other_and_stand() -> void:
	_horde()
	var list := _crowd()
	var at := list.map(func(v: VictimSystem.VictimInst) -> float: return v.dist)
	Run.battle._cast(RAT, 1)
	assert_true(bool(_last("spell_cast")["applied"]))
	assert_almost_eq(float(_last("spell_cast")["duration_s"]), _num(RAT, "duration_s"), 0.001)
	assert_eq(Run.battle.to_json()["active"], [{"id": RAT, "left_s": _num(RAT, "duration_s")}])
	var ids := list.map(func(v: VictimSystem.VictimInst) -> int: return v.id)
	GameAPI.advance(_ticks(RAT, "duration_s"))
	assert_eq(list.map(func(v: VictimSystem.VictimInst) -> float: return v.dist), at, "nikt nie idzie")
	assert_eq(_dealt(RAT, Run.phase.boss_id), 0, "boss sie nie miesza")
	var rounds: Array = rec.call(&"of", "hall_brawl_hit")
	assert_eq(rounds.size(), roundi(_num(RAT, "duration_s") / _num(RAT, "every_s")))
	assert_eq((rounds[0]["pairs"] as Array).size(), list.size(), "kazdy bije raz")
	for p: Array in rounds[0]["pairs"]:
		assert_ne(p[0], p[1])
	var sum := 0
	for id: int in ids:
		sum += _dealt(RAT, id)
	assert_almost_eq(sum, roundi(_num(RAT, "value") * TrapSystem.depth_mult()) * rounds.size() * list.size(), 1)
	assert_eq(_last("hall_brawl_ended"), {"reason": "expired", "source": "spell:" + RAT})
	assert_false(Run.battle.brawl.holds(list[0]))


func test_rat_race_leaves_machines_alone() -> void:
	_horde()
	for v in _crowd():
		v.walk_left = 0.0
		v.attack = 1.0
	Run.battle._cast(RAT, 1)
	var busy := _crowd().map(func(v: VictimSystem.VictimInst) -> int: return v.id)
	for a in MachineHealth.attacks():
		assert_false(busy.has(a["victim"]))


func test_rat_race_with_nobody_or_one() -> void:
	_horde()
	var alone: VictimSystem.VictimInst = _crowd()[0]
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		if v.boss == &"" and v != alone:
			Run.chute.take(v.id)
	Run.battle._cast(RAT, 1)
	assert_true(bool(_last("spell_cast")["applied"]))
	Run.battle.brawl._beat()
	assert_eq(rec.call(&"count", "hall_brawl_hit"), 0, "sam jeden tylko stoi")
	Run.battle.brawl.stop()
	for v in _crowd():
		Run.chute.take(v.id)
	Run.battle._cast(RAT, 1)
	assert_false(bool(_last("spell_cast")["applied"]))


func test_rat_race_kills_as_a_spell() -> void:
	_horde()
	for v in _crowd():
		v.hp = 1.0
	Run.battle._cast(RAT, 1)
	GameAPI.advance(_ticks(RAT, "every_s"))
	assert_gt(rec.call(&"count", "enemy_killed"), 1, "ciosy padaja naraz")
	assert_eq(str(_last("enemy_killed")["cause"]), "spell")


# --- Wspolna wina ------------------------------------------------------------------------------------------------

func test_blame_splits_trap_damage_evenly() -> void:
	_horde()
	var list := _crowd()
	Run.battle._cast(BLAME, 1)
	Run.traps.hurt(list[0], 400.0, Run.machines.instances[0], &"single")
	var lost := int(_last("trap_hit")["damage"])
	assert_eq(_dealt(BLAME, list[1].id), 0, "nic od razu")
	GameAPI.advance(_ticks(BLAME, "every_s"))
	var others := list.slice(1) + [_boss()]
	for v: VictimSystem.VictimInst in others:
		assert_almost_eq(_dealt(BLAME, v.id), roundi(lost * _num(BLAME, "value") / others.size()), 1)
	assert_eq(_dealt(BLAME, list[0].id), 0, "winny juz zaplacil")
	assert_eq((_last("shared_blame_paid")["victims"] as Array).size(), others.size())
	GameAPI.advance(_ticks(BLAME, "every_s"))
	assert_eq(rec.call(&"count", "shared_blame_paid"), 1, "rozlozone obrazenia dalej sie nie dziela")


func test_blame_ignores_spells_and_ends() -> void:
	_horde()
	var list := _crowd()
	Run.battle._cast(BLAME, 1)
	Run.traps.hurt(list[0], 400.0, null, &"spell:bolt")
	assert_eq(Run.battle.blame.owed, {})
	GameAPI.advance(_ticks(BLAME, "duration_s"))
	assert_eq(_last("shared_blame_ended"), {"reason": "expired", "source": "spell:" + BLAME})
	Run.traps.hurt(list[0], 400.0, Run.machines.instances[0], &"single")
	assert_eq(Run.battle.blame.owed, {}, "po czasie juz nic")


func test_blame_spares_the_boss_last_point() -> void:
	_horde()
	Run.battle._cast(BLAME, 1)
	_boss().hp = 5.0
	Run.traps.hurt(_crowd()[0], 5000.0, Run.machines.instances[0], &"single")
	GameAPI.advance(_ticks(BLAME, "every_s"))
	assert_eq(_boss().hp, 1.0)


# --- wspolne -----------------------------------------------------------------------------------------------------

func test_timed_spells_extend_pause_and_end_with_the_fight() -> void:
	for id: String in [RAT, BLAME]:
		_horde()
		var hall: RefCounted = Run.battle.brawl if id == RAT else Run.battle.blame
		var full := _ticks(id, "duration_s")
		Run.battle._cast(id, 3)
		assert_eq(hall.left_ticks, full * 3, "mocniejszy rzut trwa dluzej")
		Run.battle._cast(id, 1)
		assert_eq(hall.left_ticks, full * 3)
		Hourglass.push_pause(&"debug")
		GameAPI.advance(full)
		assert_eq(hall.left_ticks, full * 3)
		Hourglass.pop_pause(&"debug")
		Flow.act(PhaseSystem.ACTION_DEBUG_SKIP)
		GameAPI.advance(1)
		assert_false(BattleReelSystem.active())
		assert_false(hall.active(), id)
		assert_eq(str(_last("hall_brawl_ended" if id == RAT else "shared_blame_ended")["reason"]), "wave_end")
		Flow.stop()


func test_save_in_the_middle() -> void:
	_horde()
	Run.battle._cast(RAT, 1)
	Run.battle._cast(BLAME, 1)
	Run.battle._cast(BOMB, 1)
	Run.traps.hurt(_crowd()[0], 400.0, Run.machines.instances[0], &"single")
	GameAPI.advance(7)
	var d: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	var before := JSON.stringify(Run.snapshot())
	GameAPI.advance(200)
	var straight := JSON.stringify(Run.snapshot())
	assert_true(bool(GameAPI.resume_from_save(d)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	GameAPI.advance(200)
	assert_eq(JSON.stringify(Run.snapshot()), straight)


func test_bad_data_is_reported() -> void:
	DB.balance.override("battle_reels.spells.rat_race.effect.value", 0)
	DB.balance.override("battle_reels.spells.shared_blame.effect.duration_s", 0)
	DB.balance.override("battle_reels.spells.brainstorm.effect.value", 2)
	DB.balance.override("battle_reels.spells.time_bomb.effect.outside", 2)
	assert_eq(BattleReelSystem.validate().size(), 8, "kazdy efekt sprawdzany w obu trybach deszczu")


# --- Burza mozgow ------------------------------------------------------------------------------------------------

func test_brainstorm_charges_counters_and_timers() -> void:
	for trap: String in ["horn_crusher", "exorcism_bell"]:
		AbilityFlow.start(trap)
		var m: MachineSystem.MachineInst = AbilityFlow.build([trap])[0]
		GameAPI.advance(1)
		var a := AbilityFlow.ability(m)
		a.progress = 0.0
		assert_true(Run.traps.field.precharge(_num(STORM, "value"), &"spell:brainstorm"))
		assert_almost_eq(a.progress, a.need() * _num(STORM, "value"), 0.001)
		assert_eq(_last("trap_abilities_charged"),
			{"machines": [m.id], "part": _num(STORM, "value"), "source": "spell:brainstorm"})
		Run.traps.field.precharge(1.0, &"spell:brainstorm")
		assert_eq(a.progress, a.need(), "najwyzej do pelna")
		assert_false(Run.traps.field.precharge(1.0, &"spell:brainstorm"), "pelna nic nie zyskuje")
		AbilityFlow.stop()


func test_brainstorm_shortens_cooldown() -> void:
	AbilityFlow.start("salt_pump")
	var m: MachineSystem.MachineInst = AbilityFlow.build(["salt_pump"])[0]
	GameAPI.advance(1)
	var a := AbilityFlow.ability(m)
	assert_false(Run.traps.field.precharge(0.5, &"spell:brainstorm"), "wyzwalacz bez licznika i bez przerwy")
	a.cooldown_until = Run.life_time_ticks + 100
	assert_true(Run.traps.field.precharge(0.5, &"spell:brainstorm"))
	assert_eq(a.cooldown_until, Run.life_time_ticks + 50)


func test_brainstorm_without_abilities() -> void:
	_horde()
	Run.battle._cast(STORM, 1)
	assert_false(bool(_last("spell_cast")["applied"]), "umiejetnosci wylaczone w tym tescie")


# --- Bomba zegarowa ----------------------------------------------------------------------------------------------

func test_bomb_ticks_then_hits_near_and_far() -> void:
	_horde(PATHS)
	Run.battle._cast(BOMB, 1)
	assert_true(bool(_last("spell_cast")["applied"]))
	assert_almost_eq(float(_last("spell_cast")["duration_s"]), _num(BOMB, "fuse_s"), 0.001)
	var placed := _last("hall_bomb_placed")
	assert_eq(float(placed["damage"]), _num(BOMB, "value"))
	assert_eq(Run.battle.to_json()["active"], [{"id": BOMB, "left_s": _num(BOMB, "fuse_s")}])
	assert_eq(int(Run.snapshot()["battle_reels"]["bomb"]["bombs"][0]["id"]), int(placed["id"]))
	GameAPI.advance(_ticks(BOMB, "fuse_s") - 1)
	assert_eq(rec.call(&"of", "hall_bomb_ticked").map(func(p: Dictionary) -> float: return float(p["left_s"])),
		[2.0, 1.0])
	assert_eq(rec.call(&"count", "hall_bomb_exploded"), 0)
	for v in _crowd():
		assert_eq(_dealt(BOMB, v.id), 0, "tyka, jeszcze nie rani")
	# jeden tuz przy bombie, jeden daleko
	var list := _crowd()
	var at := Vector2(float(placed["x"]), float(placed["y"]))
	_put(list[0], at, true)
	_put(list[1], at, false)
	GameAPI.advance(1)
	var boom := _last("hall_bomb_exploded")
	assert_has(boom["victims"], list[0].id)
	assert_has(boom["outside"], list[1].id)
	var full := _num(BOMB, "value") * TrapSystem.depth_mult()
	assert_almost_eq(_dealt(BOMB, list[0].id), roundi(full), 1)
	assert_almost_eq(_dealt(BOMB, list[1].id), roundi(full * _num(BOMB, "outside")), 1)
	assert_false(Run.battle.bomb.active())
	assert_eq(int(Run.journal.spells[BOMB]["damage"]), _sum_dealt(), "Dziennik liczy to samo")
	assert_gt(_sum_dealt(), 0)


## Najblizsze albo najdalsze od `at` miejsce na drodze stwora.
func _put(v: VictimSystem.VictimInst, at: Vector2, near: bool) -> void:
	var best := 0.0
	var best_px := INF if near else -1.0
	for i in 200:
		var dist := RoomLayout.entry_len(v.path_id) + RoomLayout.loop_len() * i / 200.0
		var px := RoomLayout.point_at(v.path_id, dist).distance_to(at)
		if (px < best_px) == near and px != best_px:
			best = dist
			best_px = px
	v.dist = best


func _sum_dealt() -> int:
	var out := 0
	for p: Dictionary in rec.call(&"of", "trap_hit"):
		if str(p["effect"]) == "spell:" + BOMB:
			out += int(p["damage"])
	return out


func test_bomb_lands_where_the_crowd_will_be() -> void:
	_horde(PATHS)
	Run.battle._cast(BOMB, 1)
	GameAPI.advance(_ticks(BOMB, "fuse_s"))
	assert_gt((_last("hall_bomb_exploded")["victims"] as Array).size(), 0, "idacy tlum wchodzi w zasieg")


func test_bomb_only_in_range_when_outside_is_zero() -> void:
	_horde({"battle_reels.spells.time_bomb.effect.outside": 0,
		"battle_reels.spells.time_bomb.effect.radius_px": 1}.merged(PATHS))
	Run.battle._cast(BOMB, 1)
	GameAPI.advance(_ticks(BOMB, "fuse_s") - 1)
	var b := _last("hall_bomb_placed")
	for v in Run.chute.waiting():
		_put(v, Vector2(float(b["x"]), float(b["y"])), false)
	GameAPI.advance(1)
	assert_eq(_last("hall_bomb_exploded")["victims"], [])
	assert_eq(_last("hall_bomb_exploded")["outside"], [])
	assert_eq(_sum_dealt(), 0)


func test_bomb_spares_the_boss_and_kills_as_a_spell() -> void:
	_horde()
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		v.hp = 2.0
	var n := _crowd().size()
	Run.battle._cast(BOMB, 1)
	Run.battle.bomb.bombs[0]["left"] = 1
	GameAPI.advance(1)
	assert_eq(_boss().hp, 1.0)
	assert_eq(rec.call(&"count", "enemy_killed"), n)
	assert_eq(str(_last("enemy_killed")["cause"]), "spell")


func test_bombs_stack_pause_and_vanish_with_the_fight() -> void:
	_horde()
	Run.battle._cast(BOMB, 2)
	assert_eq(Run.battle.bomb.bombs.size(), 2, "dwa razy mocniej = dwie bomby")
	Hourglass.push_pause(&"debug")
	GameAPI.advance(_ticks(BOMB, "fuse_s") * 2)
	assert_eq(Run.battle.bomb.left_of(&"spell:time_bomb"), _ticks(BOMB, "fuse_s"))
	Hourglass.pop_pause(&"debug")
	Flow.act(PhaseSystem.ACTION_DEBUG_SKIP)
	GameAPI.advance(1)
	assert_false(BattleReelSystem.active())
	assert_false(Run.battle.bomb.active())
	assert_eq(str(_last("hall_bomb_removed")["reason"]), HallBomb.END_WAVE)
	assert_eq(rec.call(&"count", "hall_bomb_removed"), 2)
	assert_eq(rec.call(&"count", "hall_bomb_exploded"), 0)


func test_bomb_needs_somebody() -> void:
	_horde()
	for v: VictimSystem.VictimInst in Run.chute.waiting():
		v.dist = -1.0
	Run.battle._cast(BOMB, 1)
	assert_false(bool(_last("spell_cast")["applied"]))


func test_bomb_without_paths_hits_everyone_fully() -> void:
	_horde()  # phase_flow gra bez drog
	Run.battle._cast(BOMB, 1)
	GameAPI.advance(_ticks(BOMB, "fuse_s"))
	assert_eq(_last("hall_bomb_exploded")["outside"], [])
	assert_gt((_last("hall_bomb_exploded")["victims"] as Array).size(), 0)
