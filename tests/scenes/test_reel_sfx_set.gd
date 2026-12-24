extends GutTest
# Zestaw dźwięków automatu (ReelSfx, 23.12.2026): `reel_set` w data/audio.json wybiera wpisy `<id>_<zestaw>`,
# pusty zestaw = stare dźwięki; zapowiedź bonusu liczy kolejne bębny od lewej z symbolem bonusu.

var _set: Variant


func before_each() -> void:
	_set = DB.audio.get("reel_set", "")


func after_each() -> void:
	DB.audio["reel_set"] = _set


func test_default_set_is_v3_and_has_every_symbol() -> void:
	assert_eq(str(DB.audio.get("reel_set", "")), "v3", "domyślnie nowy zestaw")
	var sounds: Dictionary = DB.audio["sounds"]
	for s: Variant in DB.balance.get_value("reels.symbols", []):
		var d: Dictionary = s
		if d.has("res") or bool(d.get("wild", false)):  # symbole płacące i wild – własny dźwięk
			assert_true(sounds.has("reel_win_%s_v3" % d["id"]), "dźwięk symbolu %s" % d["id"])
	for s2: Variant in DB.balance.get_value("reels.bonus.symbols", []):
		assert_true(sounds.has("reel_bonus_win_%s_v3" % (s2 as Dictionary)["id"]), "nagroda bonusu %s" % s2["id"])


func test_entry_switches_with_set() -> void:
	var sounds: Dictionary = DB.audio["sounds"]
	DB.audio["reel_set"] = "v3"
	assert_eq(ReelSfx.entry("reel_win_blood"), sounds["reel_win_blood_v3"])
	assert_eq(ReelSfx.entry("reel_bonus_wait_loop"), sounds["reel_bonus_wait_loop"], "bez wpisu v3 – stary dźwięk")
	assert_not_null(ReelSfx.entry("reel_near_miss"))
	DB.audio["reel_set"] = ""
	assert_eq(ReelSfx.entry("reel_win_blood"), sounds["reel_win_blood"])
	assert_null(ReelSfx.entry("reel_near_miss"), "id tylko z nowego zestawu milczy w starym")
	assert_null(ReelSfx.entry("reel_win_tier_2"))


func test_win_line_set_v4_is_wired() -> void:
	for id: String in ["reel_win_tier_1", "reel_win_tier_2", "reel_win_tier_3", "reel_big_shot", ReelHud.SND_STEP,
			ReelHud.SND_COUNT, "reel_drum_spin", "reel_drum_stop"]:
		var e: Variant = ReelSfx.entry(id)
		assert_not_null(e, "wpis %s" % id)
		var file := str((e as Dictionary).get("file", ""))
		assert_true(file.begins_with("res://assets/sfx/v4/"), "%s z zestawu v4" % id)
		assert_true(ResourceLoader.exists(file), "plik %s" % file)


func test_tease_level_counts_reels_from_left() -> void:
	var g := ["skull", "key", "soul", "key", "skull", "soul", "blood", "blood", "skull"]
	assert_eq(ReelSfx.tease_level(g, 0, 3, "skull"), 1)
	assert_eq(ReelSfx.tease_level(g, 1, 3, "skull"), 2)
	assert_eq(ReelSfx.tease_level(g, 2, 3, "skull"), 3)
	g[4] = "key"
	assert_eq(ReelSfx.tease_level(g, 1, 3, "skull"), 0, "ten bęben bez symbolu")
	assert_eq(ReelSfx.tease_level(g, 2, 3, "skull"), 0, "łańcuch przerwany na środkowym")
	assert_eq(ReelSfx.tease_level(g, 0, 3, ""), 0, "bonus wyłączony")
