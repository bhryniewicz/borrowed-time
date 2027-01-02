extends GutTest
# 01.01.2027 (autor: „dodaj do wszystkich rzeczy dzwieki”, soundtrack): kazdy klucz dzwieku uzyty w kodzie ma wpis
# i plik, nowe zdarzenia maja dzwiek, muzyka idzie za faza gry (phase_music) i przenika plynnie.

const Calm := preload("res://tests/fixtures/calm.gd")
const Pool := preload("res://scripts/systems/boss_pool.gd")
const CODE_DIRS: Array[String] = ["res://scripts/ui", "res://scripts/main"]
## Stale z id dzwieku: SOUND*, SND*, SFX* = "id" oraz tablice / slowniki takich stalych (lancuchy w nawiasach).
const CONST_RE := "(?m)^const (?:SOUND|SND|SFX)[A-Z0-9_]*(?:: [A-Za-z\\[\\]]+)? *:?= *(.+)$"

var hub: AudioHub


func before_each() -> void:
	Calm.apply()
	Settings.reset()
	hub = AudioHub.new()
	add_child_autofree(hub)


func after_each() -> void:
	if Run.is_alive:
		GameAPI.end_life(&"test")
	Settings.reset()
	Settings.apply()
	DB.reload()


func _gd_files(dir: String, out: Array[String]) -> void:
	for f in DirAccess.get_files_at(dir):
		if f.ends_with(".gd"):
			out.append(dir.path_join(f))
	for d in DirAccess.get_directories_at(dir):
		_gd_files(dir.path_join(d), out)


## Id dzwiekow wolanych wprost: AudioHub.play("id"), AudioHub.stop("id"), AudioHub.set_loop("id").
func _called_ids() -> Dictionary:
	var call_re := RegEx.create_from_string("AudioHub\\.(?:play|stop|set_loop)\\(\\s*\"([a-z0-9_]+)\"")
	var const_re := RegEx.create_from_string(CONST_RE)
	var str_re := RegEx.create_from_string("\"([a-z0-9_]+)\"")
	var sounds: Dictionary = DB.audio["sounds"]
	var out := {}
	var files: Array[String] = []
	for dir in CODE_DIRS:
		_gd_files(dir, files)
	for path in files:
		var text := FileAccess.get_file_as_string(path)
		for m in call_re.search_all(text):
			out[m.get_string(1)] = path
		# Stale: literal bedacy znanym id (tablice, slowniki) albo stala z samym literalem – wtedy musi byc znany.
		for c in const_re.search_all(text):
			var value := c.get_string(1).get_slice("#", 0).strip_edges()
			var found := str_re.search_all(value)
			for m2 in found:
				if sounds.has(m2.get_string(1)) or (found.size() == 1 and value.begins_with("\"")):
					out[m2.get_string(1)] = path
	return out


func test_every_sound_key_used_in_code_has_a_file() -> void:
	var sounds: Dictionary = DB.audio["sounds"]
	var used := _called_ids()
	assert_gt(used.size(), 30, "skan kodu cos znalazl")
	for id: String in used:
		# Odtwarzacze automatu (ReelSfx) graja wpis z koncowka zestawu, gdy jest (audio.json -> reel_set).
		var key := id if sounds.has(id) else "%s_%s" % [id, DB.audio.get("reel_set", "")]
		assert_true(sounds.has(key), "%s (%s): brak wpisu w audio.json" % [id, used[id]])
		if sounds.has(key):
			var file := str(sounds[key].get("file", ""))
			assert_true(ResourceLoader.exists(file), "%s (%s): brak pliku %s" % [id, used[id], file])


func test_every_trigger_sound_has_a_file() -> void:
	var sounds: Dictionary = DB.audio["sounds"]
	for ev: String in DB.audio["triggers"]:
		for id in DB.audio_trigger_sounds(DB.audio["triggers"][ev]):
			assert_true(ResourceLoader.exists(str(sounds[id].get("file", ""))), "%s -> %s" % [ev, id])


