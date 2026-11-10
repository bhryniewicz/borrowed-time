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
