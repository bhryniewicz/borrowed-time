# Ekran działu kadr (Grafik, 22.12.2026): bez kary nie ma stempla, zablokowany warunek się nie zaznacza, po stemplu
# aneks „Umorzenie kary” na prawdziwej logice (wygrana, przegrana, bez pokrycia, PŁACĘ), przycisk wyjścia
# w trakcie wjazdu druku nie przepuszcza oferty; weksel w Piwnicy.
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
	DB.reset_overrides()


func _screen() -> CreditHourScreen:
	assert_true(GameAPI.decide({"id": "credit_open"})["ok"])
	var s: CreditHourScreen = SCENE.instantiate()
	add_child_autofree(s)
	s.skip()
	return s


func test_stamp_needs_term() -> void:
	Run.earn(&"blood", 1000, &"test")
	var s := _screen()
	s.form.stamp_here()
	assert_false(s.form.locked(), "bez kary nie ma stempla")
	s.form.pick_at(0)
	assert_eq(s.form.picked, "blood")
	s.form.stamp_here()
	assert_true(s.form.locked())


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
	assert_eq(str(Run.snapshot()["credit"]["state"]), "open", "klik w trakcie wjazdu tylko pomija wejście")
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


# --- czas ---

## Sekundy gry płyną dla logiki (`GameAPI.advance`), a piasek ma stać, aż ekran zniknie.
func _assert_time_stands(s: CreditHourScreen, sand: int, gain: int, what: String) -> void:
	GameAPI.advance(DB.balance.s_to_ticks(5.0))
	assert_eq(Run.sand_ticks, sand + gain, what + ": czas stoi, gdy ekran jeszcze widać")
	var id := s.get_instance_id()
	await wait_until(func() -> bool: return not is_instance_id_valid(id), 4.0)
	assert_false(is_instance_id_valid(id), what + ": ekran zniknął")
	assert_eq(Run.sand_ticks, sand + gain, what + ": wyjście nic nie kosztuje")
	assert_false(Hourglass.is_paused(), what + ": pauza zdjęta")
	GameAPI.advance(DB.balance.s_to_ticks(2.0))
	assert_lt(Run.sand_ticks, sand + gain, what + ": w Piwnicy czas znowu leci")


func test_time_stands_from_entry_to_exit() -> void:
	var gain := DB.balance.s_to_ticks(CreditSystem.sand_s())
	for way: String in ["pay", "gamble", "leave"]:
		GameAPI.end_life(&"test")
		Flow.reset_between()
		GameAPI.start_life({"seed": 5})
		Run.credit._offer()
		Run.earn(&"blood", 1000, &"test")
		var sand := Run.sand_ticks
		if way == "leave":
			var s := _screen()
			GameAPI.advance(DB.balance.s_to_ticks(5.0))
			s._next.pressed.emit()
			await _assert_time_stands(s, sand, 0, way)
			continue
		var f: CreditHourScreen = await _stamped(1.0)
		GameAPI.advance(DB.balance.s_to_ticks(5.0))
		assert_eq(Run.sand_ticks, sand, way + ": decyzja na aneksie bez kosztu czasu")
		f.annex.choose(way == "gamble")
		await wait_seconds(0.2)
		await _assert_time_stands(f, sand, gain, way)


func test_life_end_releases_time() -> void:
	_screen()
	assert_true(Hourglass.is_paused())
	GameAPI.end_life(&"test")
	assert_false(Hourglass.is_paused(), "koniec życia przy otwartym ekranie zdejmuje pauzę")


# --- aneks „Umorzenie kary” ---

## Druk z karą Krwi po stemplu; `win` – wynik zakładu wymuszony szansą z danych (0 / 1).
func _stamped(win := 0.5) -> CreditHourScreen:
	DB.balance.override("credit.waiver.win_chance", win)
	var s := _screen()
	s.form.pick_at(0)
	s.form.stamp_here()
	await wait_seconds(0.3)
	return s


func _credit() -> Dictionary:
	return Run.snapshot()["credit"]


func _amount() -> int:
	return int(Run.credit.term("blood")["amount"])


func _texts(n: Node) -> String:
	var out := PackedStringArray()
	for l: Label in n.find_children("*", "Label", true, false):
		out.append(l.text)
	return " | ".join(out)


func test_annex_waits_and_shows_numbers() -> void:
	Run.earn(&"blood", 1000, &"test")
	var s: CreditHourScreen = await _stamped(0.4)
	assert_eq(str(_credit()["state"]), "open", "po stemplu czeka na decyzję na aneksie")
	assert_eq(str(_credit()["waiver"]["state"]), "available")
	var shown := _texts(s.annex)
	for part: String in ["40%", "60%", str(_amount()), str(_credit()["terms"][0]["waiver"]["loss_amount"])]:
		assert_string_contains(shown, part)


func test_annex_pay_takes_plain_penalty() -> void:
	Run.earn(&"blood", 1000, &"test")
	var before := Run.blood
	var s: CreditHourScreen = await _stamped()
	s.annex.choose(false)
	await wait_seconds(0.2)
	assert_eq([str(_credit()["state"]), str(_credit()["waiver"]["state"])], ["taken", "declined"])
	assert_eq(before - Run.blood, _amount())


func test_annex_won_waives_penalty() -> void:
	Run.earn(&"blood", 1000, &"test")
	var before := Run.blood
	var sand := Run.sand_ticks
	var s: CreditHourScreen = await _stamped(1.0)
	s.annex.choose(true)
	await wait_seconds(0.2)
	assert_eq([str(_credit()["state"]), str(_credit()["waiver"]["state"])], ["taken", "won"])
	assert_eq(Run.blood, before)
	assert_eq(Run.sand_ticks - sand, DB.balance.s_to_ticks(CreditSystem.sand_s()))


func test_annex_lost_takes_penalty_from_annex() -> void:
	Run.earn(&"blood", 1000, &"test")
	var before := Run.blood
	var s: CreditHourScreen = await _stamped(0.0)
	var loss := int(_credit()["terms"][0]["waiver"]["loss_amount"])
	s.annex.choose(true)
	await wait_seconds(0.2)
	assert_eq([str(_credit()["state"]), str(_credit()["waiver"]["state"])], ["taken", "lost"])
	assert_eq(before - Run.blood, loss)


func test_annex_without_cover_only_pays() -> void:
	Run.spend(&"blood", Run.blood, &"test")
	Run.earn(&"blood", _amount(), &"test")
	var s: CreditHourScreen = await _stamped(1.0)
	assert_false(s.annex.gamble.active)
	assert_true(s.annex.pay.active)
	assert_string_contains(_texts(s.annex.gamble), tr("WHY_NO_CURRENCY"))
	s.annex.choose(true)
	assert_eq(str(_credit()["waiver"]["state"]), "available", "zakład bez pokrycia nie rusza")
	s.annex.choose(false)
	await wait_seconds(0.2)
	assert_eq(str(_credit()["state"]), "taken")
	assert_eq(Run.blood, 0)
