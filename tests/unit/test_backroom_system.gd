extends GutTest
# Zaplecze (M4 §12): Zlomowisko (BUILD, produkcja), perki Master's Workshop / Chapel Key, Klucz z wyborem (D1),
# Warsztat −15% piasku budowy (D14b) i Palec (mnozaco), Kaplica (raz na zycie, 4 kary).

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
	assert_eq(Run.backroom.state(&"chapel"), BackroomSystem.LOCKED)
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
	Run.add_keys(1, &"test")
	rec = Recorder.new(["key_used", "room_opened", "tutorial_shown"])
	assert_true(bool(_key("chapel")["ok"]))
	assert_eq(Run.keys, 0)
	assert_eq(Run.backroom.state(&"chapel"), BackroomSystem.OPEN)
	assert_eq(str(rec.call(&"of", "key_used")[0]["target"]), "chapel")
	assert_eq(str(rec.call(&"of", "room_opened")[0]["by"]), "key")
	GameAPI.advance(DB.balance.s_to_ticks(60.0))
	assert_eq(Run.backroom.state(&"chapel"), BackroomSystem.OPEN, "do końca życia")
	Run.add_keys(1, &"test")
	assert_true(_key_action("chapel").is_empty(), "otwarte znika z okna Klucza")
	GameAPI.end_life(&"test")
	GameAPI.start_life({"seed": 43})
	assert_eq(Run.backroom.state(&"chapel"), BackroomSystem.LOCKED, "następne życie – zamknięte")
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


func test_workshop_stacks_with_finger() -> void:
	Run.add_keys(2, &"test")
	_key("workshop")
	_key("chapel")
	GameAPI.decide({"id": "sacrifice", "params": {"part": "finger"}})
	assert_almost_eq(Run.effects.stat(&"build_sand_mult"), 0.85 * 1.25, 0.0001, "mnożąco (M4 §6)")


func test_chapel_key_perk() -> void:
	_start_with([&"chapel_key"])
	assert_eq(Run.backroom.state(&"chapel"), BackroomSystem.OPEN)
	assert_true(bool(GameAPI.decide({"id": "sacrifice", "params": {"part": "ear"}})["ok"]))


func test_sacrifice_once_per_life() -> void:
	assert_eq(Run.backroom.can_sacrifice(&"finger")["why"], BackroomSystem.WHY_CHAPEL_CLOSED)
	Run.add_keys(1, &"test")
	_key("chapel")
	assert_true(bool(GameAPI.decide({"id": "sacrifice", "params": {"part": "finger"}})["ok"]))
	var r := GameAPI.decide({"id": "sacrifice", "params": {"part": "finger"}})
	assert_false(bool(r["ok"]))
	assert_eq(r["result"]["why_disabled"], "already")


func test_sacrifice_effects() -> void:
	Run.add_keys(1, &"test")
	_key("chapel")
	rec = Recorder.new(["body_part_sacrificed", "sand_added"])
	var expect := {
		"finger": ["build_sand_mult", 1.0, 1.25, 36.0], "ear": ["streak_window_s", 8.0, 6.0, 45.0],
		"eye": ["souls_to_sand_mult", 1.0, 0.5, 63.0], "hand": ["helper_slots_start", 2.0, 1.0, 90.0],
	}
	for part: String in expect:
		var e: Array = expect[part]
		var preview: Array = Run.backroom.to_json()["sacrifices"].filter(func(x: Dictionary) -> bool:
			return x["part"] == part)
		assert_almost_eq(float(preview[0]["preview"]), float(e[2]), 0.0001, "%s: karta „przed → po”" % part)
		var s0 := Run.sand_ticks
		assert_true(bool(GameAPI.decide({"id": "sacrifice", "params": {"part": part}})["ok"]), part)
		assert_eq(Run.sand_ticks - s0, DB.balance.s_to_ticks(float(e[3])), "%s piasek" % part)
		assert_almost_eq(Run.effects.stat(StringName(e[0])), float(e[2]), 0.0001, part)
		var p: Dictionary = rec.call(&"of", "body_part_sacrificed").back()
		assert_almost_eq(float(p["before"]), float(e[1]), 0.0001)
		assert_almost_eq(float(p["after"]), float(e[2]), 0.0001)
	assert_almost_eq(Run.streak.window_ticks() * DB.balance.tick_seconds, 6.0, 0.001, "Ucho: Passa 6 s (D74)")
	var bad: Array = Run.effects.active_chips().filter(func(c: Dictionary) -> bool: return c["kind"] == "bad")
	assert_eq(bad.size(), 4, "4 plakietki kar w HUD")
	assert_eq(str(rec.call(&"of", "sand_added")[0]["source"]), "sacrifice", "nie zabójstwo – poza limitem C3")


func test_sacrifice_override_in_memory() -> void:
	# Q-090: liczby Kaplicy z balance.json (backroom.sacrifice.<part>) – nadpisanie w pamieci rusza piasek i kare.
	DB.balance.override("backroom.sacrifice.eye.sand_s", 100)
	DB.balance.override("backroom.sacrifice.eye.value", 0.25)
	Run.add_keys(1, &"test")
	_key("chapel")
	var a: Array = GameAPI.available_actions().filter(func(x: Dictionary) -> bool:
		return x["id"] == &"sacrifice" and x["params"]["part"] == "eye")
	assert_almost_eq(float(a[0]["preview"]["sand_s"]), 100.0, 0.0001, "podgląd akcji z nadpisania")
	var s0 := Run.sand_ticks
	assert_true(bool(GameAPI.decide({"id": "sacrifice", "params": {"part": "eye"}})["ok"]))
	assert_eq(Run.sand_ticks - s0, DB.balance.s_to_ticks(100.0))
	assert_almost_eq(Run.effects.stat(&"souls_to_sand_mult"), 0.25, 0.0001)


func test_all_open_hides_room_options() -> void:
	Run.add_keys(3, &"test")
	assert_false(Run.backroom.all_open())
	_key("workshop")
	_key("chapel")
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
	assert_eq(GameAPI.decide({"id": "open_room", "params": {"room": "chapel"}})["result"]["why_disabled"],
		"room_closed")
	Run.add_keys(1, &"test")
	_key("chapel")
	assert_true(bool(GameAPI.decide({"id": "open_room", "params": {"room": "chapel"}})["ok"]))
	assert_eq(Run.screens, [&"backroom", &"chapel"] as Array[StringName])
	GameAPI.decide({"id": "close_screen", "params": {}})
	GameAPI.decide({"id": "close_screen", "params": {}})
	assert_eq(Run.screens.size(), 0)
	assert_false(Hourglass.is_paused())
