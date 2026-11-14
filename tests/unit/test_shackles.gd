extends GutTest
# M9 §12: 18 Kajdan (fixture tests/fixtures/shackles – format dla data/shackles/) – efekt kazdego (po jednym testcie),
# Ostatnie nie do zerwania i nie do zapieczetowania, Zerwanie zdejmuje zrodlo shackle:<id>, typy periodic i
# once_per_life (effects_catalog implemented).

const LegacyBalance := preload("res://tests/fixtures/legacy_balance.gd")

const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Fx := preload("res://tests/fixtures/shackle_fixtures.gd")

var rec: Recorder = null
var ys: YearsSystem
var fx: EffectSystem


func before_each() -> void:
	LegacyBalance.apply()  # Z24/Z25/D227 neutralnie – test starej mechaniki
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Fx.install()
	GameAPI.start_life({"seed": 93})
	Run.tutorial.skip_all()
	Run.demon.clear()
	ys = Run.years_sys
	fx = Run.effects
	Hourglass.add_sand(DB.balance.s_to_ticks(3000.0), &"debug")


func after_each() -> void:
	if rec != null:
		rec.stop()
		rec = null
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _wear(id: StringName) -> void:
	ys._wear(YearsSystem.shackle(id))


func test_all_18_defs_valid() -> void:
	var defs := YearsSystem.all_shackles()
	assert_eq(defs.size(), 18)
	assert_eq(defs.filter(func(d: ShackleDef) -> bool: return d.is_final).size(), 6)
	for d in defs:
		assert_eq(d._validate().size(), 0, "%s: %s" % [d.id, d._validate()])
		for e in d.effects:
			assert_true(EffectSystem.is_implemented(StringName(str(e["type"]))), "%s: %s implemented" % [d.id, e["type"]])


func test_heavy_sand() -> void:
	_wear(&"heavy_sand")
	assert_almost_eq(fx.stat(&"sand_rate_mult"), float(DB.balance.get_value("shackles.heavy_sand.value", 0.0)), 0.0001)


func test_short_fuse() -> void:
	_wear(&"short_fuse")
	assert_almost_eq(fx.stat(&"alarm_threshold_s"), 60.0, 0.0001, "alarm od 60 s")
	assert_almost_eq(fx.stat(&"last_chance_sand_s"), 30.0, 0.0001, "Ostatnia Szansa 0:30")


func test_usury() -> void:
	var before := Run.counter.price(&"frenzy")
	_wear(&"usury")
	assert_almost_eq(fx.stat(&"price_mult_all"), 1.25, 0.0001)
	assert_gt(Run.counter.price(&"frenzy"), before, "ceny +25%")


func test_year_thief() -> void:
	_wear(&"year_thief")
	ys.add_years(10.0, &"test")
	ys.acc = -1000.0
	GameAPI.advance(DB.balance.s_to_ticks(120.0))
	assert_eq(Run.years, 8.0, "−2 lata co 2:00")
	assert_eq(float(ys.by_source.get("shackle:year_thief", 0.0)), -2.0)


## P-059 A: limit C3 ×0,5 (15 → 7,5 s/min).
func test_dry_veins() -> void:
	_wear(&"dry_veins")
	assert_almost_eq(Hourglass.kill_cap_s(), 7.5, 0.0001)
	assert_almost_eq(fx.stat(&"blood_mult_verdict"), 1.0, 0.0001, "Krew bez zmian")


func test_dull_blades() -> void:
	_wear(&"dull_blades")
	assert_almost_eq(fx.stat(&"machine_cycle_mult_verdict"), 1.3, 0.0001)


## P-059 A: Okup max 5% (ransom_cap ×0,34 – jeden zakup wchodzi, drugi nie).
func test_cold_choir() -> void:
	_wear(&"cold_choir")
	assert_almost_eq(fx.stat(&"choir_income_mult"), 1.0, 0.0001)
	Run.souls = 1000
	assert_true(bool(Run.counter.can_buy(&"ransom")["ok"]), "pierwszy Okup (5%) w limicie")
	Run.counter.add_ransom_level(&"test")
	assert_almost_eq(Run.counter.ransom_pct(), float(DB.balance.get_value("counter.ransom_step", 0.0)), 0.0001)
	assert_eq(Run.counter.can_buy(&"ransom")["why"], CounterSystem.WHY_LIMIT)


