extends GutTest
# Dzwieki pulapek (25.12.2026): limity glosow (max_voices, grupy), gap_ms, szyna Machines pod SFX, dzwiek zalezny od
# pola zdarzenia i od stojacej pulapki (with_trap).

const Ability := preload("res://tests/fixtures/ability_flow.gd")
const PATH := "res://__test_voice.wav"
const LEN_S := 1.0

var hub: AudioHub


func before_each() -> void:
	DB.reload()
	hub = AudioHub.new()
	add_child_autofree(hub)
	var wav := AudioStreamWAV.new()
	wav.mix_rate = 8000
	var bytes := PackedByteArray()
	bytes.resize(int(wav.mix_rate * LEN_S))
	wav.data = bytes
	hub.set(&"_streams", {PATH: wav})


func after_each() -> void:
	if Run.is_alive:
		Ability.stop()
	DB.reload()


func _sound(id: String, extra: Dictionary = {}) -> void:
	var entry := {"file": PATH, "bus": "SFX", "gap_ms": 0, "pitch_var": 0.0}
	(DB.audio["sounds"] as Dictionary)[id] = entry.merged(extra, true)


func test_max_voices_per_sound() -> void:
	_sound("zz_a", {"max_voices": 2})
	assert_true(hub.play_sound("zz_a"))
	assert_true(hub.play_sound("zz_a"), "gap_ms 0 – bez odstepu")
	assert_false(hub.play_sound("zz_a"), "trzeci naraz nie gra")
	assert_eq([hub.crowded, hub.throttled, hub.voices("id", "zz_a")], [1, 0, 2])
	var later := Time.get_ticks_msec() + ceili(LEN_S * 1000.0) + 1
	assert_eq(hub.voices("id", "zz_a", later), 0, "po dlugosci pliku glos jest wolny")
	AudioHub.stop("zz_a")
	assert_true(hub.play_sound("zz_a"), "uciety zwalnia glos")


func test_group_limit_is_shared() -> void:
	DB.audio["groups"] = {"zz": {"max_voices": 3}}
	for i in 5:
		_sound("zz_%d" % i, {"group": "zz"})
	_sound("zz_other")
	var ok := range(5).map(func(i: int) -> bool: return hub.play_sound("zz_%d" % i))
	assert_eq(ok, [true, true, true, false, false])
	assert_true(hub.play_sound("zz_other"), "dzwiek spoza grupy gra")


func test_gap_ms_replaces_throttle() -> void:
	_sound("zz_gap", {"gap_ms": 60000})
	assert_true(hub.play_sound("zz_gap"))
	assert_false(hub.play_sound("zz_gap"))
	assert_eq(hub.throttled, 1)


func test_machines_bus_goes_through_sfx() -> void:
	var idx := AudioServer.get_bus_index(&"Machines")
	assert_gt(idx, AudioServer.get_bus_index(&"SFX"), "szyna istnieje, za SFX")
	assert_eq(AudioServer.get_bus_send(idx), &"SFX")
	assert_almost_eq(AudioServer.get_bus_volume_db(idx),
		float(DB.audio["bus_setup"]["Machines"]["volume_db"]), 0.01)


## Kazda grupa uzyta w dzwiekach ma limit, a pola limitow sa dodatnie.
func test_audio_json_groups_known() -> void:
	var groups: Dictionary = DB.audio["groups"]
	for id: String in DB.audio["sounds"]:
		var s: Dictionary = DB.audio["sounds"][id]
		assert_true(not s.has("group") or groups.has(s["group"]), "%s: grupa %s" % [id, s.get("group")])
		assert_gte(int(s.get("max_voices", 1)), 1, id)


func test_sound_by_event_field() -> void:
	DB.audio["triggers"]["trap_ability_cast"] = {"by": "trap", "map": {"salt_pump": "zz_salt"}}
	assert_eq(AudioHub.resolve(&"trap_ability_cast", {"trap": "salt_pump"}), ["zz_salt"])
	assert_eq(AudioHub.resolve(&"trap_ability_cast", {"trap": "horn_crusher"}), [], "pulapka bez wpisu – cisza")


func test_with_trap_needs_working_trap() -> void:
	DB.audio["triggers"]["enemy_killed"] = [{"with_trap": "sin_archive", "sound": "zz_file"}]
	assert_eq(AudioHub.resolve(&"enemy_killed", {}), [], "poza zyciem")
	Ability.start("sin_archive")
	Ability.build(["salt_pump"])
	assert_eq(AudioHub.resolve(&"enemy_killed", {}), [], "nie stoi")
	var m: MachineSystem.MachineInst = Ability.build(["sin_archive", "salt_pump"])[0]
	assert_eq(AudioHub.resolve(&"enemy_killed", {}), ["zz_file"])
	m.state = MachineSystem.BROKEN
	assert_true(MachineHealth.is_broken(m))
	assert_eq(AudioHub.resolve(&"enemy_killed", {}), [], "zepsuta milczy")
