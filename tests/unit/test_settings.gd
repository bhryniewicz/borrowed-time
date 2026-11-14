extends GutTest
# M12 §12: Settings – nowe klucze, zastosowanie na zywo (settings_changed), zapis settings.cfg, jezyk, okno,
# wybor Kregu (D133) w granicach Meta.circle_unlocked.

const TMP := preload("res://tests/tmp_paths.gd")

const Recorder := preload("res://tests/fixtures/event_recorder.gd")
var test_cfg: String = TMP.path("test_settings_m12.cfg")

var rec: Recorder
var _old_path: String
var _old_persist: bool


func before_each() -> void:
	_old_path = Settings.path
	_old_persist = Settings.persist
	Settings.path = test_cfg
	Settings.persist = false
	Settings.reset()
	Meta.reset()
	rec = Recorder.new(["settings_changed", "circle_selected"])


func after_each() -> void:
	rec.stop()
	if FileAccess.file_exists(test_cfg):
		DirAccess.remove_absolute(test_cfg)
	Settings.reset()
	Settings.apply()
	Settings.path = _old_path
	Settings.persist = _old_persist
	if Run.is_alive:
		GameAPI.end_life(&"test")
	Meta.reset()


func test_keys_complete() -> void:
	for k: String in ["tutorial_skip", "content_warning_seen", "intro_seen", "window_size", "vsync", "volume_voice",
			"circle", "screen_shake", "blood_mode", "reduce_motion", "locale", "scale_mode", "fullscreen"]:
		assert_has(Settings.KEYS, StringName(k), k)
	assert_eq(Settings.to_dict().size(), Settings.KEYS.size())


func test_blood_mode_live() -> void:
	assert_true(Settings.set_value(&"blood_mode", "reduced"))
	assert_eq(Settings.blood_mode, &"reduced")
	assert_eq(rec.of("settings_changed")[0], {"key": "blood_mode", "value": "reduced"})
	Settings.set_value(&"blood_mode", "nonsense")
	assert_eq(Settings.blood_mode, &"full", "nieznana wartosc = full")


func test_reduce_motion_live() -> void:
	assert_true(ScreenFX.enabled())
	Settings.set_value(&"reduce_motion", true)
	assert_eq(rec.of("settings_changed")[0]["value"], true)
	assert_false(ScreenFX.enabled(), "ogranicz ruch wylacza wstrzasy i hit-stop")
	Settings.set_value(&"reduce_motion", false)
	Settings.set_value(&"screen_shake", false)
	assert_false(ScreenFX.enabled(), "wstrzasy off")


func test_locale_switch() -> void:
	Settings.set_value(&"locale", "pl")
	assert_true(TranslationServer.get_locale().begins_with("pl"))
	assert_eq(tr("ACTION_QUIT"), "WYJDŹ", "polskie znaki z CSV")
	Settings.set_value(&"locale", "en")
	assert_eq(tr("ACTION_QUIT"), "QUIT")
	Settings.set_value(&"locale", "xx")
	assert_eq(Settings.locale, "en", "nieznany jezyk = en")


func test_window_size_apply() -> void:
	Settings.set_value(&"window_size", "1600x900")
	assert_eq(Settings.window_size_px(), Vector2i(1600, 900))
	Settings.set_value(&"window_size", "123x45")
	assert_eq(Settings.window_size_px(), Vector2i(1920, 1080), "spoza listy = 1920×1080")
	Settings.set_value(&"vsync", false)
	assert_false(Settings.vsync)
	for w: String in ["1280x800", "2560x1440"]:
		assert_true(Settings.WINDOW_SIZES.has(w), "Z01: rozmiar %s na liscie" % w)


## Z01: przyciecie okna do uzytecznego obszaru ekranu (czysta funkcja, bez okna).
func test_fit_window_rect_fits_usable_area() -> void:
	# Mac 1440x900: belka menu 25 px u gory, Dock 70 px na dole; belka tytulowa okna 28 px
	var usable := Rect2i(0, 25, 1440, 805)
	var r := Settings.fit_window_rect(Vector2i(1920, 1080), usable, Vector2i(0, 28))
	assert_lte(r.size.y + 28, usable.size.y, "okno z belka miesci sie w pionie")
	assert_lte(r.size.x, usable.size.x)
	assert_almost_eq(float(r.size.x) / r.size.y, 16.0 / 9.0, 0.01, "16:9 zachowane")
	assert_eq(r.size, Vector2i(1381, 777))
	assert_gte(r.position.y - 28, usable.position.y, "belka tytulowa ponizej belki systemu")
	assert_lte(r.position.y + r.size.y, usable.end.y, "dol okna nad Dockiem")
	assert_almost_eq(float(r.position.x + r.size.x / 2.0), 720.0, 1.0, "wysrodkowane w poziomie")


