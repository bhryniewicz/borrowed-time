extends GutTest
# Zaplecze (M4 §12): Zlomowisko (BUILD, produkcja), perk Master's Workshop, Klucz z wyborem (D1),
# Warsztat −15% piasku budowy (D14b) i Palec (mnozaco), Rzeznia (D249: sztuki czesci, kary sumowane, Glowa,
# head_only, smierc body_gone, +50% pierwszej czesci ze statu sacrifice_first_sand_mult).

const LegacyBalance := preload("res://tests/fixtures/legacy_balance.gd")

const Recorder := preload("res://tests/fixtures/event_recorder.gd")

var rec: RefCounted = null


func before_each() -> void:
	LegacyBalance.apply()  # Z24/Z25/D227 neutralnie – test starej mechaniki
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 41})
	Run.schematics.grant(&"sand_cage", &"debug")  # M5: schemat tier I podarowany (test budowy, nie Stolu)
	Run.schematics.grant(&"glass_walk", &"debug")


func after_each() -> void:
	if rec != null:
		rec.call(&"stop")
		rec = null
	GameAPI.end_life(&"test")
	DB.reset_overrides()


func _b(path: String) -> float:
	return float(DB.balance.get_value(path, 0.0))


## Piasek / liczba sztuk / kara części z balance.json (D249 – liczby robocze).
func _sand(part: String) -> float:
	return _b("backroom.sacrifice.%s.sand_s" % part)


func _cnt(part: String) -> int:
	return int(_b("backroom.sacrifice.%s.count" % part))


func _val(part: String) -> float:
	return _b("backroom.sacrifice.%s.value" % part)


func _start_with(perks: Array) -> void:
	Meta.perks_owned.assign(perks)
	GameAPI.start_life({"seed": 42})


func _key(target: String) -> Dictionary:
	return GameAPI.decide({"id": "use_key", "params": {"target": target}})


func _key_action(target: String) -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] == &"use_key" and str(a["params"]["target"]) == target:
			return a
	return {}


func test_start_states() -> void:
	for r in [&"choir", &"alembic", &"hooks", &"furnace"]:
		assert_eq(Run.backroom.state(r), BackroomSystem.OPEN, r)
	assert_eq(Run.backroom.state(&"scrapyard"), BackroomSystem.BUILDABLE)
	assert_eq(Run.backroom.state(&"workshop"), BackroomSystem.LOCKED)
	assert_eq(Run.backroom.state(&"pawnshop"), BackroomSystem.OPEN, "Lombard Ciała od startu (D249)")
	assert_eq(DB.room(&"chapel"), null, "Kaplica usunięta (D249)")
	assert_eq(Run.scrap, 0, "życie 1: 0 Złomu (D14)")


func test_scrapyard_build_cost_and_production() -> void:
	assert_eq(Run.backroom.can_build(&"scrapyard")["why"], BackroomSystem.WHY_NO_BLOOD)
	Run.blood = 60
	Run.souls = 10
	assert_eq(Run.backroom.can_build(&"scrapyard")["why"], BackroomSystem.WHY_NO_SOULS)
	Run.souls = 15
	rec = Recorder.new(["room_built", "room_produced"])
	assert_true(bool(GameAPI.decide({"id": "build_room", "params": {"room": "scrapyard"}})["ok"]))
	assert_eq([Run.blood, Run.souls], [0, 0], "60 Krwi + 15 Dusz")
	assert_eq(Run.backroom.state(&"scrapyard"), BackroomSystem.BUILT)
	assert_eq(str(rec.call(&"of", "room_built")[0]["source"]), "player")
	GameAPI.advance(DB.balance.s_to_ticks(_b("backroom.scrapyard_every_s")) - 1)
	assert_eq(Run.scrap, 0)
	GameAPI.advance(1)
	assert_eq(Run.scrap, int(_b("backroom.scrapyard_amount")), "+5 Złomu / min")
	assert_eq(rec.call(&"count", "room_produced"), 1)
	Hourglass.push_pause(&"debug")
	GameAPI.advance(DB.balance.s_to_ticks(120.0))
	assert_eq(Run.scrap, 5, "produkcja stoi w pauzie")
	Hourglass.pop_pause(&"debug")
	assert_eq(Run.backroom.can_build(&"scrapyard")["why"], BackroomSystem.WHY_BUILT)


