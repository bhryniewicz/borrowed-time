extends GutTest
# Prawy panel w bonusie (ReelBonusLower, autor 24.12.2026): zostają bęben z wajchą, zegar i przycisk menu – liczniki
# i zakładki są ukryte (nieklikalne); nagroda bonusu nigdy nie pokazuje się na panelu; po powrocie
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
	_assert_bare_panel("czekanie")


## Autor 30.12.2026: „ten panel ma mieć tylko bonus, nic więcej” – żadna nagroda nie pojawia się na panelu; liczniki
## wracają od razu z nowym stanem, a wygrany czas wchodzi jednym odświeżeniem po wyjściu z bonusu.
func test_no_prize_on_the_panel_until_bonus_ends() -> void:
	DB.balance.override("phase.reels_sand_mult", 1.0)
	var niche := _panel.get_node(^"HourglassNiche") as HourglassNiche
	var ends := {"big_blood": &"blood", "big_souls": &"souls", "big_scrap": &"scrap", "big_sand": &"sand"}
	for rm: bool in [false, true]:
		Settings.reduce_motion = rm
		for id: String in ends:
			var key: StringName = ends[id]
			_enter()
			_until(ReelBonus.St.WAIT)
			var ticks := Run.sand_ticks
			var before := 0 if key == &"sand" else _res().shown(key)
			assert_eq(str(_throw(id)["res"]), String(key), id)
			var b := _bonus()
			var n := 0
			while b.state == ReelBonus.St.SPIN and n < LIMIT:
				b._process(STEP)
				n += 1
				if b.state != ReelBonus.St.SPIN:
					break
				_assert_bare_panel(id)
				if key != &"sand":
					assert_eq(_res().shown(key), before, "%s: stary stan" % id)
			assert_eq(b.state, ReelBonus.St.BACK)
			if key == &"sand":
				assert_gt(Run.sand_ticks, ticks, "logika dopisała czas od razu")
				assert_eq(niche._shown_ticks(), ticks, "zegar jeszcze bez wygranej")
			else:
				assert_gt(Run.currency_value(key), before, "%s: logika dopisała od razu" % id)
				assert_eq(_res().shown(key), Run.currency_value(key), "%s: licznik wraca z nowym stanem" % id)
			_until(ReelBonus.St.IDLE)
			assert_eq(niche._shown_ticks(), Run.sand_ticks, id)
			assert_eq(niche._bump_t, -1.0, "%s: zegar bez podskoku" % id)
			assert_true(_res()._bump.is_empty(), "%s: licznik bez podskoku" % id)
			_assert_all_back()


## Na panelu w bonusie: bez liczników, zakładek i napisów innych niż zegar.
func _assert_bare_panel(id: String) -> void:
	assert_false(_res().visible or _panel.tabs().visible, "%s: liczniki i zakładki ukryte" % id)
	assert_eq(_bonus().lower.get_child_count(), 0, "%s: pusty mur" % id)
	for c: Node in _panel.find_children("*", "Label", true, false):
		var l := c as Label
		if l.is_visible_in_tree() and l.text != "" and l.name != &"Timer":
			fail_test("%s: na panelu widać „%s” (%s)" % [id, l.text, l.get_path()])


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
		if pz._active and pz._a > pz.skip_to():
			assert_true(pz._frame_i() >= roundi(float(pz._ev["ink_on"]) * ReelBonusPrize.FPS), "arkusz rozwinięty")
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
	assert_eq(_res().shown(&"blood"), Run.blood)
	_assert_all_back()


## Pokaz wygranej (także schematu) nie ma przycisku: kończy go klik gdziekolwiek albo Enter / Spacja.
func test_show_ends_on_click_or_key() -> void:
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	var key := InputEventAction.new()
	key.action = &"ui_accept"
	key.pressed = true
	for e: InputEvent in [click, key]:
		_enter()
		_until(ReelBonus.St.WAIT)
		_throw("big_blood")
		var b := _bonus()
		var n := 0
		while not b.drum.prize._active and n < LIMIT:
			b._process(STEP)
			n += 1
		assert_lt(b.drum.prize._a, b.drum.prize.skip_to() - 0.5)
		b.drum.prize._input(e)
		b._process(STEP)
		assert_true(not b.drum.prize._active or b.drum.prize._a >= b.drum.prize.skip_to(), str(e))
		_until(ReelBonus.St.IDLE)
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
