extends GutTest
# D256 (decyzja autora 15.11.2026): czas za waluty T1–T7 – Fiolka Godziny, Knot Duszy, Godzina na Kredyt (Lada),
# Nadplata Daniny (pay_tribute overpay), dlug na Daniny (tribute_debt / sand_on_credit – Kredyt, Dluga Noc),
# Hymn Choru (choir_join_sand_s), Klepsydra z Popiolu (trophy_burn_bonus_sand_s). Wszystkie wlewy skonczone (D228)
# i poza limitem zabojstw kill_bonus_cap_s_per_min.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null
var tr_sys: TributeSystem = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	DB.balance.override("tribute.enabled", true)  # 19.12.2026: Danina wylaczona w danych – test systemu ja wlacza
	GameAPI.start_life({"seed": 256})
	Run.tutorial.skip_all()
	tr_sys = Run.tribute
	rec = Recorder.new(["counter_bought", "sand_added", "tribute_demanded", "tribute_paid", "tribute_debt_added",
		"choir_joined", "trophy_burnt", "kill_bonus_capped"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _b(path: String) -> float:
	return float(DB.balance.get_value(path, 0.0))


func _t(s: float) -> int:
	return DB.balance.s_to_ticks(s)


func _buy(item: String) -> Dictionary:
	return GameAPI.decide({"id": "buy_counter", "params": {"item": item}})


func _counter_action(item: String) -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] == &"buy_counter" and str(a["params"].get("item", "")) == item:
			return a
	return {}


func _advance_alive(ticks: int) -> void:
	for i in ticks:
		if Run.sand_ticks < _t(120.0):
			Hourglass.add_sand(_t(200.0), &"debug")
		GameAPI.advance(1)


func _to_demand() -> void:
	_advance_alive(tr_sys.left_ticks + 1)
	if tr_sys.state != TributeSystem.DEMANDED:
		_advance_alive(tr_sys.left_ticks + 1)


## Zabiera caly limit zabojstw w oknie – kolejne wlewy z limitem nie wchodza.
func _fill_kill_cap() -> void:
	Hourglass.add_kill_sand(Hourglass.kill_cap_s() + 10.0, &"kill")
	assert_almost_eq(Hourglass.kill_cap_left_s(), 0.0, 0.001)


# --- T1 / T2: Fiolka Godziny, Knot Duszy ------------------------------------------------------------------------

func test_hour_vial_prices_limit_and_sand() -> void:
	Run.earn(&"blood", 5000, &"debug")
	_fill_kill_cap()
	var add := _b("counter.hour_vial_sand_s")
	var lim := roundi(_b("counter.hour_vial_limit"))
	assert_eq(lim, 6, "propozycja §2.1 · ROBOCZE")
	var prices: Array[int] = []
	for i in lim:
		var a := _counter_action("hour_vial")
		assert_true(a["enabled"], "zakup %d" % (i + 1))
		prices.append(int(a["cost"]["blood"]))
		var s0 := Run.sand_ticks
		assert_true(bool(_buy("hour_vial")["ok"]))
		assert_eq(Run.sand_ticks - s0, _t(add), "+0:30 mimo pelnego limitu zabojstw (D228)")
	assert_eq(prices[0], 100)
	assert_eq(prices[1], 150)
	assert_eq(prices[2], 225)
	for i in range(1, prices.size()):
		assert_eq(prices[i], ResolveSystem.round_currency(100 * pow(_b("counter.hour_vial_growth"), i)), "×1,5^n")
	assert_eq(_counter_action("hour_vial")["why_disabled"], CounterSystem.WHY_LIMIT)
	assert_almost_eq(float(Run.counter.to_json()["sand_bought_s"]), add * lim, 0.01)
	assert_eq(rec.call(&"count", "kill_bonus_capped"), 0, "wlew nie przechodzi przez limit zabojstw")


func test_soul_wick_costs_souls() -> void:
	var a := _counter_action("soul_wick")
	assert_false(a["enabled"])
	assert_eq(a["why_disabled"], CounterSystem.WHY_NO_CURRENCY)
	assert_eq(a["cost"], {"souls": 60})
	Run.earn(&"souls", 150, &"debug")
	var s0 := Run.sand_ticks
	assert_true(bool(_buy("soul_wick")["ok"]))
	assert_eq(Run.souls, 90)
	assert_eq(Run.sand_ticks - s0, _t(_b("counter.soul_wick_sand_s")))
	assert_eq(int(_counter_action("soul_wick")["cost"]["souls"]), 90)


# --- T4 / T6: dlug ---------------------------------------------------------------------------------------------

func test_credit_hour_debt_on_next_two_tributes() -> void:
	var a := _counter_action("credit_hour")
	assert_true(a["enabled"], "0 Krwi – za darmo")
	assert_eq(a["cost"], {"blood": 0})
	var s0 := Run.sand_ticks
	assert_true(bool(_buy("credit_hour")["ok"]))
	assert_eq(Run.sand_ticks - s0, _t(_b("counter.credit_sand_s")), "+1:00 teraz")
	assert_eq(tr_sys.debt, [1.5, 1.5] as Array[float])
	assert_eq(rec.call(&"count", "tribute_debt_added"), 1)
	var snap: Dictionary = GameAPI.snapshot()["run"]["tribute"]
	assert_eq(int(snap["debt_left"]), 2, "pasek dlugu w HUD")
	assert_almost_eq(float(snap["debt_next_mult"]), 1.5, 0.0001)
	assert_eq(_counter_action("credit_hour")["why_disabled"], CounterSystem.WHY_DEBT_ACTIVE, "nie gdy trwa dlug")
	var base := int(tr_sys.quote(1.0)["blood"])
	_to_demand()
	var d: Dictionary = rec.call(&"of", "tribute_demanded").back()
	assert_almost_eq(float(d["debt_mult"]), 1.5, 0.0001)
	assert_eq(int(d["blood"]), ResolveSystem.round_currency(base * 1.5), "kwota +50%%")
	assert_eq(tr_sys.debt.size(), 1, "pozycja zdjeta przy zadaniu")
	_advance_alive(tr_sys.left_ticks + 1)  # brak zaplaty – dlug i tak splywa (ROBOCZE)
	_to_demand()
	assert_eq(tr_sys.debt.size(), 0)
	assert_true(_counter_action("credit_hour")["enabled"], "po splacie dlugu znowu dostepna")
	assert_true(bool(_buy("credit_hour")["ok"]))
	assert_eq(_counter_action("credit_hour")["why_disabled"], CounterSystem.WHY_LIMIT, "max 2 na zycie (przed dlugiem)")


func test_credit_needs_tribute() -> void:
	DB.balance.override("tribute.enabled", false)
	assert_eq(_counter_action("credit_hour")["why_disabled"], CounterSystem.WHY_NO_TRIBUTE)
	var s0 := Run.sand_ticks
	assert_false(Run.effects.apply_effect({"type": "sand_on_credit", "value": 180, "count": 2, "mult": 1.5},
		&"card:long_night"), "karta bez Daniny – false (fallback_card)")
	assert_eq(Run.sand_ticks, s0)


func test_long_night_effect_stacks_debt() -> void:
	assert_true(Run.effects.apply_effect({"type": "sand_on_credit", "value": "cards.long_night_sand_s",
		"count": "cards.long_night_tributes", "mult": "cards.long_night_mult"}, &"card:long_night"))
	assert_eq(tr_sys.debt, [1.5, 1.5] as Array[float], "sciezki balance.json rozwiazane")
	assert_true(Run.effects.apply_effect({"type": "tribute_debt", "count": 3, "mult": 1.5}, &"test"))
	assert_eq(tr_sys.debt, [2.0, 2.0, 1.5] as Array[float], "odchylenia sumowane na pozycjach (+50% + 50%)")
	var added: Array = rec.call(&"of", "sand_added").filter(func(p: Dictionary) -> bool:
		return str(p["source"]) == "card:long_night")
	assert_eq(added.size(), 1)
	assert_almost_eq(float(added[0]["amount_s"]), 180.0, 0.01)


func test_tribute_amount_mult_stat() -> void:
	var base := int(tr_sys.quote()["blood"])
	Run.effects.add_mod(&"tribute_amount_mult", &"mult", 2.0, &"test")
	assert_eq(int(tr_sys.quote()["blood"]), ResolveSystem.round_currency(base * 2.0))


# --- T3: Nadplata ------------------------------------------------------------------------------------------------

func _overpay_action(cur: String) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"pay_tribute" and str(a["params"]["currency"]) == cur and a["params"].get("overpay", false):
			return a
	return {}


func test_overpay_double_amount_and_sand() -> void:
	_to_demand()
	var need := tr_sys.price(&"blood")
	Run.earn(&"blood", need * 20, &"debug")
	var a := _overpay_action("blood")
	assert_true(a["enabled"])
	assert_eq(int(a["cost"]["blood"]), ResolveSystem.round_currency(need * _b("tribute.overpay_mult")))
	assert_almost_eq(float(a["preview"]["sand_s"]), _b("tribute.overpay_sand_s"), 0.001)
	_fill_kill_cap()
	var b0 := Run.blood
	var s0 := Run.sand_ticks
	var r := GameAPI.decide({"id": "pay_tribute", "params": {"currency": "blood", "overpay": true}})
	assert_true(bool(r["ok"]))
	assert_eq(b0 - Run.blood, int(a["cost"]["blood"]), "2× kwota")
	assert_eq(Run.sand_ticks - s0, _t(_b("tribute.overpay_sand_s")), "+0:10 poza limitem zabojstw")
	var p: Dictionary = rec.call(&"of", "tribute_paid").back()
	assert_true(bool(p["overpay"]))
	assert_almost_eq(float(p["years"]), _b("tribute.paid_years"), 0.001, "zwykla splata (+lata)")
	assert_eq(int(p["overpaid"]), 1)


func test_plain_pay_still_matches_normal_action() -> void:
	_to_demand()
	var need := tr_sys.price(&"blood")
	Run.earn(&"blood", need * 4, &"debug")
	var b0 := Run.blood
	assert_true(bool(GameAPI.decide({"id": "pay_tribute", "params": {"currency": "blood"}})["ok"]))
	assert_eq(b0 - Run.blood, need, "{currency} bez overpay – zwykla kwota")
	assert_false(bool(rec.call(&"of", "tribute_paid").back()["overpay"]))


func test_overpay_limit() -> void:
	DB.balance.override("tribute.overpay_limit", 1)
	tr_sys.overpaid = 1
	_to_demand()
	Run.earn(&"blood", 10000, &"debug")
	assert_eq(_overpay_action("blood")["why_disabled"], TributeSystem.WHY_LIMIT)
	assert_true(bool(GameAPI.decide({"id": "pay_tribute", "params": {"currency": "blood"}})["ok"]), "zwykla dalej")


# --- T5 / T7 ----------------------------------------------------------------------------------------------------

func test_choir_hymn_limited_and_uncapped() -> void:
	Run.effects.add_mod(&"choir_join_sand_s", &"add", 15.0, &"node:test")
	Run.effects.add_mod(&"choir_join_sand_uses", &"add", 2.0, &"node:test")
	_fill_kill_cap()
	var got: Array[float] = []
	for i in 3:
		var s0 := Run.sand_ticks
		var inst := SurvivorSystem.SurvivorInst.new()
		inst.id = 900 + i
		inst.kind = SurvivorSystem.KIND_COMMON
		Run.survivors.call(&"_join_choir", inst)
		got.append(DB.balance.ticks_to_s(Run.sand_ticks - s0))
	assert_almost_eq(got[0], 15.0, 0.01)
	assert_almost_eq(got[1], 15.0, 0.01)
	assert_almost_eq(got[2], 0.0, 0.01, "limit choir_join_sand_uses")
	var j: Array = rec.call(&"of", "choir_joined")
	assert_almost_eq(float(j[0]["hymn_sand_s"]), 15.0, 0.01)
	assert_eq(int(j[2]["hymn_uses"]), 2)
	assert_eq(int(Run.survivors.to_json()["hymn_uses_max"]), 2)


func test_choir_hymn_off_by_default() -> void:
	var s0 := Run.sand_ticks
	var inst := SurvivorSystem.SurvivorInst.new()
	inst.id = 950
	inst.kind = SurvivorSystem.KIND_COMMON
	Run.survivors.call(&"_join_choir", inst)
	assert_eq(Run.sand_ticks, s0)


func test_ash_hourglass_on_burn() -> void:
	Run.effects.add_mod(&"trophy_burn_bonus_sand_s", &"add", 10.0, &"perk:test")
	Run.effects.add_mod(&"trophy_burn_bonus_uses", &"add", 1.0, &"perk:test")
	var bonus: Array = []
	for i in 2:
		var t := Run.trophies.add(&"common", Run.victims.make_victim(&"heavy", &"plain"), -1)
		var p: Dictionary = Run.trophies.burn(t.id)
		bonus.append(float(p.get("ash_sand_s", -1.0)))
	assert_almost_eq(float(bonus[0]), 10.0, 0.01)
	assert_almost_eq(float(bonus[1]), 0.0, 0.01, "limit trophy_burn_bonus_uses")
	var src: Array = rec.call(&"of", "sand_added").filter(func(p: Dictionary) -> bool:
		return str(p["source"]) == "ash_hourglass")
	assert_eq(src.size(), 1)
