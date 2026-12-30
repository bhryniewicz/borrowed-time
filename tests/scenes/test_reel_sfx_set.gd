extends GutTest
# Zestaw dźwięków automatu (ReelSfx, 23.12.2026): `reel_set` w data/audio.json wybiera wpisy `<id>_<zestaw>`,
# pusty zestaw = stare dźwięki; zapowiedź bonusu – test_audio_triggers.gd.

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
		var snd := ReelBonusPrize.win_snd(str((s2 as Dictionary)["id"]))  # Ocalony gra dźwiękiem Dusz (WIN_SND)
		assert_true(sounds.has(snd + "_v3"), "nagroda bonusu %s" % s2["id"])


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


## 29.12.2026: cały pokaz nagrody ma dźwięk – wejście, odsłonięcie, kulminacja, koniec; wpisy i pliki istnieją.
func test_every_prize_show_has_sounds() -> void:
	for d: Variant in DB.balance.get_value("reels.bonus.symbols", []):
		var sym := str((d as Dictionary)["id"])
		if not UiAssets.has_file(ReelBonusPrize.tape_of(sym)):
			continue  # nagroda bez taśmy pokazu (big_scrap, super_jackpot): krótki błysk i sam dźwięk nagrody
		var ev: Dictionary = UiAssets.entry(ReelBonusPrize.tape_of(sym))["events"]
		var kinds := {}
		for c: Array in ReelBonusPrize.cues(sym):
			var e: Variant = ReelSfx.entry(c[0])
			assert_not_null(e, "%s: wpis %s" % [sym, c[0]])
			assert_true(ResourceLoader.exists(str((e as Dictionary)["file"])), "%s: plik %s" % [sym, c[0]])
			assert_true(c[1] == "fly" or ev.has(c[1]), "%s: zdarzenie %s" % [sym, c[1]])
			kinds[c[1]] = true
		assert_true(kinds.has_all(["fly", "out"]), "%s: wejście i koniec" % sym)