func test_forged_envelopes() -> void:
	_wear(&"forged_envelopes")
	assert_eq(int(fx.stat(&"extra_bad_per_envelope")), 1)


func test_crooked_die() -> void:
	_wear(&"crooked_die")
	assert_almost_eq(fx.stat(&"trial_loot_mult"), 1.15 * float(DB.balance.get_value("shackles.crooked_die.value", 0.0)),
		0.0001, "lup z Prob × crooked_die (P-059 A: 0,6)")


## P-059 A / Q-184: lata z czasu ×0,75.
func test_rusted_gears() -> void:
	_wear(&"rusted_gears")
	assert_almost_eq(fx.stat(&"years_time_mult"), 0.75, 0.0001)
	var y0 := Run.years
	GameAPI.advance(DB.balance.s_to_ticks(240.0))
	assert_almost_eq(Run.years - y0, 3.0, 1.0, "4:00 × 1/min × 0,75 = 3 lata (całe)")


## P-059 A: utrzymanie Kata ×2, Spowiednik bez zmian.
func test_deaf_executioner() -> void:
	_wear(&"deaf_executioner")
	var k := HelperSystem.def_of(&"executioner")
	var c := HelperSystem.def_of(&"confessor")
	assert_almost_eq(Run.helpers.upkeep_amount(k), 2.0 * k.num(&"upkeep_amount"), 0.0001)
	assert_almost_eq(Run.helpers.upkeep_amount(c), c.num(&"upkeep_amount"), 0.0001)


## P-059 A: utrzymanie Spowiednika ×2, Kat bez zmian.
func test_blind_confessor() -> void:
	_wear(&"blind_confessor")
	var k := HelperSystem.def_of(&"executioner")
	var c := HelperSystem.def_of(&"confessor")
	assert_almost_eq(Run.helpers.upkeep_amount(c), 2.0 * c.num(&"upkeep_amount"), 0.0001)
	assert_almost_eq(Run.helpers.upkeep_amount(k), k.num(&"upkeep_amount"), 0.0001)


func test_cracked_hourglass() -> void:
	_wear(&"cracked_hourglass")
	assert_almost_eq(fx.stat(&"sand_rate_mult"), 1.5, 0.0001)


func test_slaughterhouse_shut() -> void:
	_wear(&"slaughterhouse_shut")
	var def := DB.machine(&"sand_cage") as MachineDef
	assert_true(Run.resolve.verdict_closed(def, false), "Wyrok zamkniety")
	assert_false(Run.resolve.verdict_closed(def, true), "Proba-smierc bez zmian")


func test_slaughterhouse_verdict_gives_no_blood() -> void:
	_wear(&"slaughterhouse_shut")
	var m := Run.machines.build(&"sand_cage", true)
	assert_not_null(m, "Wyrok na posadzce")
	GameAPI.advance(DB.balance.s_to_ticks(13.0))
	var v: VictimSystem.VictimInst = Run.chute.waiting()[0]
	v.only = &""
	var pv := Run.resolve.preview(m, v)
	assert_eq(int(pv["blood"]), 0, "podglad = 0 Krwi (F9)")
	var blood := Run.blood
	GameAPI.decide({"id": "place_victim", "params": {"victim": v.id, "machine": m.id}})
	GameAPI.advance(DB.balance.s_to_ticks(30.0))
	assert_eq(Run.blood, blood, "Wyrok nie daje Krwi")


func test_deaf_sinners() -> void:
	_wear(&"deaf_sinners")
	assert_almost_eq(fx.stat(&"trial_survive_floor"), 0.4, 0.0001)
	var coil := DB.machine(&"clock_collar") as MachineDef
	var m := MachineSystem.MachineInst.new()
	m.def_id = coil.id
	m.family = coil.family
	fx.add_mod(&"trial_survive_add", &"add", 30.0, &"test")
	assert_almost_eq(Run.resolve.trial_chance(m, null), 0.4, 0.0001, "Proba max 40%")


func test_demon_folds() -> void:
	_wear(&"demon_folds")
	assert_true(fx.has_flag(&"envelopes_disabled"))
	assert_eq(Run.envelopes.can_buy(&"grey")["why"], EnvelopeSystem.WHY_DISABLED)


