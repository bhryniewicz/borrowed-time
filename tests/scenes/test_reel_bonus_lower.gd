extends GutTest
# Prawy panel w bonusie (ReelBonusLower, autor 24.12.2026): zostają bęben z wajchą, zegar i przycisk menu – liczniki
# i zakładki są ukryte (nieklikalne); licznik nagrody pokazuje się tylko na chwilę dolotu; po powrocie
# (także po końcu życia w trakcie) wszystko widoczne i klikalne.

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


func _res() -> ResourceRowJ4:
	return _panel.get_node(^"Resources") as ResourceRowJ4


func _enter() -> void:
	Run.reels.mode = ReelSystem.MODE_BONUS
	Run.reels.bonus_spins_left = 1
	var b := _bonus()
	b._on_spun({"bonus_triggered": true, "wins": []})
	b._start_morph()


func _until(s: ReelBonus.St) -> void:
	var n := 0
	while _bonus().state != s and n < LIMIT:
		_bonus()._process(STEP)
		n += 1
	assert_lt(n, LIMIT, "stan %s" % ReelBonus.St.keys()[s])


func _throw(id: String) -> Dictionary:
	var bag: Array = (DB.balance.get_value("reels.bonus.symbols", []) as Array).duplicate(true)
	for d: Dictionary in bag:
		d["weight"] = 1 if str(d["id"]) == id else 0
	DB.balance.override("reels.bonus.symbols", bag)
	return Run.reels.spin_bonus()


func _assert_all_back() -> void:
	assert_true(_res().is_visible_in_tree(), "liczniki")
	assert_true(_panel.tabs().is_visible_in_tree(), "zakładki")
	assert_eq(_panel.tabs().modulate.a, 1.0)
	assert_eq(_panel.tabs().z_index, 0)
	assert_eq((_panel.get_node(^"Crest") as CanvasItem).modulate.a, 1.0, "czaszka mocy")
	assert_false((_panel.get_node(^"HourglassNiche") as HourglassNiche).clock_only, "koszt pociągnięcia")
	assert_false(_bonus().lower.is_visible_in_tree(), "mur bonusu schowany")
	_panel.tabs().refresh()
	for t: Array in PanelTabs.TABS:
		var tb := _panel.tabs().button(t[0])
		assert_true(tb.is_visible_in_tree() and tb.mouse_filter == Control.MOUSE_FILTER_STOP, "%s klikalna" % t[0])


func test_only_drum_clock_and_menu_in_bonus() -> void:
	_enter()
	assert_true(_res().visible and _panel.tabs().visible, "zanim minie je kurtyna, są na miejscu")
	_until(ReelBonus.St.WAIT)
	_bonus()._process(STEP)
	assert_false(_res().is_visible_in_tree(), "liczniki")
	assert_false(_panel.tabs().is_visible_in_tree(), "zakładki – ukryte, więc nieklikalne")
	assert_true((_panel.get_node(^"HourglassNiche") as Control).is_visible_in_tree(), "zegar zostaje")
	assert_true(_panel.lever().is_visible_in_tree(), "wajcha zostaje")
	assert_true(_bonus().drum.is_visible_in_tree() and _bonus().lower.is_visible_in_tree())
	assert_eq(_bonus().lower.counter(), &"", "pusty mur")


func test_counter_shows_up_for_the_prize_and_everything_returns() -> void:
	_enter()
	_until(ReelBonus.St.WAIT)
	_throw("big_souls")
	var b := _bonus()
	var seen := false
	var n := 0
	while b.state == ReelBonus.St.SPIN and n < LIMIT:
		b._process(STEP)
		if b.state != ReelBonus.St.SPIN:
			break
		if b.drum._st == ReelBonusDrum.St.SPIN:
			assert_eq(b.lower.counter(), &"", "w czasie obrotu wynik nieznany")
		if b.drum._st == ReelBonusDrum.St.PAY:
			seen = true
			assert_eq(b.lower.counter(), &"souls", "licznik czeka, zanim żetony ruszą")
			assert_eq(b.drum._target(), b.lower.counter_point(), "żetony lecą do niego")
		assert_false(_res().visible, "rząd liczników dalej ukryty")
		n += 1
	assert_true(seen)
	assert_eq(b.lower._shown, Run.souls, "wszystko doliczone")
	assert_eq(b.state, ReelBonus.St.BACK)
	assert_true(_res().visible and _panel.tabs().visible, "wracają pod kurtyną")
	for i in 30:
		b._process(STEP)
	assert_eq(b.lower.counter(), &"souls", "licznik stoi, aż zabierze go kurtyna")
	_until(ReelBonus.St.IDLE)
	_assert_all_back()
	_panel.tabs().button(&"alembic").pressed.emit()
	assert_eq(_panel.tabs().open_tab, &"alembic", "zakładka znów się otwiera")
	_panel.tabs().close()