func test_masters_workshop_prebuilt_and_discount() -> void:
	_start_with([&"masters_workshop"])
	assert_eq(Run.backroom.state(&"scrapyard"), BackroomSystem.BUILT, "Złomowisko od startu")
	assert_almost_eq(Run.effects.stat(&"backroom_upgrade_price_mult"), 0.7, 0.0001)
	var cost := Run.backroom.build_cost(DB.room(&"scrapyard") as RoomDef)
	assert_eq(cost, {"blood": 40, "souls": 10}, "budowle −30% (do 5)")


func test_room_prebuilt_effect_type() -> void:
	assert_true(Run.effects.apply_effect({"type": "room_prebuilt", "room": "scrapyard"}, &"perk:test"))
	assert_true(Run.effects.apply_effect({"type": "room_open_start", "room": "workshop"}, &"perk:test"))
	Run.backroom.start_life()
	assert_eq(Run.backroom.state(&"scrapyard"), BackroomSystem.BUILT)
	assert_eq(Run.backroom.state(&"workshop"), BackroomSystem.OPEN)
	assert_almost_eq(Run.effects.stat(&"build_sand_mult"), 0.85, 0.0001)


func test_use_key_opens_until_life_end() -> void:
	assert_eq(_key_action("workshop")["why_disabled"], BackroomSystem.WHY_NO_KEY)
	assert_true(_key_action("chapel").is_empty(), "D249: Klucz nie otwiera Kaplicy")
	Run.add_keys(1, &"test")
	rec = Recorder.new(["key_used", "room_opened", "tutorial_shown"])
	assert_true(bool(_key("workshop")["ok"]))
	assert_eq(Run.keys, 0)
	assert_eq(Run.backroom.state(&"workshop"), BackroomSystem.OPEN)
	assert_eq(str(rec.call(&"of", "key_used")[0]["target"]), "workshop")
	assert_eq(str(rec.call(&"of", "room_opened")[0]["by"]), "key")
	GameAPI.advance(DB.balance.s_to_ticks(60.0))
	assert_eq(Run.backroom.state(&"workshop"), BackroomSystem.OPEN, "do końca życia")
	Run.add_keys(1, &"test")
	assert_true(_key_action("workshop").is_empty(), "otwarte znika z okna Klucza")
	GameAPI.end_life(&"test")
	GameAPI.start_life({"seed": 43})
	assert_eq(Run.backroom.state(&"workshop"), BackroomSystem.LOCKED, "następne życie – zamknięte")
	assert_eq(Run.keys, 0)


func test_use_key_slot_adds_slot_beyond_perk_cap() -> void:
	_start_with([&"fifth_slot"])
	var base := Run.slots_total
	Run.add_keys(2, &"test")
	assert_true(bool(_key("slot")["ok"]))
	assert_true(bool(_key("slot")["ok"]))
	assert_eq(Run.slots_total, base + 2, "ponad limit z perków")
	GameAPI.end_life(&"test")
	GameAPI.start_life({"seed": 44})
	assert_eq(Run.slots_total, base, "Gniazda wracają do bazy")


func test_use_key_slot_refused_when_floor_full() -> void:
	Run.slots_total = int(_b("backroom.key_slot_max_spots"))
	Run.add_keys(1, &"test")
	var a := _key_action("slot")
	assert_false(bool(a["enabled"]))
	assert_eq(a["why_disabled"], BackroomSystem.WHY_FLOOR_FULL)
	assert_false(bool(_key("slot")["ok"]))
	assert_eq(Run.keys, 1)