## Q-184 (P-059 A, P-065): Bunt = utrzymanie obu klas ×3, pomocnicy pracuja (bez helpers_disabled).
func test_mutiny() -> void:
	_wear(&"mutiny")
	assert_false(fx.has_flag(&"helpers_disabled"))
	var k := HelperSystem.def_of(&"executioner")
	var c := HelperSystem.def_of(&"confessor")
	var mu := float(DB.balance.get_value("shackles.mutiny.upkeep_mult", 0.0))
	assert_almost_eq(Run.helpers.upkeep_amount(k), mu * k.num(&"upkeep_amount"), 0.0001)
	assert_almost_eq(Run.helpers.upkeep_amount(c), mu * c.num(&"upkeep_amount"), 0.0001)
	# P-065: Bunt ×3 = max statu – Gluchy Kat razem z Buntem nic nie dokłada (clamp).
	_wear(&"deaf_executioner")
	assert_almost_eq(Run.effects.stat(&"helper_upkeep_mult_executioner"), 3.0, 0.0001, "max statu")
	assert_almost_eq(Run.helpers.upkeep_amount(k), 3.0 * k.num(&"upkeep_amount"), 0.0001)
	Run.helpers.hire(&"executioner", 0, &"blood", -1)
	var h: HelperSystem.HelperInst = Run.helpers.list[0]
	GameAPI.advance(DB.balance.s_to_ticks(5.0))
	assert_ne(h.reason, HelperSystem.REASON_MUTINY, "pracuje")


## Flaga helpers_disabled (nieuzywana w danych od Q-184 – zostaje jako dzwignia efektu): pomocnicy stoja.
func test_helpers_disabled_flag_still_works() -> void:
	fx.apply_effect({"type": "flag_set", "flag": "helpers_disabled"}, &"test:flag")
	Run.helpers.hire(&"executioner", 0, &"blood", -1)
	var h: HelperSystem.HelperInst = Run.helpers.list[0]
	var upkeep := h.upkeep_left_ticks
	GameAPI.advance(DB.balance.s_to_ticks(5.0))
	assert_eq(h.state, HelperSystem.WAITING)
	assert_eq(h.reason, HelperSystem.REASON_MUTINY)
	assert_eq(h.upkeep_left_ticks, upkeep, "utrzymanie stoi")


func test_dry_well() -> void:
	_wear(&"dry_well")
	assert_eq(Run.victims.marked_chance(), 0.0, "Naznaczeni nie wypadaja")


func test_final_not_breakable_not_sealable() -> void:
	_wear(&"cracked_hourglass")
	assert_eq(ys.can_break(&"cracked_hourglass")["why"], YearsSystem.WHY_IS_FINAL)
	assert_false(ys.break_shackle(&"cracked_hourglass", &"test"))
	assert_almost_eq(fx.stat(&"sand_rate_mult"), 1.5, 0.0001, "zostaje")
	# Pieczec nie dziala na Ostatnie: po zaliczeniu wszystkich etapow nie ma czego pieczetowac.
	for i in ys.stages_done.size():
		ys.stages_done[i] = true
	assert_eq(ys.can_seal()["why"], YearsSystem.WHY_NO_STAGE)
	assert_false(ys.pick_finals(1).has(&"cracked_hourglass"), "noszone Ostatnie nie wypadaja drugi raz")


func test_break_removes_source() -> void:
	rec = Recorder.new(["shackle_broken"])
	_wear(&"heavy_sand")
	assert_almost_eq(fx.stat(&"sand_rate_mult"), float(DB.balance.get_value("shackles.heavy_sand.value", 0.0)), 0.0001)
	assert_true(ys.break_shackle(&"heavy_sand", &"counter:break_shackle"))
	assert_almost_eq(fx.stat(&"sand_rate_mult"), 1.0, 0.0001)
	assert_false(ys.shackles.has(&"heavy_sand"))
	assert_eq(rec.count("shackle_broken"), 1)


func test_break_removes_periodic() -> void:
	_wear(&"year_thief")
	assert_eq(fx.periodics.size(), 1)
	ys.break_shackle(&"year_thief", &"test")
	assert_eq(fx.periodics.size(), 0, "remove_source zdejmuje periodic")


func test_once_per_life_hook() -> void:
	rec = Recorder.new(["effect_triggered"])
	assert_true(fx.apply_effect({"type": "once_per_life", "event": "key_gained", "uses": 2,
		"effect": {"type": "add_blood", "value": 5}}, &"perk:test"))
	for i in 4:
		Run.add_keys(1, &"test")
	assert_eq(Run.blood, 10, "2 uzycia na zycie")
	assert_eq(fx.hooks.size(), 0, "hook znika po ostatnim uzyciu")