## 02.01.2027: trzej nowi bossowie – chór demonów na wejście i na zapowiedź, własny dźwięk każdej umiejętności.
func test_new_bosses_have_demon_choirs() -> void:
	var sounds: Dictionary = DB.audio["sounds"]
	var fired := {"storm_wraith": ["discharge", "boss_discharge"], "chain_brute": ["floor_slam", "boss_floor_slam"],
		"censer_priest": ["censer_swung", "boss_censer_swing"]}
	for boss: String in fired:
		assert_false(Pool.info(boss).is_empty(), "boss %s w danych" % boss)
		var enter := AudioHub.resolve(&"boss_started", Pool.info(boss).merged({"kind": "main"}))
		assert_eq(enter, ["boss_enter", "boss_choir_%s" % boss], "wejście %s" % boss)
		var ability: String = fired[boss][0]
		assert_eq(AudioHub.resolve(&"boss_ability_announced", {"boss": boss, "ability": ability, "lead_s": 3.0}),
			["boss_warn", "boss_choir_call_%s" % boss], "zapowiedź %s" % boss)
		assert_eq(AudioHub.resolve(&"boss_ability_fired", {"boss": boss, "ability": ability}), [fired[boss][1]])
		for id: String in ["boss_choir_%s" % boss, "boss_choir_call_%s" % boss, fired[boss][1]]:
			assert_true(sounds.has(id), "wpis %s" % id)
			assert_true(ResourceLoader.exists(str(sounds[id]["file"])), "plik %s" % id)
			assert_true(sounds[id].has("volume_db"), "głośność %s w danych" % id)
	assert_eq(AudioHub.resolve(&"boss_ability_announced", {"boss": "iron_stoker", "ability": "grate_opened"}),
		["boss_warn"], "starzy bossowie bez chóru")


func test_new_events_have_sounds() -> void:
	assert_eq(AudioHub.resolve(&"boss_started", {"kind": "main"}), ["boss_enter"])
	assert_eq(AudioHub.resolve(&"boss_hit", {}), ["boss_hit"])
	assert_eq(AudioHub.resolve(&"boss_killed", {}), ["boss_die"])
	assert_eq(AudioHub.resolve(&"boss_ability_fired", {"boss": "iron_stoker", "ability": "grate_opened"}),
		["boss_grate_open"])
	assert_eq(AudioHub.resolve(&"boss_ability_fired", {"boss": "x", "ability": "cos_nowego"}), ["boss_ability"])
	assert_eq(AudioHub.resolve(&"boss_shield_changed", {"on": true}), ["boss_shield_on"])
	assert_eq(AudioHub.resolve(&"boss_shield_changed", {"on": false}), ["boss_shield_off"])
	assert_eq(AudioHub.resolve(&"encounter_opened", {"kind": "crystal"}), ["enc_fence"])
	assert_eq(AudioHub.resolve(&"encounter_opened", {"kind": "clockmaker"}), ["enc_clockmaker"])
	assert_eq(AudioHub.resolve(&"encounter_resolved", {"kind": "gift"}), [], "dobre eventy maja wlasny dzwiek odbioru")
	assert_eq(AudioHub.resolve(&"encounter_resolved", {"kind": "saboteur"}), ["enc_bad_resolve"])
	assert_eq(AudioHub.resolve(&"wave_cleared", {}), ["wave_clear"])
	assert_has(AudioHub.resolve(&"wave_started", {}), "wave_start")
	assert_eq(AudioHub.resolve(&"sand_out", {}), ["sand_out"])
	assert_true(ResourceLoader.exists(str(DB.audio["sounds"]["sand_out"]["file"])), "koniec czasu ma plik")


func test_every_boss_ability_event_is_mapped() -> void:
	var spec: Dictionary = DB.audio["triggers"]["boss_ability_fired"]
	var re := RegEx.create_from_string("ctx\\.emit\\.call\\(\"([a-z_0-9]+)\"")
	var n := 0
	for f in DirAccess.get_files_at("res://scripts/systems/boss_abilities"):
		if not f.ends_with(".gd") or f.begins_with("_"):
			continue
		for m in re.search_all(FileAccess.get_file_as_string("res://scripts/systems/boss_abilities".path_join(f))):
			if not EventBus.has_signal(StringName(m.get_string(1))):
				n += 1
				assert_true((spec["map"] as Dictionary).has(m.get_string(1)), "%s: %s" % [f, m.get_string(1)])
	assert_gt(n, 15)


