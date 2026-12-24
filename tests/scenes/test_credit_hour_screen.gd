# Ekran działu kadr (Grafik, 22.12.2026): bez kary nie ma stempla, zablokowany warunek się nie zaznacza, decyzja
# idzie dopiero z uderzeniem pieczątki, przycisk wyjścia w trakcie malowania nie przepuszcza oferty; weksel w Piwnicy.
extends GutTest

const Flow := preload("res://tests/fixtures/flow.gd")
const SCENE := preload("res://scenes/screens/credit_hour/credit_hour.tscn")


func before_each() -> void:
	GameAPI.end_life(&"test")
	Flow.reset_between()
	Settings.set_value(&"reduce_motion", true)
	GameAPI.start_life({"seed": 5})
	Run.credit._offer()


func after_each() -> void:
	Settings.set_value(&"reduce_motion", false)
	GameAPI.end_life(&"test")


func _screen() -> CreditHourScreen:
	assert_true(GameAPI.decide({"id": "credit_open"})["ok"])
	var s: CreditHourScreen = SCENE.instantiate()
	add_child_autofree(s)
	s.skip()
	return s


func test_stamp_needs_term_and_decides_on_stamp() -> void:
	Run.earn(&"blood", 1000, &"test")
	var s := _screen()
	s.form.stamp_here()
	assert_false(s.form.locked(), "bez kary nie ma stempla")
	s.form.pick_at(0)
	assert_eq(s.form.picked, "blood")
	s.form.stamp_here()
	await wait_seconds(0.3)
	assert_eq(str(Run.snapshot()["credit"]["state"]), "taken")


func test_blocked_term_is_not_picked() -> void:
	Run.spend(&"blood", Run.blood, &"test")
	var s := _screen()
	s.form.pick_at(0)
	assert_eq(s.form.picked, "")


func test_leave_waits_for_entry() -> void:
	assert_true(GameAPI.decide({"id": "credit_open"})["ok"])
	var s: CreditHourScreen = SCENE.instantiate()
	add_child_autofree(s)
	assert_true(s.busy())
	s._next.pressed.emit()
	assert_eq(str(Run.snapshot()["credit"]["state"]), "open", "klik w trakcie malowania tylko pomija wejście")
	assert_false(s.busy())
	s._next.pressed.emit()
	assert_eq(str(Run.snapshot()["credit"]["state"]), "gone")


func test_offer_paper_follows_state() -> void:
	var o := CreditHourOffer.new()
	add_child_autofree(o)
	o.sync({"state": "none"})
	assert_false(o.visible)
	o.sync(Run.snapshot()["credit"])
	assert_true(o.visible)
	o.sync({"state": "gone"})
	await wait_seconds(0.6)
	assert_false(o.visible, "kartka znika po przepadku oferty")


## Aneks umorzenia (makieta): w grze wyłączony; włączony czeka z decyzją po stemplu, wynik idzie do atrapy.
func test_annex_is_off_by_default() -> void:
	assert_true(CreditHourScreen.mock_annex.is_empty())


func _stamped_with_annex(win: bool) -> CreditHourScreen:
	Run.earn(&"blood", 1000, &"test")
	CreditHourScreen.mock_annex = {"chance": 50}
	CreditHourScreen.mock_win = win
	var s := _screen()
	s.form.pick_at(0)
	s.form.stamp_here()
	await wait_seconds(0.3)
	CreditHourScreen.mock_annex = {}
	return s


func test_annex_pay_takes_plain_penalty() -> void:
	var s: CreditHourScreen = await _stamped_with_annex(false)
	assert_eq(str(Run.snapshot()["credit"]["state"]), "open", "po stemplu czeka na decyzję na aneksie")
	s.annex.choose(false)
	await wait_seconds(0.2)
	assert_eq(str(Run.snapshot()["credit"]["state"]), "taken")


func test_annex_gamble_settles_outside_logic() -> void:
	var got: Array = []
	CreditHourScreen.mock_settle = func(won: bool, term: String) -> void: got.append([won, term])
	var s: CreditHourScreen = await _stamped_with_annex(true)
	s.annex.choose(true)
	await wait_seconds(0.2)
	assert_eq(got, [[true, "blood"]])
	assert_eq(str(Run.snapshot()["credit"]["state"]), "open")
	CreditHourScreen.mock_settle = Callable()
