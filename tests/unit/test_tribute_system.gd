extends GutTest
# Danina (Z24 – D225, D227, D228; docs/mechaniki/17_danina.md): rytm 90 s (−5 s co 10 lat, min 60), zapowiedz 30 s
# (feedback 14.11.2026; bylo 10),
# 15 s na decyzje (gra nie stoi; zegar = zegar piasku – stoi w pauzie), kwota = 30 s dochodu (Krew + Dusze/0,6,
# okno 60 s), min 25 / 15, Dusze = 0,6 × Krew; spłata +2 lata; brak −20 s, drugi z rzedu −40 s; akcja pay_tribute.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null
var tr_sys: TributeSystem = null


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	GameAPI.sim_mode = true
	Meta.reset()
	DB.balance.override("tribute.enabled", true)  # 19.12.2026: Danina wylaczona w danych – test systemu ja wlacza
	GameAPI.start_life({"seed": 31})
	Run.tutorial.skip_all()
	tr_sys = Run.tribute
	rec = Recorder.new(["tribute_announced", "tribute_demanded", "tribute_paid", "tribute_missed", "demon_speech",
		"years_changed"])


func after_each() -> void:
	rec.call(&"stop")
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _b(path: String) -> float:
	return float(DB.balance.get_value(path, 0.0))


func _t(s: float) -> int:
	return DB.balance.s_to_ticks(s)


## Trzyma zycie: dosypuje piasek (Danina ma byc jedynym zrodlem zmian w tescie).
func _advance_alive(ticks: int) -> void:
	for i in ticks:
		if Run.sand_ticks < _t(120.0):
			Hourglass.add_sand(_t(200.0), &"debug")
		GameAPI.advance(1)


## Do zadania: licznik left_ticks biegnie przez idle i announced (zapowiedz – feedback 14.11: 30 s – nie wydluza).
func _to_demand() -> void:
	_advance_alive(tr_sys.left_ticks + 1)
	if tr_sys.state != TributeSystem.DEMANDED:
		_advance_alive(tr_sys.left_ticks + 1)


func _pay_action(cur: String) -> Dictionary:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == &"pay_tribute" and str(a["params"]["currency"]) == cur:
			return a
	return {}


func test_rhythm_and_announce() -> void:
	assert_almost_eq(tr_sys.interval_s(), _b("tribute.every_s"), 0.001)
	_advance_alive(_t(_b("tribute.every_s") - _b("tribute.announce_s")) + 1)
	assert_eq(rec.call(&"count", "tribute_announced"), 1, "zapowiedz 10 s przed")
	assert_eq(tr_sys.state, TributeSystem.ANNOUNCED)
	assert_eq(Run.demon.current["kind"], DemonSystem.KIND_TRIBUTE)
	assert_eq(Run.demon.current["key"], "DEMON_TRIBUTE_SOON")
	# Feedback 14.11: dymek zapowiedzi trwa zwykly czas kwestii (pisanie + hold), nie in_s (plakietka liczy w UI).
	var want := DemonSystem.type_s("DEMON_TRIBUTE_SOON", Run.demon.current["args"]) + float(_b("ui.demon_hold_s"))
	assert_eq(int(Run.demon.current["ttl_ticks"]), maxi(1, DB.balance.s_to_ticks(want)), "ttl = pisanie + hold")
	_advance_alive(_t(_b("tribute.announce_s")))
	var d: Array = rec.call(&"of", "tribute_demanded")
	assert_eq(d.size(), 1)
	assert_almost_eq(float(d[0]["deadline_s"]), _b("tribute.decide_s"), 0.01)
	assert_eq(tr_sys.state, TributeSystem.DEMANDED)


func test_interval_shrinks_with_years() -> void:
	Run.years_peak = 25.0
	assert_almost_eq(tr_sys.interval_s(), _b("tribute.every_s") - 2.0 * _b("tribute.every_step_s"), 0.001)
	Run.years_peak = 500.0
	assert_almost_eq(tr_sys.interval_s(), _b("tribute.every_min_s"), 0.001, "min 60 s")


func test_quote_minimum_and_income() -> void:
	var q := tr_sys.quote()
	assert_eq(int(q["blood"]), int(_b("tribute.min_blood")), "bez dochodu – minimum")
	assert_eq(int(q["souls"]), int(_b("tribute.min_souls")))
	tr_sys.clock_ticks = _t(_b("tribute.income_window_s"))
	tr_sys.blood_buckets[0] = 120
	tr_sys.souls_buckets[1] = 60
	# (120 + 60 / 0,6) / 60 s = 3,67 Krwi/s × 30 s = 110
	var exp_b := ResolveSystem.round_currency((120.0 + 60.0 / 0.6) / 60.0 * _b("tribute.income_s"))
	q = tr_sys.quote()
	assert_eq(int(q["blood"]), exp_b)
	assert_eq(int(q["souls"]), ResolveSystem.round_currency(exp_b * _b("tribute.souls_ratio")))


func test_income_tracked_from_currency() -> void:
	Run.earn(&"blood", 50, &"test")
	Run.earn(&"souls", 30, &"test")
	assert_eq(tr_sys.blood_buckets[tr_sys.bucket_pos], 50)
	assert_eq(tr_sys.souls_buckets[tr_sys.bucket_pos], 30)
	Run.spend(&"blood", 10, &"test")
	assert_eq(tr_sys.blood_buckets[tr_sys.bucket_pos], 50, "wydatki nie licza sie do dochodu")


