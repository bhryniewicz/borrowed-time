extends GutTest
# AC M5 #2: kupiony perk zmienia Run.stat() po start_new_life; data/balance.tres niezmieniony.

const M5 := preload("res://tests/fixtures/m5_world.gd")
const BALANCE := "res://data/balance.tres"

var _md5 := ""


func before_each() -> void:
	_md5 = FileAccess.get_md5(BALANCE)
	M5.reset()
	watch_signals(Events)


func after_each() -> void:
	M5.restore()


func _die_with_scars(scars: int) -> void:
	assert_true(Hourglass.spend_sand(Hourglass.sand, &"test"))
	Meta.scars = scars


func test_perk_applies_from_next_life_and_balance_untouched() -> void:
	var base := Run.balance.start_sand
	_die_with_scars(100)
	assert_true(LifeSystem.buy_perk(&"test_sand_1"))
	assert_eq(Meta.scars, 95)
	assert_true(Meta.owns_perk(&"test_sand_1"))
	assert_signal_emitted_with_parameters(Events, "perk_bought", [&"test_sand_1"])
	assert_almost_eq(Run.stat(&"start_sand"), base, 0.0001, "w tym (skonczonym) zyciu bez zmian")
	LifeSystem.start_new_life()
	assert_almost_eq(Run.stat(&"start_sand"), base + 30.0, 0.0001)
	assert_almost_eq(Hourglass.sand, base + 30.0, 0.0001)
	assert_true(Run.modifier_sources().has(&"perk:test_sand_1"))
	assert_eq(FileAccess.get_md5(BALANCE), _md5, "balance.tres na dysku bez zmian")
	var fresh := ResourceLoader.load(BALANCE, "", ResourceLoader.CACHE_MODE_IGNORE) as Balance
	assert_almost_eq(fresh.start_sand, base, 0.0001)
	assert_almost_eq(Run.balance.start_sand, base, 0.0001, "baza w pamieci tez bez zmian")


func test_perk_does_not_stack_over_lives() -> void:
	var base := Run.balance.start_sand
	_die_with_scars(10)
	LifeSystem.buy_perk(&"test_sand_1")
	for i in 3:
		LifeSystem.start_new_life()
		assert_almost_eq(Run.stat(&"start_sand"), base + 30.0, 0.0001)
		M5.drain_to_death(20.0)


func test_card_modifiers_cleared_perks_kept_by_reset_life() -> void:
	_die_with_scars(10)
	LifeSystem.buy_perk(&"test_sand_1")
	LifeSystem.start_new_life()
	Run.add_modifier(&"card:x", &"start_sand", 100.0)
	Run.reset_life()
	assert_eq(Run.modifier_sources(), [&"perk:test_sand_1"])


func test_tier_requires_previous() -> void:
	_die_with_scars(100)
	assert_eq(LifeSystem.perk_state(&"test_sand_2"), LifeSystem.PerkState.LOCKED)
	assert_false(LifeSystem.buy_perk(&"test_sand_2"))
	assert_true(LifeSystem.buy_perk(&"test_sand_1"))
	assert_eq(LifeSystem.perk_state(&"test_sand_2"), LifeSystem.PerkState.AVAILABLE)
	assert_true(LifeSystem.buy_perk(&"test_sand_2"))
	assert_true(LifeSystem.buy_perk(&"test_sand_3"))
	LifeSystem.start_new_life()
	assert_almost_eq(Run.stat(&"sand_rate"), Run.balance.sand_rate * 0.9, 0.0001)
	assert_almost_eq(Run.stat(&"scar_mult"), Run.balance.scar_mult * 1.2, 0.0001)
	assert_almost_eq(Run.stat(&"start_sand"), Run.balance.start_sand + 45.0, 0.0001)


func test_not_enough_scars_and_double_buy() -> void:
	_die_with_scars(4)
	assert_eq(LifeSystem.perk_state(&"test_sand_1"), LifeSystem.PerkState.TOO_EXPENSIVE)
	assert_false(LifeSystem.buy_perk(&"test_sand_1"))
	assert_eq(Meta.scars, 4)
	Meta.scars = 5
	assert_true(LifeSystem.buy_perk(&"test_sand_1"))
	assert_eq(LifeSystem.perk_state(&"test_sand_1"), LifeSystem.PerkState.OWNED)
	assert_false(LifeSystem.buy_perk(&"test_sand_1"))
	assert_eq(Meta.scars, 0)


func test_cannot_buy_during_life() -> void:
	Meta.scars = 100
	assert_false(LifeSystem.is_settled())
	assert_eq(LifeSystem.perk_state(&"test_sand_1"), LifeSystem.PerkState.AVAILABLE)
	assert_false(LifeSystem.can_buy_perk(&"test_sand_1"))
	assert_false(LifeSystem.buy_perk(&"test_sand_1"))


func test_coming_soon_and_unknown() -> void:
	_die_with_scars(100)
	assert_eq(LifeSystem.perk_state(&"test_keys_1"), LifeSystem.PerkState.COMING_SOON)
	assert_false(LifeSystem.buy_perk(&"test_keys_1"))
	assert_eq(LifeSystem.perk_state(&"nope"), LifeSystem.PerkState.LOCKED)
	assert_false(LifeSystem.buy_perk(&"nope"))


func test_extra_nest_perk() -> void:
	_die_with_scars(10)
	LifeSystem.buy_perk(&"test_nests_1")
	LifeSystem.start_new_life()
	var unlocked := Run.nests.filter(func(n: NestState) -> bool: return n.unlocked).size()
	assert_eq(unlocked, int(Run.balance.start_nests) + 1)


func test_perk_grants_schematic() -> void:
	var p := M5.perk(&"test_grant", &"start_sand", 1.0)
	p.grants_schematics = [&"test_pendulum"]
	_die_with_scars(5)
	assert_true(LifeSystem.buy_perk(&"test_grant"))
	assert_true(Meta.has_schematic(&"test_pendulum"))


func test_missing_perk_def_is_skipped() -> void:
	Meta.add_perk(&"removed_perk")
	LifeSystem.start_new_life()
	assert_almost_eq(Run.stat(&"start_sand"), Run.balance.start_sand, 0.0001)
