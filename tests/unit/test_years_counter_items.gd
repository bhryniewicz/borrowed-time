extends GutTest
# M9 §12: Lada – dzial Lata (Danina, Pieczec 5 z wyborem jednej z dwoch trojek – D24, Zerwanie 12, Ostatnia Szansa
# 12 – uzbrojenie i odpalenie przy 0:00, limit statem last_chance_uses), D25 (0 piasku: Ostatnia Szansa -> Scena ->
# smierc), reroll oferty schematow (3 + 1), Krag VI ceny w latach ×1,25, Klucz +1 YEAR (D1), Kaplica +2 lata.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Fx := preload("res://tests/fixtures/shackle_fixtures.gd")

var rec: Recorder = null
var ys: YearsSystem


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Fx.install()
	_start({})


func _start(opts: Dictionary) -> void:
	var o := {"seed": 95}
	o.merge(opts, true)
	GameAPI.start_life(o)
	Run.tutorial.skip_all()
	Run.demon.clear()
	ys = Run.years_sys
	Hourglass.add_sand(DB.balance.s_to_ticks(3000.0), &"debug")


func after_each() -> void:
	if rec != null:
		rec.stop()
		rec = null
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _buy(item: String, extra: Dictionary = {}) -> Dictionary:
	var p := {"item": item}
	p.merge(extra)
	return GameAPI.decide({"id": "buy_counter", "params": p})


func _action(id: StringName, params: Dictionary = {}) -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] != id:
			continue
		var ok := true
		for k: Variant in params:
			if not (a["params"] as Dictionary).has(k) or a["params"][k] != params[k]:
				ok = false
		if ok:
			return a
	return {}


func test_tribute_formula_max5() -> void:
	Run.blood = 1000
	assert_true(bool(_buy("tribute")["ok"]), "Danina aktywna od M9")
	assert_eq(Run.blood, 800, "20% z 1000 = 200")
	assert_eq(Run.years, 2.0, "+2 lata")
	Run.blood = 500
	assert_eq(Run.counter.price(&"tribute"), 150, "30% z 500 = 150 (min 150)")
	Run.blood = 100000
	for i in 4:
		assert_true(bool(_buy("tribute")["ok"]))
	assert_eq(Run.years, 10.0)
	assert_eq(_action(&"buy_counter", {"item": "tribute"})["why_disabled"], CounterSystem.WHY_LIMIT, "max 5")


func test_seal_5() -> void:
	ys.add_years(10.0, &"test")
	assert_eq(int(_action(&"buy_counter", {"item": "seal"})["cost"]["years"]), 5)
	assert_true(bool(_buy("seal")["ok"]))
	assert_eq(Run.years, 5.0)
	assert_true(ys.seal_armed)
	assert_eq(_action(&"buy_counter", {"item": "seal"})["why_disabled"], YearsSystem.WHY_SEALED_ALREADY)
	ys.add_years(20.0, &"test")
	assert_eq(ys.overlay(), &"", "SEAL HOLDS – etap 25% bez Kajdan")
	assert_true(ys.stages_sealed[0])


func test_seal_picks_one_of_two() -> void:
	rec = Recorder.new(["stage_sealed", "shackle_picked"])
	ys.add_years(50.0, &"test")
	for i in 2:
		GameAPI.decide({"id": "pick_shackle", "params": {"shackle": ys.offer["cards"][0]}})
	assert_true(ys.arm_seal(&"test"))
	ys.add_years(25.0, &"test")
	assert_eq(ys.overlay(), YearsSystem.OVERLAY_PICK, "Gniew: 2 trojki, Pieczec do wyboru")
	assert_true(bool(ys.offer["seal"]))
	assert_false(bool(ys.offer["seal_required"]), "pierwsza trojka – wolny wybor")
	var ids: Array = GameAPI.available_actions().map(func(a: Dictionary) -> String: return String(a["id"]))
	assert_true(ids.has("seal_pick"))
	assert_true(ids.has("pick_shackle"))
	# Bierze z pierwszej, Pieczec musi trzymac druga.
	GameAPI.decide({"id": "pick_shackle", "params": {"shackle": ys.offer["cards"][0]}})
	assert_true(bool(ys.offer["seal_required"]))
	var p := _action(&"pick_shackle", {"shackle": ys.offer["cards"][0]})
	assert_false(bool(p["enabled"]))
	assert_eq(p["why_disabled"], YearsSystem.WHY_SEAL_REQUIRED)
	assert_true(bool(GameAPI.decide({"id": "seal_pick", "params": {"shackle": ys.offer["cards"][1]}})["ok"]))
	assert_eq(ys.overlay(), &"")
	assert_eq(ys.shackles.size(), 3, "1 + 1 + 1 (druga z Gniewu zapieczetowana)")
	assert_eq(rec.of("stage_sealed")[0]["mode"], "pick")


