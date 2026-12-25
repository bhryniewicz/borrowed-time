extends "res://tests/fixtures/legacy_test.gd"
# Kurs udzialow (24.12.2026): progi z data/share_track.json, kilka rzeczy na progu, brama Maszyn i postaci, akcje
# ekranu, snapshot w ksztalcie ShareTrackScreen.setup, walidacja danych.

const EventRecorder := preload("res://tests/fixtures/event_recorder.gd")
const Flow := preload("res://tests/fixtures/flow.gd")
const REMOVED: Array[StringName] = [&"open_scar_tree", &"close_scar_tree", &"buy_perk", &"reset_tree",
	&"choose_perk_option"]
## Kurs testowy: 2 rzeczy na jednym progu i pusty poziom.
const TRACK := {"levels": [
	{"at": 5, "unlocks": [{"kind": "machine", "id": "iron_maiden"}, {"kind": "person", "id": "butcher"}]},
	{"at": 8, "unlocks": []},
	{"at": 12, "unlocks": [{"kind": "machine", "id": "acid_vat"}]},
]}


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.end_life(&"test")
	GameAPI.max_ticks = 0
	Flow.reset_between()
	Meta.reset()
	DB.share_track = TRACK.duplicate(true)


func after_each() -> void:
	GameAPI.end_life(&"test")
	GameAPI.main_menu_open = false
	Flow.reset_between()
	DB.reset_overrides()
	Meta.reset()


func _ids(list: Array) -> Array:
	return list.map(func(u: Dictionary) -> String: return u["id"])


func _enabled(id: StringName) -> bool:
	for a in GameAPI.available_actions():
		if a["id"] == id:
			return bool(a["enabled"])
	return false


func test_earn_crosses_thresholds() -> void:
	var rec := EventRecorder.new(["scars_changed", "share_unlocks"])
	assert_eq(ShareTrackSystem.earn(4, "test"), [])
	assert_eq(_ids(ShareTrackSystem.earn(1, "test")), ["iron_maiden", "butcher"], "prog rowny kursowi, 2 rzeczy naraz")
	assert_eq(ShareTrackSystem.earn(3, "test"), [], "pusty poziom")
	assert_eq(ShareTrackSystem.earn(0, "test"), [])
	assert_eq(_ids(ShareTrackSystem.earn(90, "test")), ["acid_vat"])
	rec.stop()
	assert_eq(Meta.scars, 98)
	assert_eq(rec.of("scars_changed").size(), 4, "bez zdarzenia przy 0")
	assert_eq(rec.of("share_unlocks").size(), 2)
	var p: Dictionary = rec.of("share_unlocks")[0]
	assert_eq([p["shares"], p["before"], p["source"]], [5, 4, "test"])
	assert_eq(p["unlocks"][1], {"id": "butcher", "kind": "person", "icon": "char_glyph_butcher",
		"name_key": "CHAR_BUTCHER_NAME", "desc_key": "UI_SHARES_D_BUTCHER", "at": 5})


func test_skipping_several_levels_at_once() -> void:
	assert_eq(_ids(ShareTrackSystem.earn(50, "test")), ["iron_maiden", "butcher", "acid_vat"])


func test_is_unlocked() -> void:
	assert_true(ShareTrackSystem.is_unlocked("machine", &"key_chest"), "poza kursem = od poczatku")
	assert_false(ShareTrackSystem.is_unlocked("machine", &"iron_maiden"))
	Meta.scars = 5
	assert_true(ShareTrackSystem.is_unlocked("machine", &"iron_maiden"))


func test_machine_gate_in_reel_bonus() -> void:
	GameAPI.start_life({"seed": 4})
	assert_false(ReelSystem.schematic_candidates().has(&"iron_maiden"), "przed progiem nie wypada")
	Meta.scars = 5
	assert_true(ReelSystem.schematic_candidates().has(&"iron_maiden"))
	assert_false(ReelSystem.schematic_candidates().has(&"acid_vat"))


