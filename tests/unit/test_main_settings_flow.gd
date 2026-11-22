extends GutTest
# Q-228 (a): main.gd → _on_settings_changed reaguje tylko na flagi przeplywu startu (content_warning_seen,
# intro_seen) ustawione na true. Ustawienia tekstowe / liczbowe (scale_mode "integer", locale, window_size,
# glosnosci) nie moga rzucac bledu bool("integer") ani ruszac przeplywu.

const TMP := preload("res://tests/tmp_paths.gd")

const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const MainScript := preload("res://scripts/main/main.gd")

var _old_path: String
var _old_persist: bool


func before_each() -> void:
	_old_path = Settings.path
	_old_persist = Settings.persist
	Settings.path = TMP.path("test_settings_flow.cfg")
	Settings.persist = false
	Settings.reset()


func after_each() -> void:
	Settings.reset()
	Settings.apply()
	Settings.path = _old_path
	Settings.persist = _old_persist


func test_flow_flags_true() -> void:
	assert_eq(MainScript.start_flow_flag({"key": "content_warning_seen", "value": true}), &"content_warning_seen")
	assert_eq(MainScript.start_flow_flag({"key": "intro_seen", "value": true}), &"intro_seen")


func test_flow_flags_false_ignored() -> void:
	assert_eq(MainScript.start_flow_flag({"key": "content_warning_seen", "value": false}), &"")
	assert_eq(MainScript.start_flow_flag({"key": "intro_seen", "value": false}), &"")


func test_text_and_number_values_ignored() -> void:
	assert_eq(MainScript.start_flow_flag({"key": "scale_mode", "value": "integer"}), &"")
	assert_eq(MainScript.start_flow_flag({"key": "locale", "value": "pl"}), &"")
	assert_eq(MainScript.start_flow_flag({"key": "window_size", "value": "1280x720"}), &"")
	assert_eq(MainScript.start_flow_flag({"key": "volume_music", "value": 0.5}), &"")
	assert_eq(MainScript.start_flow_flag({"key": "intro_seen", "value": "true"}), &"", "tylko prawdziwy bool")
	assert_eq(MainScript.start_flow_flag({"key": "reduce_motion", "value": true}), &"", "inne flagi bool – bez przeplywu")
	assert_eq(MainScript.start_flow_flag({}), &"")


func test_every_settings_change_payload_is_safe() -> void:
	# Prawdziwe payloady settings_changed z Settings.set_value dla kazdego klucza tekstowego.
	var rec := Recorder.new(["settings_changed"])
	Settings.set_value(&"window_size", "1280x720")
	Settings.set_value(&"locale", "pl")
	Settings.set_value(&"scale_mode", &"integer")
	Settings.set_value(&"volume_sfx", 0.25)
	var got := rec.of("settings_changed")
	rec.stop()
	assert_eq(got.size(), 4)
	for p: Dictionary in got:
		assert_eq(MainScript.start_flow_flag(p), &"", str(p))