## Autor 29.12.2026: wygrany schemat pokazuje się i gaśnie w miejscu – nic nie leci na mur ani do kółka zakładki.
func test_schematic_stays_in_place() -> void:
	Meta.scars = 100000
	_enter()
	_until(ReelBonus.St.WAIT)
	assert_eq(_throw("schematic")["res"], "schematic")
	var b := _bonus()
	var pz := b.drum.prize
	var tabs := _panel.tabs()
	var last := 2.0
	var n := 0
	while b.state == ReelBonus.St.SPIN and n < LIMIT:
		b._process(STEP)
		if b.state != ReelBonus.St.SPIN:
			break
		assert_false(tabs.visible, "zakładki dalej ukryte")
		assert_eq(b.lower.counter(), &"", "mur pusty")
		if pz._active and pz._a > pz.skip_to():
			assert_eq(pz._frame_i(), roundi(float(pz._ev["hold"]) * ReelBonusPrize.FPS), "arkusz stoi rozwinięty")
			assert_lt(pz._fade(), last, "i gaśnie")
			last = pz._fade()
		n += 1
	assert_lt(last, 0.2)
	_until(ReelBonus.St.IDLE)
	_assert_all_back()
	assert_true(tabs.button(&"machines").fresh, "zakładka świeci po powrocie")


func test_skip_click_keeps_order() -> void:
	_enter()
	_until(ReelBonus.St.WAIT)
	_throw("big_blood")
	var b := _bonus()
	var n := 0
	while b.drum._st != ReelBonusDrum.St.PRIZE and n < LIMIT:
		b._process(STEP)
		n += 1
	b._process(STEP)
	b.drum._pz = b.drum.prize.skip_to()  # klik pokazu
	_until(ReelBonus.St.IDLE)
	assert_eq(b.lower._shown, Run.blood)
	_assert_all_back()


func test_life_end_and_new_life_in_the_middle() -> void:
	for stop: String in ["morph", "wait", "spin"]:
		_enter()
		if stop == "morph":
			for i in 40:
				_bonus()._process(STEP)
		else:
			_until(ReelBonus.St.WAIT)
			if stop == "spin":
				_throw("big_blood")
				_bonus()._process(STEP)
			assert_false(_res().visible)
		GameAPI.end_life(&"test")
		assert_eq(_bonus().state, ReelBonus.St.IDLE, stop)
		GameAPI.start_life({"seed": 6})
		_assert_all_back()


func test_pause_menu_in_bonus() -> void:
	_enter()
	_until(ReelBonus.St.WAIT)
	GameAPI.decide({"id": "open_menu"})
	assert_true(GameAPI.menu_open, "menu działa w bonusie")
	_bonus()._process(STEP)
	assert_false(_res().visible or _panel.tabs().visible, "pauza nic nie odsłania")
	GameAPI.decide({"id": "resume"})
	assert_false(GameAPI.menu_open)
	_throw("big_sand")
	_until(ReelBonus.St.IDLE)
	_assert_all_back()


func test_reduced_motion_crossfades() -> void:
	Settings.reduce_motion = true
	_enter()
	for i in 12:
		_bonus()._process(STEP)
	assert_eq(_bonus().state, ReelBonus.St.MORPH)
	assert_true(_res().visible, "liczniki jeszcze przenikają")
	assert_between(_bonus()._lower_band.modulate.a, 0.1, 0.9)
	_until(ReelBonus.St.WAIT)
	assert_false(_res().visible or _panel.tabs().visible)
	_throw("big_blood")
	_until(ReelBonus.St.IDLE)
	_assert_all_back()
