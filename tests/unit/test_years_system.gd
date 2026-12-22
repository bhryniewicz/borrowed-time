extends GutTest
# YearsSystem po usunieciu Lat (22.12.2026): Kajdany od numeru fali – progi raz na zycie, jedna pauza na kolejke
# wyborow, oferta (styl + ogolne, udzial < 10% nie wypada, bez noszonych i dawnych Ostatnich), nakladka blokuje inne
# akcje, podsumowanie i odczyt bez Lat.

const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const YEARS_KEYS: Array[String] = ["years", "years_peak", "scars_years", "best_years", "years_collected"]

var rec: Recorder = null
var ys: YearsSystem


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	GameAPI.start_life({"seed": 91})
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


func _wave(n: int) -> void:
	Run.chute.waves = n
	ys.on_wave()


func _pick_first() -> void:
	assert_true(bool(GameAPI.decide({"id": "pick_shackle", "params": {"shackle": ys.offer["cards"][0]}})["ok"]))


func _profile(w: Dictionary) -> void:
	for t: Variant in w:
		Run.profile.weights[StringName(str(t))] = float(w[t])


func test_stage_at_wave_once_per_life() -> void:
	rec = Recorder.new(["unrest_stage", "shackle_offer"])
	var first := ys.stage_waves()[0]
	_wave(first - 1)
	assert_eq(ys.unrest_stage, 0)
	_wave(first)
	assert_eq(ys.unrest_stage, 1)
	assert_eq(ys.overlay(), YearsSystem.OVERLAY_PICK)
	assert_true(Hourglass.is_paused_by(&"shackles"))
	_pick_first()
	assert_false(Hourglass.is_paused_by(&"shackles"))
	_wave(first)
	assert_eq(rec.count("unrest_stage"), 1)
	assert_eq(rec.count("shackle_offer"), 1)
	assert_eq(int(rec.of("unrest_stage")[0]["wave"]), first)


func test_two_stages_at_once_one_pause() -> void:
	rec = Recorder.new(["pause_changed", "shackle_offer", "shackle_picked"])
	_wave(ys.stage_waves()[1])
	assert_eq(ys.pending.size(), 2)
	_pick_first()
	_pick_first()
	assert_eq(rec.count("shackle_offer"), 2)
	assert_eq(rec.of("shackle_picked").map(func(p: Dictionary) -> int: return int(p["stage"])), [1, 2])
	var pauses: Array = rec.of("pause_changed").filter(func(p: Dictionary) -> bool: return bool(p["paused"]))
	assert_eq(pauses.size(), 1, "jedna pauza na oba wybory")
	assert_eq(ys.shackles.size(), 2)


func test_overlay_blocks_other_actions() -> void:
	_wave(ys.stage_waves()[0])
	var ids := {}
	for a in GameAPI.available_actions():
		if a["kind"] != GameAPI.KIND_MENU:
			ids[String(a["id"])] = true
	assert_eq(ids.keys(), ["pick_shackle"])
	assert_eq(GameAPI.decide({"id": "pick_shackle", "params": {"shackle": "no_such"}})["reason"], "not_available")


func test_offer_tags_follow_profile() -> void:
	_profile({"kill": 91, "gamble": 9})
	for i in 50:
		var cards := ys.offer_shackles(3)
		assert_eq(cards.size(), 3)
		assert_eq(YearsSystem.shackle(cards[0]).tag, &"kill")
		for c in cards:
			assert_ne(YearsSystem.shackle(c).tag, &"gamble", "udzial < 10% nie wypada")


func test_offer_excludes_worn_final_and_dead() -> void:
	_profile({"kill": 100})
	ys._wear(YearsSystem.shackle(&"dry_veins"))
	for i in 30:
		for c in ys.offer_shackles(3):
			assert_ne(c, &"dry_veins", "noszone nie wypadaja")
			assert_false(YearsSystem.shackle(c).is_final, "Ostatnich nie ma")
	for d in ys.wearable():
		assert_false(EffectSystem.any_dead(d.effects), String(d.id))


func test_empty_pool_skips_pick() -> void:
	rec = Recorder.new(["shackle_skipped"])
	for d in YearsSystem.all_shackles():
		if not ys.shackles.has(d.id):
			ys.shackles.append(d.id)
	_wave(ys.stage_waves()[0])
	assert_eq(rec.of("shackle_skipped")[0]["reason"], "pool_empty")
	assert_eq(ys.overlay(), &"")
	assert_false(Hourglass.is_paused_by(&"shackles"))


func test_no_years_left_in_reads() -> void:
	var snap := Run.snapshot()
	var s := GameAPI.end_life(&"test")
	for k in YEARS_KEYS:
		assert_false(snap.has(k), "snapshot %s" % k)
		assert_false(s.has(k), "summary %s" % k)
	assert_true(s.has("shackles"))
	assert_false(DB.balance.get_value("years.enabled", null) is bool)
	assert_false(Meta.to_dict().has("best_years"))


## Zapis sprzed 22.12.2026 ma pola Lat – wczytanie je pomija.
func test_old_run_save_fields_ignored() -> void:
	var codec := SaveCodec.new()
	var f := codec.encode_fields(ys)
	f.merge({"acc": 3.5, "streams": [{"id": 1}], "won": true, "scene_state": 2, "finals": [&"dry_well"],
		"seal_armed": true, "last_chance_stock": 1, "unrest_stage": 2}, true)
	codec.decode_fields(ys, f)
	assert_eq(codec.errors.size(), 0)
	assert_eq(ys.unrest_stage, 2)