func test_use_key_year_active_from_m9() -> void:
	Run.add_keys(1, &"test")
	var a := _key_action("year")
	assert_false(a.is_empty(), "+1 YEAR widoczne")
	assert_true(bool(a["enabled"]), "M9: Klucz +1 YEAR aktywny (D1)")
	assert_true(bool(_key("year")["ok"]))
	assert_eq(float(Run.years_sys.by_source.get("key", 0.0)), 1.0)


func test_key_cancel_keeps_key() -> void:
	Run.add_keys(1, &"test")
	# CANCEL w KeyChoicePopup = brak decide; nic się nie dzieje.
	GameAPI.advance(DB.balance.s_to_ticks(5.0))
	assert_eq(Run.keys, 1)
	assert_eq(Run.backroom.keys_used, [] as Array[String])
	assert_true(bool(GameAPI.decide({"id": "debug_add_key", "params": {}})["ok"]), "F8")
	assert_eq(Run.keys, 2)


func test_workshop_build_sand_discount_15pct() -> void:
	var before := float(Run.machines.build_cost(DB.machine(&"glass_walk"))["sand_s"])
	Run.add_keys(1, &"test")
	_key("workshop")
	var after := float(Run.machines.build_cost(DB.machine(&"glass_walk"))["sand_s"])
	assert_almost_eq(after, before * _b("backroom.workshop_build_sand_mult"), 0.0001)
	assert_almost_eq(after, 17.0, 0.0001, "0:20 → 0:17 (AC)")
	var a: Array = GameAPI.available_actions().filter(func(x: Dictionary) -> bool:
		return x["id"] == &"build_machine" and x["params"]["machine"] == "glass_walk")
	assert_almost_eq(float(a[0]["cost"]["sand_s"]), 17.0, 0.0001, "ScreenBuildMachine czyta cost akcji")
	var chips: Array = Run.effects.active_chips()
	assert_eq(chips.size(), 1)
	assert_eq(chips[0]["label_key"], "UI_WORKSHOP_DISCOUNT")
	assert_true(bool(chips[0]["permanent"]), "stały żeton −15% SAND")
	var s0 := Run.sand_ticks
	Run.machines.build(&"glass_walk")
	assert_eq(s0 - Run.sand_ticks, DB.balance.s_to_ticks(17.0))


func _give(part: String) -> Dictionary:
	return GameAPI.decide({"id": "sacrifice", "params": {"part": part}})


func _sac_action(part: String) -> Dictionary:
	for a in GameAPI.available_actions():
		if a["id"] == &"sacrifice" and str(a["params"]["part"]) == part:
			return a
	return {}


func _row(part: String) -> Dictionary:
	for r: Dictionary in Run.backroom.to_json()["sacrifices"]:
		if r["part"] == part:
			return r
	return {}


## Oddaje wszystkie sztuki poza Glowa.
func _give_all_but_head() -> void:
	for sp: Variant in DB.sacrifices:
		var part := str((sp as Dictionary)["part"])
		if bool((sp as Dictionary).get("head", false)):
			continue
		for i in BackroomSystem.part_count(StringName(part)):
			assert_true(bool(_give(part)["ok"]), "%s #%d" % [part, i + 1])


func test_workshop_stacks_with_finger() -> void:
	Run.add_keys(1, &"test")
	_key("workshop")
	_give("finger")
	assert_almost_eq(Run.effects.stat(&"build_sand_mult"), 0.85 * 1.1, 0.0001, "mnożąco (M4 §6)")


