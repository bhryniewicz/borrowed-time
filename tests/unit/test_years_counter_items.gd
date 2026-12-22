extends GutTest
# M9 §12: Pieczec (wybor jednej z dwoch trojek – D24), Zerwanie, Ostatnia Szansa (odpalenie przy 0:00) – logika
# YearsSystem bez zrodla w grze od 21.12.2026 (towary usuniete ze sklepu), D25 (0 piasku: Ostatnia Szansa -> Scena ->
# smierc), reroll oferty schematow (3 + 1), Klucz +1 YEAR (D1), Kaplica +2 lata.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Fx := preload("res://tests/fixtures/shackle_fixtures.gd")
const LegacyBalance := preload("res://tests/fixtures/legacy_balance.gd")

var rec: Recorder = null
var ys: YearsSystem


func before_each() -> void:
	DB.balance.override("years.enabled", true)  # 21.12.2026: Lata wylaczone w danych – test starej mechaniki
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Fx.install()
	LegacyBalance.four_stages()  # Pieczec przy 2 Kajdanach (Krag I sprzed feedbacku 14.11)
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


## 21.12.2026: towary za Lata usuniete ze sklepu – bez akcji zakupu.
func test_years_items_removed() -> void:
	for item: String in ["seal", "break_shackle", "last_chance"]:
		assert_true(DB.counter_item(StringName(item)).is_empty(), item)
		assert_true(_action(&"buy_counter", {"item": item}).is_empty(), "brak akcji: " + item)
	assert_true(_action(&"use_last_chance").is_empty())


func test_seal_holds_stage() -> void:
	assert_true(ys.arm_seal(&"test"))
	assert_eq(ys.can_seal()["why"], YearsSystem.WHY_SEALED_ALREADY)
	ys.add_years(25.0, &"test")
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


func test_break_choice() -> void:
	ys._wear(YearsSystem.shackle(&"heavy_sand"))
	ys._wear(YearsSystem.shackle(&"usury"))
	assert_true(ys.break_shackle(&"usury", &"test"))
	assert_eq(ys.shackles, [&"heavy_sand"])
	assert_almost_eq(Run.effects.stat(&"price_mult_all"), 1.0, 0.0001)


func test_break_not_final() -> void:
	ys._wear(YearsSystem.shackle(&"cracked_hourglass"))
	assert_false(bool(ys.can_break(&"cracked_hourglass")["ok"]), "Ostatnich nie da sie zerwac")


func test_last_chance_arm_and_fire() -> void:
	rec = Recorder.new(["last_chance_armed", "last_chance_used", "life_ended"])
	assert_true(ys.arm_last_chance(&"test"))
	assert_eq(ys.last_chance_stock, 1, "ARMED")
	Run.sand_ticks = DB.balance.s_to_ticks(20.0)
	GameAPI.advance(DB.balance.s_to_ticks(21.0))
	assert_true(Run.is_alive, "przy 0:00 wraca")
	assert_eq(rec.count("last_chance_used"), 1)
	assert_almost_eq(float(rec.of("last_chance_used")[0]["sand_s"]), 60.0, 0.001, "1:00")


func test_short_fuse_last_chance_30s() -> void:
	ys._wear(YearsSystem.shackle(&"short_fuse"))
	ys.add_years(15.0, &"test")
	ys.arm_last_chance(&"test")
	Run.sand_ticks = 0
	assert_true(ys.fire_last_chance())
	assert_almost_eq(Hourglass.sand_s(), 30.0, 0.001, "Krotszy Lont – 0:30")


func test_sand_out_last_chance_then_scene_then_death() -> void:
	rec = Recorder.new(["last_chance_used", "demon_scene_started", "life_ended"])
	# Peak >= Prog, Scena nalezna (np. zablokowana do tej pory), zapas Ostatniej Szansy.
	ys.add_years(20.0, &"test")
	ys.arm_last_chance(&"test")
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


func test_key_year_active() -> void:
	Run.add_keys(1, &"test")
	var a := _action(&"use_key", {"target": "year"})
	assert_true(bool(a["enabled"]), "Klucz +1 YEAR aktywny od M9 (D1)")
	GameAPI.decide({"id": "use_key", "params": {"target": "year"}})
	assert_eq(Run.years, 1.0)
	assert_eq(float(ys.by_source.get("key", 0.0)), 1.0)


func test_body_parts_give_no_years() -> void:
	var part := StringName(str((DB.sacrifices[0] as Dictionary)["part"]))
	var y0 := Run.years
	Run.backroom.sacrifice(part)
	assert_eq(Run.years, y0, "D249: części ciała bez Lat (dawniej Kaplica +2)")
	assert_false(ys.by_source.has("chapel"))
	assert_false(DB.balance.has_value("years.chapel_years_each"))
