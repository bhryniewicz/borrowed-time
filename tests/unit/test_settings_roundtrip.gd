extends GutTest
# AC M9 #2: ustawienia (glosnosci, krew, ogranicz ruch, pelny ekran) przezywaja restart; szyny reaguja.

const SettingsScript := preload("res://scripts/autoload/settings.gd")

var _backup: Dictionary = {}


func before_each() -> void:
	_backup = {}
	for k: StringName in Settings.KEYS:
		_backup[k] = Settings.get(k)


func after_each() -> void:
	for k: StringName in _backup:
		Settings.set(k, _backup[k])
	Settings.apply()
	Settings.save_settings()


func test_uses_test_path_in_tests() -> void:
	assert_eq(Settings.path, Settings.TEST_PATH)


func test_roundtrip_after_restart() -> void:
	Settings.set_value(&"master_volume", 0.8)
	Settings.set_value(&"music_volume", 0.25)
	Settings.set_value(&"sfx_volume", 0.5)
	Settings.set_value(&"blood_full", false)
	Settings.set_value(&"reduce_motion", true)
	Settings.set_value(&"fullscreen", true)
	var fresh: Node = SettingsScript.new()
	fresh.path = Settings.path
	fresh.load_settings()
	assert_almost_eq(float(fresh.master_volume), 0.8, 0.0001)
	assert_almost_eq(float(fresh.music_volume), 0.25, 0.0001)
	assert_almost_eq(float(fresh.sfx_volume), 0.5, 0.0001)
	assert_false(fresh.blood_full)
	assert_true(fresh.reduce_motion)
	assert_true(fresh.fullscreen)
	fresh.free()


func test_legacy_volume_key_becomes_master() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "volume", 0.3)
	cfg.save(Settings.path)
	var fresh: Node = SettingsScript.new()
	fresh.path = Settings.path
	fresh.load_settings()
	assert_almost_eq(float(fresh.master_volume), 0.3, 0.0001)
	fresh.free()


func test_volumes_drive_buses() -> void:
	Settings.set_value(&"sfx_volume", 0.5)
	Settings.set_value(&"music_volume", 0.2)
	Settings.set_value(&"master_volume", 0.9)
	assert_almost_eq(AudioBuses.get_linear(AudioBuses.SFX), 0.5, 0.001)
	assert_almost_eq(AudioBuses.get_linear(AudioBuses.MUSIC), 0.2, 0.001)
	assert_almost_eq(AudioBuses.get_linear(AudioBuses.MASTER), 0.9, 0.001)
	Settings.set_value(&"sfx_volume", 0.0)
	assert_true(AudioServer.is_bus_mute(AudioServer.get_bus_index(AudioBuses.SFX)))


func test_buses_exist_and_send_to_master() -> void:
	AudioBuses.ensure()
	for b: StringName in [AudioBuses.MUSIC, AudioBuses.SFX]:
		var i := AudioServer.get_bus_index(b)
		assert_ne(i, -1, "szyna %s" % b)
		assert_eq(AudioServer.get_bus_send(i), AudioBuses.MASTER)


func test_unknown_key_rejected() -> void:
	Settings.set_value(&"nope", 1)
	assert_push_error("nieznany klucz")