func test_pay_blood_gives_years() -> void:
	_to_demand()
	Run.blood = 1000
	var a := _pay_action("blood")
	assert_true(bool(a["enabled"]))
	assert_eq(int(a["cost"]["blood"]), tr_sys.blood)
	var y0 := Run.years
	var r := GameAPI.decide({"id": "pay_tribute", "params": {"currency": "blood"}})
	assert_true(bool(r["ok"]))
	assert_eq(Run.blood, 1000 - int(a["cost"]["blood"]))
	assert_almost_eq(Run.years, y0 + _b("tribute.paid_years"), 0.001, "+2 lata")
	var p: Array = rec.call(&"of", "tribute_paid")
	assert_eq(p[0]["currency"], "blood")
	assert_eq(int(p[0]["mood_delta"]), 1)
	assert_eq(tr_sys.state, TributeSystem.IDLE)
	assert_true(_pay_action("blood").is_empty(), "po zaplacie akcji nie ma")
	var ys: Array = rec.call(&"of", "years_changed")
	assert_eq(ys[ys.size() - 1]["source"], "tribute")


func test_pay_souls_and_no_currency() -> void:
	_to_demand()
	Run.blood = 0
	Run.souls = 0
	assert_eq(_pay_action("souls")["why_disabled"], TributeSystem.WHY_NO_CURRENCY)
	assert_false(bool(GameAPI.decide({"id": "pay_tribute", "params": {"currency": "souls"}})["ok"]))
	Run.souls = 500
	assert_true(bool(GameAPI.decide({"id": "pay_tribute", "params": {"currency": "souls"}})["ok"]))
	assert_eq(Run.souls, 500 - tr_sys.paid_souls)
	assert_eq(tr_sys.paid_souls, int(rec.call(&"of", "tribute_demanded")[0]["souls"]))


func test_miss_grows_with_number_and_streak() -> void:
	_to_demand()
	Hourglass.add_sand(_t(300.0), &"debug")
	var s0 := Run.sand_ticks
	GameAPI.advance(tr_sys.left_ticks)
	var m: Array = rec.call(&"of", "tribute_missed")
	assert_eq(m.size(), 1)
	var base := _b("tribute.miss_base_s")
	var step := _b("tribute.miss_step_s")
	assert_almost_eq(float(m[0]["sand_lost"]), base, 0.01, "pierwsza Danina = baza")
	assert_eq(int(m[0]["streak"]), 1)
	assert_eq(int(m[0]["mood_delta"]), -1)
	assert_gt(s0 - Run.sand_ticks, _t(base), "kara (+ odplyw okna)")
	_to_demand()
	Hourglass.add_sand(_t(300.0), &"debug")
	GameAPI.advance(tr_sys.left_ticks)
	m = rec.call(&"of", "tribute_missed")
	assert_almost_eq(float(m[1]["sand_lost"]), minf(_b("tribute.miss_max_s"),
		(base + step) * _b("tribute.miss_streak_mult")), 0.01, "druga Danina, druga z rzedu")
	assert_eq(int(m[1]["streak"]), 2)


func test_miss_grows_after_paid() -> void:
	_to_demand()
	Run.blood = 100000
	assert_true(bool(GameAPI.decide({"id": "pay_tribute", "params": {"currency": "blood"}})["ok"]))
	_to_demand()
	Hourglass.add_sand(_t(300.0), &"debug")
	GameAPI.advance(tr_sys.left_ticks)
	var m: Array = rec.call(&"of", "tribute_missed")
	assert_almost_eq(float(m[0]["sand_lost"]), _b("tribute.miss_base_s") + _b("tribute.miss_step_s"), 0.01,
		"druga Danina w zyciu, pierwsza bez zaplaty – bez mnoznika serii")
	tr_sys.demanded = 1000
	assert_almost_eq(tr_sys.miss_penalty_s(2), _b("tribute.miss_max_s"), 0.01, "limit")


func test_pause_stops_tribute_clock() -> void:
	var left := tr_sys.left_ticks
	Hourglass.push_pause(&"debug")
	GameAPI.advance(_t(30.0))
	assert_eq(tr_sys.left_ticks, left, "stoi w pauzie jak piasek")
	Hourglass.pop_pause(&"debug")


func test_not_available_outside_window() -> void:
	assert_true(_pay_action("blood").is_empty())
	var r := GameAPI.decide({"id": "pay_tribute", "params": {"currency": "blood"}})
	assert_eq(r["reason"], "not_available")


func test_no_time_years_d227() -> void:
	_advance_alive(_t(_b("tribute.every_s") - _b("tribute.announce_s") - 1.0))
	assert_almost_eq(Run.years, 0.0, 0.001, "D227: lata nie rosna z czasem")


func test_snapshot() -> void:
	var t: Dictionary = GameAPI.snapshot()["run"]["tribute"]
	for k: String in ["state", "left_s", "blood", "souls", "quote", "deadline_s", "next_s", "miss_streak", "mood"]:
		assert_true(t.has(k), "run.tribute.%s" % k)
