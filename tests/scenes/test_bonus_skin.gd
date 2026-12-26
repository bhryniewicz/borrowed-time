extends GutTest
# Wygląd automatu w bonusie (`reels.bonus_skin`, autor 26.12.2026): "volt" – elektryczna obudowa z przemianą i powrotem
# od końca, "old" – dawna krwawa. Zmienia się tylko widok: te same stany, ukrywanie liczników i powrót.

const VOLT := preload("res://scripts/ui/j4/bonus_volt.gd")
const STEP := 1.0 / 60.0
const LIMIT := 3000

var _panel: SidePanelJ4
var _motion := false


func before_each() -> void:
	_motion = Settings.reduce_motion
	Settings.reduce_motion = false
	Save.enabled = false
	Meta.reset()
	GameAPI.start_life({"seed": 5})
	_panel = SidePanelJ4.new()
	_panel.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(_panel)
	await wait_process_frames(2)


func after_each() -> void:
	Settings.reduce_motion = _motion
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _bonus() -> ReelBonus:
	return _panel.find_child("ReelBonus", true, false) as ReelBonus


func _enter(skin: String) -> void:
	DB.balance.override("reels.bonus_skin", skin)
	Run.reels.mode = ReelSystem.MODE_BONUS
	Run.reels.bonus_spins_left = 1
	_bonus()._on_spun({"bonus_triggered": true, "wins": []})
	_bonus()._start_morph()


func _until(s: ReelBonus.St) -> int:
	var n := 0
	while _bonus().state != s and n < LIMIT:
		_bonus()._process(STEP)
		n += 1
	assert_lt(n, LIMIT, "stan %s" % ReelBonus.St.keys()[s])
	return n


func _knob() -> Texture2D:
	return (_panel.lever().find_child("Knob", true, false) as Sprite2D).texture


func _top() -> Texture2D:
	return _bonus()._frame_pieces[0].texture


func test_default_is_volt_and_files_exist() -> void:
	assert_eq(str(DB.balance.get_value("reels.bonus_skin", "")), "volt")
	for id: StringName in VOLT.FRAME_IDS + [VOLT.WALL, VOLT.LEVER_ROD, VOLT.LEVER_KNOB]:
		assert_true(UiAssets.has_file(id), String(id))
	var fr := ReelBonusFrames.new()
	for id: StringName in VOLT.IDS_MORPH + VOLT.IDS_KEEP:
		assert_not_null(fr.get_sf(id), String(id))
		assert_eq(fr.count(id), int(UiAssets.entry(id)["frames"]), String(id))
	for s: Array in [VOLT.SND_CHARGE, VOLT.SND_BLAST, VOLT.SND_BACK]:
		assert_true(ReelSfx.entry(str(s[0])) is Dictionary, "dźwięk %s jest w audio.json" % s[0])


func test_volt_morph_grows_down_and_back_shrinks_up() -> void:
	var knob := _knob()
	_enter("volt")
	var b := _bonus()
	assert_eq(_top(), UiAssets.texture(&"bonus_volt_top"))
	var y := 0.0
	var seen := {}
	while b.state == ReelBonus.St.MORPH and seen.size() < LIMIT:
		b._process(STEP)
		if b.state != ReelBonus.St.MORPH:
			break
		assert_eq(b.morph.band().x, 0.0)
		assert_true(b.morph.band().y >= y, "obudowa odsłania się w dół")
		y = b.morph.band().y
		seen[b.morph.volt.index(b.morph.t_in, -1.0)] = true
	assert_eq(seen.size(), 16, "przemiana gra wszystkie klatki taśmy")
	assert_eq(b.state, ReelBonus.St.WAIT)
	assert_eq(_knob(), UiAssets.texture(&"bonus_volt_lever_knob"), "wajcha w skórce")
	assert_false(_panel.tabs().visible, "zakładki za murem")
	Run.reels.spin_bonus()
	_until(ReelBonus.St.BACK)
	assert_true(_panel.tabs().visible, "zakładki czekają pod obudową")
	y = 1080.0
	var n := 0
	while b.state == ReelBonus.St.BACK and n < LIMIT:
		assert_true(b.morph.band().y <= y, "powrót zwija się ku górze")
		y = b.morph.band().y
		assert_eq(_panel.crest().open_band(), Vector2(y, 1080.0), "kaptur tam, gdzie zwykła rama")
		b._process(STEP)
		n += 1
	assert_almost_eq(n * STEP, VOLT.out_s(), 0.05, "czas powrotu z danych")
	assert_eq(b.state, ReelBonus.St.IDLE)
	assert_eq(_knob(), knob, "zwykła gałka wróciła")
	assert_eq(b._edge_light.boost, 0.0)
	assert_false(b._frame_band.visible)


func test_arc_front_moves_smoothly_between_tape_frames() -> void:
	var v := VOLT.new()
	var n := int(ceilf(VOLT.in_s() / STEP))
	var last := 0.0
	var worst := 0.0
	for k in n:
		var y := v.band(k * STEP, -1.0).y
		worst = maxf(worst, y - last)
		last = y
	assert_lt(worst, 30.0, "przy 60 kl./s czoło łuku nie skacze o całą klatkę taśmy (do 95 px)")
	assert_eq(v.band(-1.0, VOLT.out_s()).y, 0.0, "powrót kończy się na górze")


func test_time_comes_from_data() -> void:
	DB.balance.override("reels.bonus_volt.morph_in_s", 0.5)
	_enter("volt")
	assert_almost_eq(_until(ReelBonus.St.WAIT) * STEP, 0.5, 0.05)


func test_old_skin_still_works_and_switches_live() -> void:
	_enter("old")
	var b := _bonus()
	assert_null(b.morph.volt)
	assert_eq(_top(), UiAssets.texture(&"side_panel_bonus_top"))
	_until(ReelBonus.St.WAIT)
	assert_eq(_knob(), UiAssets.texture(&"side_panel_bonus_lever_knob"))
	Run.reels.spin_bonus()
	_until(ReelBonus.St.IDLE)
	_enter("volt")
	assert_eq(_top(), UiAssets.texture(&"bonus_volt_top"), "następny bonus już elektryczny")


func test_reduced_motion_swaps_without_tape() -> void:
	Settings.reduce_motion = true
	_enter("volt")
	_bonus()._process(STEP)
	assert_eq(_bonus().morph.band(), Vector2(0, 1080.0), "cała obudowa od razu, bez czoła łuku")
	assert_almost_eq(_until(ReelBonus.St.WAIT) * STEP, ReelBonusTime.RM_FADE_IN_S, 0.05)
	assert_eq(_bonus().morph.shake(), Vector2.ZERO)
	Run.reels.spin_bonus()
	_until(ReelBonus.St.IDLE)


func test_loaded_save_shows_volt_at_once() -> void:
	Run.reels.mode = ReelSystem.MODE_BONUS
	Run.reels.bonus_spins_left = 1
	_bonus().reset_from_snapshot()
	assert_eq(_bonus().state, ReelBonus.St.WAIT)
	assert_eq(_top(), UiAssets.texture(&"bonus_volt_top"))