func test_part_counts_and_actions() -> void:
	DB.balance.override("backroom.sacrifice.finger.count", 3)
	for part: String in ["finger", "ear", "eye", "hand", "leg", "head"]:
		assert_eq(BackroomSystem.part_count(StringName(part)), _cnt(part), part)
		var a := _sac_action(part)
		assert_true(bool(a["enabled"]), "%s od startu" % part)
		assert_eq(int(a["preview"]["left"]), _cnt(part))
	for i in 3:
		assert_true(bool(_give("finger")["ok"]), "palec %d" % (i + 1))
	assert_true(_sac_action("finger").is_empty(), "brak sztuk – akcja znika")
	var r := _give("finger")
	assert_false(bool(r["ok"]))
	assert_eq(Run.backroom.can_sacrifice(&"finger")["why"], BackroomSystem.WHY_ALREADY)
	var row := _row("finger")
	assert_eq([int(row["count"]), int(row["given"]), int(row["left"]), str(row["locked_why"])], [3, 3, 0, "already"])
	assert_true(bool(_give("ear")["ok"]))
	assert_eq(int(_row("ear")["left"]), _cnt("ear") - 1, "dowolna kolejność")


func test_default_one_piece_each_d249() -> void:
	# Autor 15.11.2026: każda część jednorazowa – 6 sztuk razem (z Głową).
	var total := 0
	for sp: Variant in DB.sacrifices:
		total += BackroomSystem.part_count(StringName(str((sp as Dictionary)["part"])))
	assert_eq(total, 6)


func test_sacrifice_effects() -> void:
	rec = Recorder.new(["body_part_sacrificed", "sand_added", "years_changed"])
	var expect := {
		"finger": ["build_sand_mult", 1.0, _val("finger"), _sand("finger")],
		"ear": ["streak_window_s", 8.0, 8.0 * _val("ear"), _sand("ear")],
		"eye": ["souls_to_sand_mult", 1.0, _val("eye"), _sand("eye")],
		"hand": ["helper_machine_speed_mult", 1.0, _val("hand"), _sand("hand")],
		"leg": ["machine_cycle_mult", 1.0, _val("leg"), _sand("leg")],
	}
	var first := true
	for part: String in expect:
		var e: Array = expect[part]
		assert_almost_eq(float(_row(part)["preview"]), float(e[2]), 0.0001, "%s: karta „przed → po”" % part)
		var s0 := Run.sand_ticks
		assert_true(bool(_give(part)["ok"]), part)
		assert_eq(Run.sand_ticks - s0, DB.balance.s_to_ticks(float(e[3])), "%s piasek (bez perka ×1)" % part)
		assert_almost_eq(Run.effects.stat(StringName(e[0])), float(e[2]), 0.0001, part)
		var p: Dictionary = rec.call(&"of", "body_part_sacrificed").back()
		assert_almost_eq(float(p["before"]), float(e[1]), 0.0001)
		assert_almost_eq(float(p["after"]), float(e[2]), 0.0001)
		assert_eq([int(p["index"]), bool(p["head"]), bool(p["fatal"]), bool(p["first"])], [1, false, false, first])
		first = false
	assert_almost_eq(Run.streak.window_ticks() * DB.balance.tick_seconds, 8.0 * _val("ear"), 0.001, "Ucho: Passa")
	var bad: Array = Run.effects.active_chips().filter(func(c: Dictionary) -> bool: return c["kind"] == "bad")
	assert_eq(bad.size(), 5, "5 plakietek kar w HUD")
	assert_eq(str(rec.call(&"of", "sand_added")[0]["source"]), "sacrifice", "nie zabójstwo – poza limitem C3")
	assert_eq(Run.years, 0.0, "D249: bez Lat za części")


func test_penalties_stack_per_piece() -> void:
	DB.balance.override("backroom.sacrifice.finger.count", 4)
	DB.balance.override("backroom.sacrifice.ear.count", 2)
	_give_all_but_head()
	assert_almost_eq(Run.effects.stat(&"build_sand_mult"), pow(_val("finger"), 4), 0.0001, "4 palce – mnożąco (layer)")
	var ears := 8.0 * (1.0 - 2.0 * (1.0 - _val("ear")))
	assert_almost_eq(Run.effects.stat(&"streak_window_s"), ears, 0.0001, "2 uszy – addytywnie (mult)")
	assert_eq(Run.effects.remove_source(&"sacrifice:finger:2"), 1, "osobne źródło na sztukę")
	assert_eq(Run.backroom.sacrificed.size(), 4 + 2 + 3)


