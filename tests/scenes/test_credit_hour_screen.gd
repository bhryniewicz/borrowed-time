# Ekran działu kadr (Grafik, 22.12.2026): bez warunku nie ma podpisu, zablokowany warunek się nie zaznacza, decyzja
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


func test_sign_needs_term_and_decides_on_stamp() -> void:
	Run.earn(&"blood", 1000, &"test")
	var s := _screen()
	s.form.sign_here()
	assert_false(s.form.locked(), "bez warunku nie ma podpisu")
	s.form.pick_at(0)
	assert_eq(s.form.picked, "blood")
	s.form.sign_here()
	assert_eq(str(Run.snapshot()["credit"]["state"]), "open", "sam podpis jeszcze nic nie bierze")
	await wait_seconds(0.8)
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


## PROPOZYCJA klauzuli losowej §7: w grze wyłączona, w makiecie wynik idzie do atrapy, nie do logiki.
func test_gamble_clause_is_off_by_default() -> void:
	var s := _screen()
	assert_null(s.form.clause)


func test_gamble_mock_settles_outside_logic() -> void:
	var got: Array = []
	CreditHourScreen.mock_gamble = &"refuse"
	CreditHourScreen.mock_win = false
	CreditHourScreen.mock_settle = func(outcome: String, _term: String) -> void: got.append(outcome)
	var s := _screen()
	CreditHourScreen.mock_gamble = &""
	s.form.sign_here()
	assert_false(s.form.locked(), "bez zaznaczenia nie ma podpisu")
	s.form.pick_at(3)
	s.form.sign_here()
	await wait_seconds(1.6)
	assert_eq(got, ["refuse"])
	assert_false(s.form.has_seal(), "odmowa bez pieczątki firmy")
	assert_eq(str(Run.snapshot()["credit"]["state"]), "open")
	CreditHourScreen.mock_settle = Callable()