func test_seal_on_first_offer_frees_second() -> void:
	ys.add_years(50.0, &"test")
	for i in 2:
		GameAPI.decide({"id": "pick_shackle", "params": {"shackle": ys.offer["cards"][0]}})
	ys.arm_seal(&"test")
	ys.add_years(25.0, &"test")
	GameAPI.decide({"id": "seal_pick", "params": {"shackle": ys.offer["cards"][0]}})
	assert_eq(ys.overlay(), YearsSystem.OVERLAY_PICK, "druga trojka – normalnie")
	assert_false(bool(ys.offer["seal"]))
	GameAPI.decide({"id": "pick_shackle", "params": {"shackle": ys.offer["cards"][0]}})
	assert_eq(ys.shackles.size(), 3)


func test_break_12_choice() -> void:
	ys._wear(YearsSystem.shackle(&"heavy_sand"))
	ys._wear(YearsSystem.shackle(&"usury"))
	ys.add_years(20.0, &"test")
	var a := _action(&"buy_counter", {"item": "break_shackle", "shackle": "usury"})
	assert_false(a.is_empty(), "akcja per noszone Kajdany")
	assert_eq(int(a["cost"]["years"]), 12)
	assert_true(bool(_buy("break_shackle", {"shackle": "usury"})["ok"]))
	assert_eq(ys.shackles, [&"heavy_sand"])
	assert_almost_eq(Run.effects.stat(&"price_mult_all"), 1.0, 0.0001)
	assert_eq(Run.years, 8.0)


func test_break_not_final() -> void:
	ys._wear(YearsSystem.shackle(&"cracked_hourglass"))
	ys.add_years(20.0, &"test")
	var a := _action(&"buy_counter", {"item": "break_shackle"})
	assert_false(bool(a["enabled"]))
	assert_eq(a["why_disabled"], YearsSystem.WHY_NO_SHACKLE, "Ostatnie nie sa na liscie do zerwania")


func test_last_chance_arm_and_fire() -> void:
	rec = Recorder.new(["last_chance_armed", "last_chance_used", "life_ended"])
	ys.add_years(15.0, &"test")
	var lc := _action(&"use_last_chance")
	assert_eq(lc["why_disabled"], GameAPI.WHY_NO_ALARM, "przycisk tylko przy alarmie")
	Run.sand_ticks = DB.balance.s_to_ticks(20.0)
	Hourglass.add_sand(0, &"test")
	GameAPI.advance(1)
	assert_true(Hourglass.alarm)
	assert_true(bool(GameAPI.decide({"id": "use_last_chance"})["ok"]))
	assert_eq(Run.years, 3.0, "12 lat")
	assert_eq(ys.last_chance_stock, 1, "ARMED")
	assert_eq(_action(&"use_last_chance")["why_disabled"], YearsSystem.WHY_ARMED)
	assert_eq(Hourglass.sand_s(), DB.balance.ticks_to_s(Run.sand_ticks))
	assert_lt(Hourglass.sand_s(), 21.0, "uzbrojenie nie daje piasku od razu (Q-166 p. 3)")
	GameAPI.advance(DB.balance.s_to_ticks(21.0))
	assert_true(Run.is_alive, "przy 0:00 wraca")
	assert_eq(rec.count("last_chance_used"), 1)
	assert_almost_eq(float(rec.of("last_chance_used")[0]["sand_s"]), 60.0, 0.001, "1:00")
	assert_eq(_action(&"buy_counter", {"item": "last_chance"})["why_disabled"], CounterSystem.WHY_LIMIT, "raz na zycie")


func test_last_chance_per_life_perk() -> void:
	Run.effects.add_mod(&"last_chance_uses", &"add", 1.0, &"perk:one_more_chance")
	ys.add_years(24.0, &"test")
	assert_true(bool(_buy("last_chance")["ok"]))
	assert_true(ys.fire_last_chance())
	assert_true(bool(_buy("last_chance")["ok"]), "One More Chance: drugi raz")
	assert_true(ys.fire_last_chance())
	assert_eq(_action(&"buy_counter", {"item": "last_chance"})["why_disabled"], CounterSystem.WHY_LIMIT)