func test_eye_weakens_ransom() -> void:
	Run.souls = 25
	assert_true(bool(GameAPI.decide({"id": "buy_counter", "params": {"item": "ransom"}})["ok"]))
	_give("eye")
	assert_almost_eq(Hourglass.rate(), 1.0 - 0.05 * 0.75, 0.0001, "Oko: Okup −25% siły")


func test_first_sale_bonus_stat() -> void:
	Run.effects.add_mod(&"sacrifice_first_sand_mult", &"mult", 1.5, &"perk:test")
	assert_almost_eq(float(_sac_action("finger")["preview"]["sand_s"]), _sand("finger") * 1.5, 0.0001, "podgląd +50%")
	assert_almost_eq(float(_row("ear")["sand_s"]), _sand("ear") * 1.5, 0.0001, "snapshot +50%")
	var s0 := Run.sand_ticks
	_give("finger")
	assert_eq(Run.sand_ticks - s0, DB.balance.s_to_ticks(_sand("finger") * 1.5), "pierwsza część ×1.5")
	s0 = Run.sand_ticks
	_give("ear")
	assert_eq(Run.sand_ticks - s0, DB.balance.s_to_ticks(_sand("ear")), "druga już bez premii")


func test_head_early_locks_rest() -> void:
	rec = Recorder.new(["body_part_sacrificed", "life_ended"])
	_give("finger")
	var s0 := Run.sand_ticks
	assert_true(bool(_give("head")["ok"]))
	assert_true(Run.is_alive, "głowa nie ostatnia – postać żyje")
	assert_eq(Run.sand_ticks - s0, DB.balance.s_to_ticks(_sand("head")), "Głowa")
	assert_true(Run.backroom.head_given)
	assert_eq(Run.backroom.can_sacrifice(&"ear")["why"], BackroomSystem.WHY_HEAD_GONE)
	assert_eq(_sac_action("ear")["why_disabled"], BackroomSystem.WHY_HEAD_GONE)
	assert_false(bool(_give("finger")["ok"]))
	assert_true(_sac_action("head").is_empty())
	assert_eq(str(_row("leg")["locked_why"]), "head_gone")
	assert_eq(rec.call(&"count", "life_ended"), 0)
	assert_true(bool(rec.call(&"of", "body_part_sacrificed").back()["head"]))


func test_head_only_flag() -> void:
	rec = Recorder.new(["head_only_reached"])
	assert_eq(int(Meta.totals.get("head_only", -1)), 0)
	_give_all_but_head()
	assert_true(Run.backroom.head_only)
	assert_eq(rec.call(&"count", "head_only_reached"), 1)
	assert_eq(int(rec.call(&"of", "head_only_reached")[0]["parts_given"]), 5, "D249: 5 części poza Głową")
	assert_eq(int(Meta.totals["head_only"]), 1, "trwały znacznik w Meta")
	assert_true(bool(Run.backroom.to_json()["head_only"]))
	assert_true(bool(_sac_action("head")["preview"]["fatal"]), "podgląd: głowa = śmierć")
	assert_almost_eq(float(_sac_action("head")["preview"]["sand_s"]), 0.0, 0.0001)
	var summary := GameAPI.end_life(&"test")
	assert_true(bool(summary["head_only"]))
	assert_false(bool(summary["head_given"]))
	assert_eq(Meta.to_dict()["totals"]["head_only"], 1)