func test_settle_unlocks_and_finished_bonus() -> void:
	DB.balance.override("share_gamble.offer_chance_finished", 0.0)  # oferta „postaw premie”: test_share_gamble.gd
	GameAPI.start_life({"seed": 4})
	Meta.scars = 4
	Run.life.scars_found = 1
	var s := GameAPI.end_life(LevelSystem.REASON_CLOSED)
	var rows: Array = _ids(s["scar_rows"])
	assert_true(rows.has("finished"), "ukonczone zlecenie: osobna premia")
	assert_eq(_ids(s["share_unlocks"]), _ids(ShareTrackSystem.unlocks_between(4, Meta.scars)))
	assert_eq(s["unlocks"], ["butcher"], "postac z progu ma plansze")
	Flow.skip_unlocks()
	GameAPI.start_life({"seed": 4})
	assert_false(_ids(GameAPI.end_life(&"test")["scar_rows"]).has("finished"), "przerwane – bez premii")


func test_seen_and_screen_after_report() -> void:
	GameAPI.start_life({"seed": 4})
	Run.life.scars_found = 3
	GameAPI.end_life(&"test")
	Flow.skip_unlocks()
	var rec := EventRecorder.new(["share_track_seen", "screen_opened", "screen_closed"])
	assert_true(bool(GameAPI.decide({"id": "open_share_track"})["ok"]))
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_SHARE_TRACK)
	var t: Dictionary = GameAPI.snapshot()["share_track"]
	assert_eq([t["shares"], t["seen"]], [Meta.scars, 0])
	assert_true(bool(GameAPI.decide({"id": "share_track_seen"})["ok"]))
	assert_eq(Meta.shares_seen, Meta.scars)
	assert_false(_enabled(&"share_track_seen"), "nic nowego do dorysowania")
	var c := GameAPI.decide({"id": "close_share_track"})
	rec.stop()
	assert_eq(c["result"]["screen"], "character_select", "po raporcie dalej do wyboru postaci")
	assert_eq(rec.events.map(func(e: Dictionary) -> StringName: return e["e"]),
		[&"screen_opened", &"share_track_seen", &"screen_closed", &"screen_opened"])


func test_open_from_main_menu_returns_there() -> void:
	GameAPI.enter_main_menu()
	assert_true(_enabled(&"open_share_track"))
	GameAPI.decide({"id": "open_share_track"})
	GameAPI.decide({"id": "close_share_track"})
	assert_eq(GameAPI.state, GameAPI.STATE_MENU)


func test_no_staff_file_actions() -> void:
	for a in GameAPI.available_actions():
		assert_false(REMOVED.has(a["id"]), String(a["id"]))
	for id in REMOVED:
		assert_false(bool(GameAPI.decide({"id": String(id)})["ok"]))


func test_snapshot_feeds_screen() -> void:
	DB.reload()
	Meta.scars = 30
	Meta.shares_seen = 12
	var t: Dictionary = GameAPI.snapshot()["share_track"]
	assert_eq([t["shares"], t["seen"]], [30, 12])
	assert_eq((t["track"] as Array).size(), ShareTrackSystem.levels().size())
	for l: Dictionary in t["track"]:
		assert_eq(bool(l["reached"]), int(l["at"]) <= 30)
		for it: Dictionary in l["items"]:
			assert_eq(bool(it["unlocked"]), bool(l["reached"]))
			assert_true(UiAssets.has_file(StringName(str(it["icon"]))), str(it["icon"]))
	assert_gt(int(t["next_at"]), 30)
	var scr := (load("res://scenes/screens/share_track/share_track.tscn") as PackedScene).instantiate() as ShareTrackScreen
	scr.setup(t)
	add_child_autofree(scr)
	assert_true(scr.playing(), "linia dorysowuje sie od ostatnio widzianego kursu")
	Meta.scars = 100000
	assert_eq(ShareTrackSystem.to_json()["next_at"], -1, "komplet")


func test_real_data_valid_and_errors_caught() -> void:
	DB.reload()
	var keys: Dictionary = DB.call(&"_string_keys")
	assert_eq(ShareTrackSystem.validate(keys), [] as Array[String])
	DB.share_track = {"levels": [
		{"at": 5, "unlocks": [{"kind": "machine", "id": "nope"}, {"kind": "perk", "id": "x"}]},
		{"at": 5, "unlocks": [{"kind": "person", "id": "butcher"}, {"kind": "person", "id": "butcher"}]}]}
	var text := "\n".join(ShareTrackSystem.validate(keys))
	for part: String in ["brak definicji", "nieznany rodzaj", "nie rosnie", "powtorzone", "characters/penitent"]:
		assert_string_contains(text, part)
