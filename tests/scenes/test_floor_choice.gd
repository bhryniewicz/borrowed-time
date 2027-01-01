# Sztandar piętra (FloorSign) wisi tylko bez paska trasy (`ui.route_bar`); z paskiem piętro zapowiada plansza tytułowa.
# (Makieta wyboru zejścia FloorChoiceScreen usunięta 01.01.2027 – gra schodzi bez wyboru miejsca.)
extends GutTest


func after_each() -> void:
	DB.reset_overrides()


func test_route_bar_replaces_the_sign() -> void:
	assert_true(bool(DB.balance.get_value("ui.route_bar", false)), "pasek trasy włączony w danych")
	var s := FloorSign.attach(add_child_autofree(Control.new()) as Control)
	GameAPI.start_life({"seed": 3})
	await wait_process_frames(2)
	assert_false(s.busy())
	assert_false(Hourglass.is_paused_by(FloorSign.PAUSE))
	GameAPI.end_life(&"test")


func test_sign_announces_first_place_and_leaves() -> void:
	DB.balance.override("ui.route_bar", false)
	var s := FloorSign.attach(add_child_autofree(Control.new()) as Control)
	watch_signals(s)
	EventBus.life_started.emit({"circle": 1})
	assert_eq(s._next, [1, LevelPaper.circle_name("UI_FLOOR_NAME_1")], "piętro −1 i jego nazwa")
	await wait_process_frames(2)
	assert_eq(s.get_child_count(), 1, "podpis")
	s._process(FloorSign.HOLD_S + 2.0)
	assert_signal_emitted(s, "finished")
	await wait_process_frames(1)
	assert_eq(s.get_child_count(), 0, "zniknął")


func test_sign_one_line_clear_of_the_panel() -> void:
	const FIELD_X := 1401.0  # pole gry bez prawego panelu
	const MARGIN := 100.0
	var keys: Array = range(1, 10).map(func(n: int) -> String: return "UI_CIRCLE_TITLE_%d" % n)
	keys.append_array(["UI_FLOOR_HELL_NAME", "UI_FLOOR_PURGATORY_NAME", "UI_FLOOR_CRYPT_NAME", "UI_FLOOR_ARCHIVE_NAME",
		"UI_FLOOR_ABYSS_NAME"])
	var locale := TranslationServer.get_locale()
	for lang: String in ["pl", "en"]:
		TranslationServer.set_locale(lang)
		for k: String in keys:
			var b := FloorSignBanner.new()
			b.setup(7, LevelPaper.circle_name(k))
			assert_string_contains(b.line, "-007 - ")
			assert_eq(b.line_px, FloorSignBanner.PX, "bez zmniejszania: " + b.line)
			assert_lt((FIELD_X + b.size.x) * 0.5, FIELD_X - MARGIN, "nie dochodzi do panelu: " + b.line)
			b.free()
	TranslationServer.set_locale(locale)


func test_clock_stands_while_sign_hangs() -> void:
	DB.balance.override("ui.route_bar", false)
	for way: String in ["koniec", "ogranicz ruch", "queue_free", "inne piętro", "koniec życia"]:
		Settings.reduce_motion = way == "ogranicz ruch"
		var field: Control = add_child_autofree(Control.new())
		var s := FloorSign.attach(field)
		GameAPI.start_life({"seed": 3})
		await wait_process_frames(2)
		assert_true(Hourglass.is_paused_by(FloorSign.PAUSE), "wisi – czas stoi: " + way)
		var sand := Run.sand_ticks
		GameAPI.advance(DB.balance.s_to_ticks(1.0))
		assert_eq(Run.sand_ticks, sand, "piasek stoi: " + way)
		match way:
			"queue_free":
				s.queue_free()
				await wait_process_frames(2)
			"koniec życia":
				GameAPI.end_life(&"test")
			"inne piętro":
				s.announce(2, "X")
				await wait_process_frames(2)
				assert_true(Hourglass.is_paused_by(FloorSign.PAUSE), "drugi sztandar")
				s._process(FloorSign.HOLD_S + 2.0)
			_:
				s._process(FloorSign.HOLD_S + 2.0)
		assert_false(Hourglass.is_paused_by(FloorSign.PAUSE), "pauza zdjęta: " + way)
		GameAPI.end_life(&"test")
		remove_child(field)
	Settings.reduce_motion = false