func test_fit_window_rect_keeps_small_size() -> void:
	var usable := Rect2i(0, 0, 2560, 1400)
	var r := Settings.fit_window_rect(Vector2i(1280, 720), usable, Vector2i.ZERO)
	assert_eq(r.size, Vector2i(1280, 720), "mniejsze niz ekran – bez zmian")
	assert_eq(r.position, Vector2i(640, 340), "wysrodkowane")


func test_fit_window_rect_unreachable_size_clipped() -> void:
	# 2560x1440 na ekranie 1512x982 (MacBook 14", Dock ukryty, belka 33)
	var usable := Rect2i(0, 33, 1512, 949)
	var r := Settings.fit_window_rect(Vector2i(2560, 1440), usable, Vector2i(0, 28))
	assert_lte(r.size.y + 28, usable.size.y)
	assert_lte(r.size.x, usable.size.x)
	assert_almost_eq(float(r.size.x) / r.size.y, 16.0 / 9.0, 0.01)
	# 16:10 zostaje 16:10
	var r2 := Settings.fit_window_rect(Vector2i(1280, 800), Rect2i(0, 0, 1024, 700), Vector2i.ZERO)
	assert_almost_eq(float(r2.size.x) / r2.size.y, 1.6, 0.01, "proporcje zadanego rozmiaru")
	assert_lte(r2.size.y, 700)


func test_volumes_clamped_and_on_bus() -> void:
	AudioHub.ensure_buses()
	Settings.set_value(&"volume_voice", 2.0)
	assert_eq(Settings.volume_voice, 1.0)
	Settings.set_value(&"volume_sfx", 0.5)
	var idx := AudioServer.get_bus_index(&"SFX")
	assert_gt(idx, 0, "szyna SFX istnieje")
	assert_almost_eq(AudioServer.get_bus_volume_db(idx), linear_to_db(0.5), 0.01)
	Settings.set_value(&"volume_sfx", 0.0)
	assert_true(AudioServer.is_bus_mute(idx))


func test_persist_immediately() -> void:
	Settings.persist = true
	Settings.set_value(&"tutorial_skip", true)
	Settings.set_value(&"intro_seen", true)
	Settings.set_value(&"circle", 2)
	assert_true(FileAccess.file_exists(test_cfg), "zapis od razu")
	Settings.reset()
	assert_true(Settings.load_settings())
	assert_true(Settings.tutorial_skip)
	assert_true(Settings.intro_seen)
	assert_eq(Settings.circle, 2)
	assert_false(Settings.content_warning_seen)


func test_circle_select_bounds() -> void:
	Meta.circle_unlocked = 3
	GameAPI.start_life({"seed": 1})
	GameAPI.end_life(&"test")
	var sel: Array = GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == &"select_circle")
	assert_eq(sel.map(func(a: Dictionary) -> int: return int(a["params"]["circle"])), [1, 2, 3])
	assert_eq(GameAPI.next_circle(), 3, "domyslnie najwyzszy odblokowany (D133)")
	assert_true(bool(GameAPI.decide({"id": "select_circle", "params": {"circle": 2}})["ok"]))
	assert_eq(Settings.circle, 2)
	assert_eq(GameAPI.next_circle(), 2)
	assert_eq(rec.of("circle_selected")[0], {"circle": 2, "unlocked": 3})
	assert_eq(GameAPI.decide({"id": "select_circle", "params": {"circle": 4}})["reason"], "not_available")
	GameAPI.decide({"id": "begin_life"})
	assert_eq(Run.circle, 2, "zycie na wybranym Kregu")
	GameAPI.end_life(&"test")
	Meta.circle_unlocked = 1
	assert_eq(GameAPI.next_circle(), 1, "wybor powyzej odblokowanego = najwyzszy")


## Q-266: proces z testu/sondy albo --sim nie zapisuje prawdziwego pliku gracza (nawet przy persist = true).
func test_test_process_never_writes_player_file() -> void:
	assert_true(Settings.is_test_args(PackedStringArray(["--path", ".", "res://tests/scenes/m7_screens_probe.tscn"])))
	assert_true(Settings.is_test_args(PackedStringArray(["--path", ".", "tests/scenes/cellar_state_probe.tscn"])))
	assert_true(Settings.is_test_args(PackedStringArray(["-s", "tests/run.gd"])))
	assert_true(Settings.is_test_args(PackedStringArray(["--", "--sim", "--seed=1"])))
	assert_true(Settings.is_test_args(PackedStringArray(["C:\\game\\tests\\scenes\\x_probe.tscn"])))
	assert_false(Settings.is_test_args(PackedStringArray(["--path", ".", "res://scenes/main/main.tscn"])))
	assert_false(Settings.is_test_args(PackedStringArray([])))
	assert_true(Settings.test_process, "ten proces (GUT) jest testowy")
	var old_path := Settings.path
	Settings.path = Settings.PATH
	assert_false(Settings.save_settings(), "plik gracza nie jest nadpisywany z testu")
	Settings.path = old_path
