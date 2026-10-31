extends GutTest
# AC M9 #5: perk kupiony z menu (poza is_settled) – Blizny schodza, perk dziala w nastepnym zyciu.

const M5 := preload("res://tests/fixtures/m5_world.gd")
const M9 := preload("res://tests/fixtures/m9.gd")

var gf: Node


func before_each() -> void:
	gf = M9.flow(self)
	M5.reset()


func after_each() -> void:
	M5.restore()


func test_cannot_buy_during_life() -> void:
	Meta.scars = 100
	assert_true(LifeSystem.is_life_active())
	assert_false(LifeSystem.can_buy_perk(&"test_sand_1"))


func test_buy_in_menu_and_effect_next_life() -> void:
	var base := Run.stat(&"start_sand")
	Meta.scars = 100
	gf.quit_to_menu()
	assert_false(LifeSystem.is_settled(), "menu to nie Miedzy zyciami")
	assert_true(LifeSystem.can_buy_perk(&"test_sand_1"))
	assert_true(LifeSystem.buy_perk(&"test_sand_1"))
	assert_eq(Meta.scars, 95)
	assert_true(gf.continue_game())
	assert_true(Meta.owns_perk(&"test_sand_1"), "zakup zapisany")
	assert_almost_eq(Run.stat(&"start_sand"), base + 30.0, 0.001)
	assert_almost_eq(Hourglass.sand, base + 30.0, 0.001)
	assert_false(LifeSystem.can_buy_perk(&"test_nests_1"))


func test_revive_blocks_buying() -> void:
	Meta.scars = 100
	M5.drain_to_death()
	assert_true(LifeSystem.can_buy_perk(&"test_sand_1"))
	Hourglass.debug_add(10.0)
	assert_false(LifeSystem.can_buy_perk(&"test_sand_1"))
