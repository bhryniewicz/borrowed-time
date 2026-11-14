extends GutTest
# Z18 (D211): czyste dźwięki (bez bitcrusha – brak „schodków” z przytrzymanych próbek), zamek tabliczki `ui_lock`,
# zegar tyka tylko w ostatnich `clock.tick_last_s` s piasku na szynie Clock, suwak „Zegar” = Settings.volume_clock.

const SFX_DIR := "res://assets/sfx/"
## Próg „głośnej” próbki (ok. −30 dBFS): ciche ogony wygaszania mają naturalnie powtórzone wartości 16-bit.
const LOUD := 1000


func before_each() -> void:
	Settings.reset()
	GameAPI.end_life(&"test")


func after_each() -> void:
	GameAPI.end_life(&"test")
	Settings.reset()
	Settings.apply()


func test_ui_lock_and_clock_bus_in_audio_json() -> void:
	var sounds: Dictionary = DB.audio["sounds"]
	assert_true(sounds.has("ui_lock"), "Z15/Z18: dźwięk zamka tabliczki")
	assert_true(ResourceLoader.exists(str(sounds["ui_lock"]["file"])))
	assert_has(DB.audio["buses"], "Clock")
	assert_eq(str(sounds["tick"]["bus"]), "Clock", "tykanie na szynie Zegara")
	assert_almost_eq(float(DB.audio["clock"]["tick_last_s"]), 30.0, 0.001, "ROBOCZE: ostatnie 30 s")


func test_clock_only_in_last_seconds() -> void:
	GameAPI.start_life({"seed": 3})
	var last := float(DB.audio["clock"]["tick_last_s"])
	Run.sand_ticks = DB.balance.s_to_ticks(last + 60.0)
	assert_false(AudioHub.clock_audible(), "dużo piasku – zegar cicho")
	Run.sand_ticks = DB.balance.s_to_ticks(last - 1.0)
	assert_true(AudioHub.clock_audible(), "ostatnie 30 s – zegar tyka")


func test_clock_volume_setting_drives_bus() -> void:
	AudioHub.ensure_buses()
	assert_true(Settings.KEYS.has(&"volume_clock"))
	Settings.persist = false
	Settings.set_value(&"volume_clock", 0.0)
	var idx := AudioServer.get_bus_index(&"Clock")
	assert_gt(idx, -1)
	assert_true(AudioServer.is_bus_mute(idx), "Zegar 0% = cisza")


## Bitcrush (przytrzymanie próbki ×2–3) zostawiał serie identycznych niezerowych próbek – czysty dźwięk
## ich nie ma.
func test_no_bitcrushed_files() -> void:
	for f in DirAccess.get_files_at(SFX_DIR):
		if not f.ends_with(".wav"):
			continue
		var bytes := FileAccess.get_file_as_bytes(SFX_DIR + f)
		var n := (bytes.size() - 44) / 2
		var same := 0
		var prev := 0
		for i in range(0, n):
			var v := bytes.decode_s16(44 + i * 2)
			if v == prev and absi(v) > LOUD:
				same += 1
			prev = v
		assert_lt(float(same) / maxf(1.0, n), 0.02, "%s: brak schodków bitcrusha" % f)