func test_short_fuse_last_chance_30s() -> void:
	ys._wear(YearsSystem.shackle(&"short_fuse"))
	ys.add_years(15.0, &"test")
	_buy("last_chance")
	Run.sand_ticks = 0
	assert_true(ys.fire_last_chance())
	assert_almost_eq(Hourglass.sand_s(), 30.0, 0.001, "Krotszy Lont – 0:30")


func test_sand_out_last_chance_then_scene_then_death() -> void:
	rec = Recorder.new(["last_chance_used", "demon_scene_started", "life_ended"])
	# Peak >= Prog, Scena nalezna (np. zablokowana do tej pory), zapas Ostatniej Szansy.
	ys.add_years(20.0, &"test")
	_buy("last_chance")
	Run.sand_ticks = 0
	ys.scene_state = YearsSystem.SCENE_DUE
	GameAPI.advance(2)
	assert_eq(rec.count("last_chance_used"), 1, "najpierw Ostatnia Szansa (D25)")
	assert_eq(rec.count("demon_scene_started"), 1, "Scena rusza po powrocie")
	for i in 3:
		GameAPI.decide({"id": "continue_scene"})
	assert_true(Run.is_alive)
	# Bez zapasu: piasek 0 przy naleznej Scenie -> Scena, potem smierc.
	GameAPI.end_life(&"test")
	_start({})
	rec.clear()
	ys.scene_state = YearsSystem.SCENE_DUE
	Run.sand_ticks = 0
	GameAPI.advance(1)
	assert_eq(rec.count("demon_scene_started"), 1, "brak Ostatniej Szansy – Scena")
	assert_true(bool(rec.of("demon_scene_started")[0]["die_after"]))
	assert_true(Run.is_alive)
	for i in 3:
		GameAPI.decide({"id": "continue_scene"})
	GameAPI.advance(2)
	assert_false(Run.is_alive, "po Scenie smierc")
	assert_eq(rec.of("life_ended")[0]["reason"], "sand_out")


func test_reroll_offer_growth() -> void:
	Run.schematics.make_offer()
	if not Run.schematics.has_offer():
		pass_test("brak kandydatow oferty na starcie")
		return
	ys.add_years(20.0, &"test")
	var a := _action(&"reroll_offer")
	assert_true(bool(a["enabled"]))
	assert_eq(int(a["cost"]["years"]), 3)
	assert_true(bool(GameAPI.decide({"id": "reroll_offer"})["ok"]))
	assert_eq(Run.years, 17.0)
	assert_eq(int(_action(&"reroll_offer")["cost"]["years"]), 4, "3 + 1 za uzycie")


func test_years_price_mult_circle6() -> void:
	GameAPI.end_life(&"test")
	_start({"circle": 6})
	assert_eq(Run.counter.price(&"seal"), 7, "5 × 1,25 = 6,25 -> 7 (w gore)")
	assert_eq(Run.counter.price(&"last_chance"), 15)
	assert_eq(Run.schematics.reroll_price(), 4, "3 × 1,25 -> 4")


func test_key_year_active() -> void:
	Run.add_keys(1, &"test")
	var a := _action(&"use_key", {"target": "year"})
	assert_true(bool(a["enabled"]), "Klucz +1 YEAR aktywny od M9 (D1)")
	GameAPI.decide({"id": "use_key", "params": {"target": "year"}})
	assert_eq(Run.years, 1.0)
	assert_eq(float(ys.by_source.get("key", 0.0)), 1.0)


func test_chapel_gives_years() -> void:
	var part := StringName(str((DB.sacrifices[0] as Dictionary)["part"]))
	Run.backroom.rooms[&"chapel"] = BackroomSystem.OPEN if "OPEN" in BackroomSystem else Run.backroom.rooms.get(&"chapel")
	if not Run.backroom.is_open(&"chapel"):
		Run.add_keys(1, &"test")
		Run.backroom.use_key(&"chapel")
	Run.backroom.sacrifice(part)
	assert_eq(Run.years, 2.0, "Kaplica +2 lata (Q-166 p. 2)")
	assert_eq(float(ys.by_source.get("chapel", 0.0)), 2.0)