func test_music_loops_exist_and_loop() -> void:
	var pm: Dictionary = DB.audio["phase_music"]
	var ids: Array = (pm["phases"] as Dictionary).values() + [pm["boss"], DB.audio["screen_music"]["main_menu"]]
	for id: String in ids:
		assert_true((DB.audio["music"] as Dictionary).has(id), id)
		var s := load(str(DB.audio["music"][id]["file"])) as AudioStreamOggVorbis
		assert_not_null(s, id)
		assert_true(s.loop, "%s zapetlony w imporcie" % id)
		assert_between(s.get_length(), 60.0, 120.0, "%s: 60–120 s" % id)
	for ph: String in pm["phases"]:
		assert_true(EventBus.has_signal(&"phase_changed") and ph != "", ph)


func test_phase_track_is_pure() -> void:
	assert_eq(AudioHub.phase_track("prep_start", false), "prep_loop")
	assert_eq(AudioHub.phase_track("wave", false), "battle_loop")
	assert_eq(AudioHub.phase_track("horde", true), "boss_loop")
	assert_eq(AudioHub.phase_track("shop", true), "event_loop", "boss liczy sie tylko w fazach walki")
	assert_eq(AudioHub.phase_track("encounter", false), "event_loop")
	assert_eq(AudioHub.phase_track("nie_ma_takiej", false), "", "faza bez wpisu – bez zmian")
	assert_true(AudioHub.is_game_music("cellar_loop") and AudioHub.is_game_music("boss_loop"))
	assert_false(AudioHub.is_game_music("menu_loop") or AudioHub.is_game_music("silence"))


func test_music_follows_the_phase_only_in_game() -> void:
	GameAPI.start_life({"seed": 5})
	EventBus.emit(&"screen_changed", {"id": "main_menu", "from": "", "depth": 1})
	EventBus.emit(&"phase_changed", {"phase": "wave"})
	hub._process(0.0)
	assert_eq(hub.music_id, "menu_loop", "w menu faza niczego nie zmienia")
	EventBus.emit(&"screen_changed", {"id": "cellar", "from": "main_menu", "depth": 1})
	assert_eq(hub.music_id, AudioHub.phase_track(String(Run.phase.phase), false), "wejscie do gry – od razu petla fazy")
	Run.phase.phase = &"wave"
	EventBus.emit(&"phase_changed", {"phase": "wave"})
	assert_ne(hub.music_id, "battle_loop", "rozstrzygane raz na klatke")
	hub._process(0.0)
	assert_eq(hub.music_id, "battle_loop")
	Run.phase.phase = &"encounter"
	EventBus.emit(&"phase_changed", {"phase": "encounter"})
	hub._process(0.0)
	assert_eq(hub.music_id, "event_loop")


func test_crossfade_is_smooth_and_ends_at_the_track_volume() -> void:
	var total := float(DB.balance.get_value("audio.crossfade_s", 0.0))
	assert_gt(total, 0.5)
	hub.play_music("prep_loop")
	var last := AudioHub.MUTE_DB
	var rises := 0
	for i in 10:
		hub._process(total / 10.0 - 0.001)
		var now := float(hub.get(&"_music_db"))
		rises += 1 if now > last else 0
		last = now
	assert_gte(rises, 9, "glosnosc rosnie w kazdym kroku – bez skokow")
	hub._process(0.1)
	assert_almost_eq((hub.get(&"_music") as AudioStreamPlayer).volume_db,
		float(DB.audio["music"]["prep_loop"]["volume_db"]), 0.01)
	for id: String in DB.audio["music"]:
		if id != "silence":
			assert_lt(float(DB.audio["music"][id]["volume_db"]), -6.0, "%s: muzyka ciszej od efektow" % id)


func test_event_music_plays_over_tab_beds() -> void:
	hub.play_music("event_loop")
	AudioHub.set_tab_bed("shop")
	for i in 100:
		hub._process(0.02)
	assert_almost_eq((hub.get(&"_music") as AudioStreamPlayer).volume_db,
		float(DB.audio["music"]["event_loop"]["volume_db"]), 0.01, "Sklep: petla eventow gra pod szeptami")
	hub.play_music("prep_loop")
	for i in 100:
		hub._process(0.02)
	assert_eq((hub.get(&"_music") as AudioStreamPlayer).volume_db, AudioHub.MUTE_DB, "inne petle tlo zakladki wycisza")
	AudioHub.set_tab_bed("")