func test_head_last_kills_body_gone() -> void:
	_give_all_but_head()
	rec = Recorder.new(["body_part_sacrificed", "life_ended", "sand_added", "life_settled"])
	var r := _give("head")
	assert_true(bool(r["ok"]))
	assert_false(Run.is_alive, "oddane całe ciało – koniec życia")
	assert_eq(Run.end_reason, BackroomSystem.DEATH_BODY_GONE)
	assert_eq(str(rec.call(&"of", "life_ended")[0]["reason"]), "body_gone")
	assert_eq(rec.call(&"count", "sand_added"), 0, "bez piasku za głowę")
	var p: Dictionary = rec.call(&"of", "body_part_sacrificed")[0]
	assert_true(bool(p["fatal"]))
	assert_eq(rec.call(&"count", "life_settled"), 1, "zwykłe podsumowanie i Blizny")
	assert_eq(str(GameAPI.last_summary.get("reason", "")), "body_gone")
	assert_true(bool(GameAPI.last_summary["head_given"]))


func test_bot_never_gives_head_by_default() -> void:
	var bot := BotBase.new(1)
	assert_true(bot.legal_of(&"sacrifice").all(func(a: Dictionary) -> bool: return a["params"]["part"] != "head"))
	bot.allow_head = true
	assert_false(bot.legal_of(&"sacrifice").filter(func(a: Dictionary) -> bool:
		return a["params"]["part"] == "head").is_empty())


func test_sacrifice_override_in_memory() -> void:
	# Q-090: liczby Rzezni z balance.json (backroom.sacrifice.<part>) – nadpisanie w pamieci rusza piasek, kare i sztuki.
	DB.balance.override("backroom.sacrifice.eye.sand_s", 100)
	DB.balance.override("backroom.sacrifice.eye.value", 0.25)
	DB.balance.override("backroom.sacrifice.eye.count", 2)
	assert_almost_eq(float(_sac_action("eye")["preview"]["sand_s"]), 100.0, 0.0001, "podgląd akcji z nadpisania")
	var s0 := Run.sand_ticks
	assert_true(bool(_give("eye")["ok"]))
	assert_eq(Run.sand_ticks - s0, DB.balance.s_to_ticks(100.0))
	assert_almost_eq(Run.effects.stat(&"souls_to_sand_mult"), 0.25, 0.0001)
	assert_eq(int(_sac_action("eye")["preview"]["left"]), 1, "count 2 z nadpisania")


func test_all_open_hides_room_options() -> void:
	Run.add_keys(3, &"test")
	assert_false(Run.backroom.all_open())
	_key("workshop")
	assert_true(Run.backroom.all_open())
	var targets: Array = GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == &"use_key") \
		.map(func(a: Dictionary) -> String: return str(a["params"]["target"]))
	assert_eq(targets, ["slot", "year"])


func test_backroom_screen_no_pause_and_rooms() -> void:
	rec = Recorder.new(["screen_opened"])
	assert_true(bool(GameAPI.decide({"id": "open_backroom", "params": {}})["ok"]))
	assert_false(Hourglass.is_paused(), "Zaplecze – czas płynie")
	var r := GameAPI.decide({"id": "open_room", "params": {"room": "hooks"}})
	assert_true(bool(r["ok"]), "Hakownia – M7")
	assert_false(Hourglass.is_paused(), "Hakownia – czas płynie")
	GameAPI.decide({"id": "close_screen", "params": {}})
	assert_true(bool(GameAPI.decide({"id": "open_room", "params": {"room": "choir"}})["ok"]), "Chór – M6")
	assert_false(Hourglass.is_paused(), "Chór – czas płynie")
	GameAPI.decide({"id": "close_screen", "params": {}})
	assert_false(bool(GameAPI.decide({"id": "open_room", "params": {"room": "chapel"}})["ok"]), "Kaplicy nie ma")
	assert_true(bool(GameAPI.decide({"id": "open_room", "params": {"room": "pawnshop"}})["ok"]), "Lombard Ciała od startu")
	assert_false(Hourglass.is_paused(), "Lombard Ciała – czas płynie")
	assert_eq(Run.screens, [&"backroom", &"pawnshop"] as Array[StringName])
	GameAPI.decide({"id": "close_screen", "params": {}})
	GameAPI.decide({"id": "close_screen", "params": {}})
	assert_eq(Run.screens.size(), 0)
	assert_false(Hourglass.is_paused())
