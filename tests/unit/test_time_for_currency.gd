extends GutTest
# D256 (decyzja autora 15.11.2026): czas za waluty – Fiolka Godziny, Godzina na Kredyt (zablokowana od
# 21.12.2026 – splata do decyzji), Hymn Choru (choir_join_sand_s), Klepsydra z Popiolu (trophy_burn_bonus_sand_s).
# Wszystkie wlewy skonczone (D228) i poza limitem zabojstw kill_bonus_cap_s_per_min.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	GameAPI.start_life({"seed": 256})
	Run.tutorial.skip_all()
	rec = Recorder.new(["counter_bought", "sand_added", "choir_joined", "trophy_burnt", "kill_bonus_capped"])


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


## Zabiera caly limit zabojstw w oknie – kolejne wlewy z limitem nie wchodza.
func _fill_kill_cap() -> void:
	Hourglass.add_kill_sand(Hourglass.kill_cap_s() + 10.0, &"kill")
	assert_almost_eq(Hourglass.kill_cap_left_s(), 0.0, 0.001)


# --- T1: Fiolka Godziny ---------------------------------------------------------------------------------------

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


# --- T4 / T6: Godzina na Kredyt, Dluga Noc ---------------------------------------------------------------------

## 21.12.2026: dawna splata dlugu usunieta – towar zostaje na polce, ale zablokowany do decyzji o splacie.
func test_credit_hour_not_yet() -> void:
	var a := _counter_action("credit_hour")
	assert_false(a.is_empty(), "towar jest w ofercie")
	assert_eq(a["why_disabled"], CounterSystem.WHY_NOT_YET)
	assert_false(bool(_buy("credit_hour")["ok"]))


func test_long_night_plays_fallback() -> void:
	var s0 := Run.sand_ticks
	assert_true(Run.envelopes.apply_card(EnvelopeSystem.card_def(&"long_night")))
	assert_gt(Run.sand_ticks, s0, "Garsc Piasku")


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
