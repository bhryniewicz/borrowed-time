# Wybór losu Ocalonego na drukach (autor 29.12.2026): Alembik, monety, Dusze. Liczby z `preview` akcji, klik =
# właściwa akcja, wypłata dochodzi do licznika lotem, kilku Ocalonych – wybór po kolei.
extends GutTest

const KEYS := ["alembic", "coins", "souls"]

var _choice: ReelSurvivorChoice
var _pay: PhasePaySlip
var _res: ResourceRowJ4
var _picked: Array = []


func before_each() -> void:
	EventBus.disable_log()
	Meta.reset()
	GameAPI.start_life({"seed": 5})
	_picked = []
	EventBus.reels_survivor_picked.connect(_on_picked)
	_res = ResourceRowJ4.new()
	add_child_autofree(_res)
	_pay = PhasePaySlip.new()
	_pay.res = _res
	add_child_autofree(_pay)


func after_each() -> void:
	EventBus.reels_survivor_picked.disconnect(_on_picked)
	Settings.reduce_motion = false
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _on_picked(p: Dictionary) -> void:
	_picked.append(p)


func _show(pending: int) -> void:
	Run.reels.survivor_pending = pending
	_choice = ReelSurvivorChoice.new()
	_choice.pay = _pay
	add_child_autofree(_choice)
	await _until(SurvivorForms.St.OPEN)


func _until(st: int) -> void:
	assert_true(await wait_until(func() -> bool: return _choice.state == st, 5.0), "stan ekranu %d" % st)


func _click(key: String) -> void:
	var f := _choice.forms()[KEYS.find(key)]
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	f._gui_input(e)


func _texts(f: ChoiceSheet) -> Array:
	return f.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text)


func test_three_forms_with_numbers_from_the_actions() -> void:
	DB.balance.override("reels.survivor.payouts.coins.amount", 83)
	DB.balance.override("reels.survivor.payouts.souls.amount", 17)
	await _show(1)
	assert_eq(_choice.forms().map(func(f: ChoiceSheet) -> String: return f.opt["key"]), KEYS)
	assert_has(_texts(_choice.forms()[0]), tr("UI_FATE_ALEMBIC_GAIN"))
	assert_has(_texts(_choice.forms()[1]), "+83")
	assert_has(_texts(_choice.forms()[2]), "+17")
	assert_eq(_choice.forms()[1].opt["photo"], String(CurrencySkin.icon(&"icon_blood")))
	assert_eq(_choice.forms()[2].opt["photo"], "icon_soul")
	assert_eq(_choice.view()._title.text, tr("UI_REEL_SURVIVOR_TITLE"))


func test_click_pays_and_the_counter_waits_for_the_flight() -> void:
	for c: Array in [["coins", &"blood"], ["souls", &"souls"]]:
		var before := Run.currency_value(c[1])
		await _show(1)
		_click(c[0])
		await _until(SurvivorForms.St.OUT)
		var n := int(_picked.back()["amount"])
		assert_eq(_picked.back()["target"], c[0])
		assert_eq(Run.currency_value(c[1]), before + n, "stan gry od razu")
		assert_eq(_res.shown(c[1]), before, "licznik czeka na lot")
		await _until(SurvivorForms.St.HIDDEN)
		assert_true(_pay.gift_flying())
		assert_true(await wait_until(func() -> bool: return not _pay.gift_flying(), 3.0))
		assert_eq(_res.shown(c[1]), before + n)


func test_alembic_flies_nothing() -> void:
	await _show(1)
	_click("alembic")
	await _until(SurvivorForms.St.HIDDEN)
	assert_eq(_picked.back()["target"], "alembic")
	assert_eq(Run.survivors.cauldrons[0].state(), SurvivorSystem.CAULDRON_WORKING)
	assert_false(_pay.gift_flying())


func test_life_end_during_the_choice_leaves_no_held_coins() -> void:
	await _show(1)
	_click("coins")
	await _until(SurvivorForms.St.OUT)
	GameAPI.end_life(&"test")
	GameAPI.start_life({"seed": 5})
	assert_eq(_choice.state, SurvivorForms.St.HIDDEN)
	assert_eq(_res.shown(&"blood"), Run.blood)


func test_several_survivors_one_after_another() -> void:
	Settings.reduce_motion = true
	while Run.survivors.free_cauldrons() > 1:
		Run.survivors.brew(Run.survivors.spawn(0))
	await _show(3)
	for i in KEYS.size():
		await _until(SurvivorForms.St.OPEN)
		var left := KEYS.size() - i
		assert_eq(int(Run.reels.survivor_pending), left)
		if left > 1:
			assert_eq(_choice.view()._line.text, tr("UI_REEL_SURVIVOR_SUB_MANY_FMT").format({"n": left}))
		else:
			assert_eq(_choice.view()._line.text, tr("UI_REEL_SURVIVOR_SUB"))
		assert_eq(_choice.forms()[0].available(), i == 0, "jedno wolne naczynie: potem Alembik niedostępny")
		_click(KEYS[i])
		await _until(SurvivorForms.St.HIDDEN)
	assert_eq(_picked.map(func(p: Dictionary) -> String: return p["target"]), KEYS)
	await wait_seconds(ReelSurvivorChoice.REOPEN_S * 2.0)
	assert_eq(_choice.state, SurvivorForms.St.HIDDEN, "nikt już nie czeka")
