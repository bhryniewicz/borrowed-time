extends GutTest
# M12 §12: Audio (szkielet) – kazdy trigger wskazuje istniejacy dzwiek, pliki (ok) istnieja, brak pliku = cisza,
# throttling, glosnosci z Settings, audio nie rusza strumieni Rng gry.

const Calm := preload("res://tests/fixtures/calm.gd")

var hub: AudioHub


func before_each() -> void:
	Calm.apply()
	Settings.reset()
	hub = AudioHub.new()
	add_child_autofree(hub)


func after_each() -> void:
	Settings.reset()
	Settings.apply()
	DB.reset_overrides()


func test_every_trigger_maps_existing_sound() -> void:
	assert_false(DB.audio.is_empty(), "data/audio.json wczytany")
	var errs := DB.validate().filter(func(m: String) -> bool: return m.begins_with("audio.json"))
	assert_eq(errs, [])
	var sounds: Dictionary = DB.audio["sounds"]
	assert_gt(sounds.size(), 45)
	assert_true((DB.audio["music"] as Dictionary).has("cellar_loop"), "muzyka rozgrywki")
	for m: Resource in DB.all(&"machines"):
		assert_true(sounds.has("machine_%s_work" % m.get(&"id")), "dzwiek pracy %s" % m.get(&"id"))


func test_every_sound_file_exists() -> void:
	var missing := 0
	for id: String in DB.audio["sounds"]:
		var s: Dictionary = DB.audio["sounds"][id]
		if str(s.get("status", "")) == "missing":
			missing += 1
			continue
		assert_true(ResourceLoader.exists(str(s["file"])), "%s: %s" % [id, s["file"]])
	for id2: String in DB.audio["music"]:
		var m: Dictionary = DB.audio["music"][id2]
		if str(m.get("status", "")) != "missing" and id2 != "silence":
			assert_true(ResourceLoader.exists(str(m["file"])), "%s: %s" % [id2, m["file"]])
	assert_true(missing <= (DB.audio["sounds"] as Dictionary).size())
	gut.p("audio.json: %d dzwiekow czeka na pliki (status missing – Animator, Q-216)" % missing)


func test_resolve_mapping() -> void:
	assert_eq(AudioHub.resolve(&"machine_cycle_started", {"def": "salt_pump"}), ["machine_salt_pump_work"])
	assert_eq(AudioHub.resolve(&"victim_arrived", {"id": 1}), ["victim_fall"], "kazde spadanie slychac")
	assert_eq(AudioHub.resolve(&"currency_changed", {"currency": "blood", "source": "machine"}), ["loot_blood"])
	assert_eq(AudioHub.resolve(&"currency_changed", {"currency": "blood", "source": "build"}), [])
	assert_eq(AudioHub.resolve(&"machine_cycle_finished", {"def": "acid_vat"}), ["machine_acid_vat_hit"])
	assert_eq(AudioHub.resolve(&"victim_spared", {"trial": false}), ["machine_hit_spare"])
	assert_eq(AudioHub.resolve(&"victim_spared", {"trial": true}), [], "przeżyta Próba ma własną wygraną")
	assert_eq(AudioHub.resolve(&"trial_resolved", {"survived": true}), ["machine_trial_win"])
	assert_eq(AudioHub.resolve(&"trial_resolved", {"survived": false}), ["machine_trial_lose"])
	assert_eq(AudioHub.resolve(&"life_started", {}), [], "brak triggera = nic")


func test_missing_file_is_silent() -> void:
	(DB.audio["sounds"] as Dictionary)["zz_missing"] = {"file": "res://assets/sfx/zz_nope.wav", "bus": "SFX"}
	assert_false(hub.play_sound("zz_missing"))
	assert_false(hub.play_sound("unknown_id"))
	assert_eq(hub.silent, 2)
	assert_eq(hub.played, 0)
	DB.reload()


func test_throttle_same_id() -> void:
	var path := "res://__test_stream.wav"
	(DB.audio["sounds"] as Dictionary)["zz_test"] = {"file": path, "bus": "SFX", "volume_db": 0, "pitch_var": 0.05}
	hub.set(&"_streams", {path: AudioStreamWAV.new()})
	assert_true(hub.play_sound("zz_test"))
	assert_false(hub.play_sound("zz_test"), "drugi raz w < throttle_ms")
	assert_eq(hub.throttled, 1)
	DB.reload()


func test_volume_from_settings() -> void:
	Settings.set_value(&"volume_music", 0.25)
	var idx := AudioServer.get_bus_index(&"Music")
	assert_gt(idx, 0)
	assert_almost_eq(AudioServer.get_bus_volume_db(idx), linear_to_db(0.25), 0.01)


func test_no_rng_stream_used() -> void:
	Rng.set_seed(77)
	var before := JSON.stringify(Rng.state())
	var path := "res://__test_stream.wav"
	(DB.audio["sounds"] as Dictionary)["counter_buy"]["file"] = path
	hub.set(&"_streams", {path: AudioStreamWAV.new()})
	for i in 50:
		EventBus.emit(&"counter_bought", {"item": "discount"})
		hub.set(&"_last_ms", {})
	hub.play_music("cellar_loop")
	assert_gt(hub.played, 0)
	assert_eq(JSON.stringify(Rng.state()), before, "audio ma wlasny RNG – strumienie gry bez zmian")
	DB.reload()


func test_screen_music() -> void:
	EventBus.emit(&"screen_changed", {"id": "cellar", "from": "main_menu", "depth": 1})
	assert_eq(hub.music_id, "cellar_loop")
	EventBus.emit(&"screen_changed", {"id": "settings", "from": "cellar", "depth": 2})
	assert_eq(hub.music_id, "cellar_loop", "ekran bez wpisu – muzyka bez zmian")
	EventBus.emit(&"screen_changed", {"id": "main_menu", "from": "settings", "depth": 1})
	assert_eq(hub.music_id, "menu_loop", "01.01.2027: menu ma wlasna petle")
	EventBus.emit(&"screen_changed", {"id": "life_summary", "from": "cellar", "depth": 1})
	assert_eq(hub.music_id, "silence")
	assert_null((hub.get(&"_music") as AudioStreamPlayer).stream, "ekran bez muzyki – poprzednia zdjeta")


# --- bulgot Alembiku (24.12.2026): petla ekranu ------------------------------------------------------------

func test_alembic_bubble_follows_the_screen() -> void:
	const ID := "alembic_bubble_loop"
	GameAPI.start_life({"seed": 3})
	var al := AlembicTabScreen.new()
	add_child(al)
	assert_true(hub.is_loop_playing(ID), "gra od wejscia, bez gotowego naczynia")
	var n := hub.played
	AudioHub.set_loop(ID, true)
	assert_eq(hub.played, n, "druga prosba nie dubluje petli")
	EventBus.emit(&"menu_opened", {})
	assert_false(hub.is_loop_playing(ID), "menu – cisza")
	EventBus.emit(&"menu_closed", {})
	assert_true(hub.is_loop_playing(ID), "powrot z menu")
	al.free()
	assert_false(hub.is_loop_playing(ID), "wyjscie – cichnie")
	EventBus.emit(&"menu_closed", {})
	assert_false(hub.is_loop_playing(ID), "bez ekranu nie wraca")
	GameAPI.end_life(&"test")


# --- tla zakladek (24.12.2026): jedno tlo na ekranie, muzyka gry znika ---------------------------------------

func test_tab_beds_point_at_loops() -> void:
	var loops: Dictionary = (DB.audio["tab_beds"] as Dictionary)["loops"]
	for tab: StringName in PanelTabs.SCREENS:
		var id := str(loops.get(String(tab), ""))
		assert_true((DB.audio["sounds"] as Dictionary).has(id), "zakladka %s ma tlo" % tab)
		assert_true((DB.audio["loop_triggers"] as Dictionary).has(id), "tlo %s ma odtwarzacz petli" % id)
		var s := load(str(DB.audio["sounds"][id]["file"])) as AudioStreamWAV
		assert_eq(s.loop_mode, AudioStreamWAV.LOOP_FORWARD, "%s zapetlony w imporcie" % id)


func test_tab_bed_replaces_game_music() -> void:
	const FORGE := "forge_bed_loop"
	const WHISPER := "whisper_bed_loop"
	hub.play_music("cellar_loop")
	AudioHub.set_tab_bed("machines")
	assert_true(hub.is_loop_playing(FORGE), "MASZYNY – kuznia")
	for i in 40:
		hub._process(0.02)
	assert_eq(hub.music_duck(), 0.0, "muzyka gry wyciszona do zera")
	assert_eq((hub.get(&"_music") as AudioStreamPlayer).volume_db, AudioHub.MUTE_DB)
	assert_eq(hub.music_id, "cellar_loop", "muzyka gra dalej pod spodem")
	AudioHub.set_tab_bed("")
	AudioHub.set_tab_bed("shop")  # przelaczenie zakladki w jednej klatce (PanelTabs.open)
	assert_false(hub.is_loop_playing(FORGE), "poprzednie tlo cichnie")
	assert_true(hub.is_loop_playing(WHISPER), "SKLEP – szepty")
	hub._process(0.02)
	assert_eq(hub.music_duck(), 0.0, "przelaczenie nie wpuszcza muzyki")
	EventBus.emit(&"menu_opened", {})
	assert_false(hub.is_loop_playing(WHISPER), "menu – cisza")
	EventBus.emit(&"menu_closed", {})
	assert_true(hub.is_loop_playing(WHISPER), "powrot z menu")
	AudioHub.set_tab_bed("")
	assert_false(hub.is_loop_playing(WHISPER), "wyjscie – tlo cichnie")
	for i in 40:
		hub._process(0.02)
	assert_eq(hub.music_duck(), 1.0, "muzyka wraca")
	var target := float(DB.audio["music"]["cellar_loop"]["volume_db"])
	assert_almost_eq((hub.get(&"_music") as AudioStreamPlayer).volume_db, target, 0.01)
	EventBus.emit(&"menu_closed", {})
	assert_false(hub.is_loop_playing(WHISPER), "bez zakladki tlo nie wraca")


func test_alembic_tab_mutes_music_and_keeps_bubble() -> void:
	AudioHub.set_tab_bed("alembic")
	assert_true(hub.is_loop_playing("alembic_bubble_loop"))
	var n := hub.played
	AudioHub.set_loop("alembic_bubble_loop", true)  # AlembicTabScreen prosi o to samo
	assert_eq(hub.played, n, "bulgot nie dubluje sie")
	for i in 40:
		hub._process(0.02)
	assert_eq(hub.music_duck(), 0.0, "w Alembiku tylko bulgot")
	AudioHub.set_tab_bed("")
	assert_false(hub.is_loop_playing("alembic_bubble_loop"))


# --- Q-226: petla alarmu (osobny odtwarzacz poza pula) ------------------------------------------------------

func _loop_hub() -> AudioHub:
	var path := "res://__test_alarm_loop.wav"
	(DB.audio["sounds"] as Dictionary)["alarm_loop"]["file"] = path
	hub.set(&"_streams", {path: AudioStreamWAV.new()})
	return hub


func _enter_alarm() -> void:
	var threshold := float(DB.balance.get_value("hourglass.alarm_threshold_s", 30.0))
	var over := Run.sand_ticks - DB.balance.s_to_ticks(threshold - 1.0)
	Hourglass.remove_sand(over, &"test")


func test_alarm_loop_starts_and_stops_with_alarm() -> void:
	GameAPI.start_life({"seed": 3})
	var h := _loop_hub()
	var pool_before: int = (h.get(&"_pool") as Array).size()
	assert_false(h.is_loop_playing("alarm_loop"))
	_enter_alarm()
	assert_true(Hourglass.alarm)
	assert_true(h.is_loop_playing("alarm_loop"), "alarm_started -> petla gra")
	assert_eq((h.get(&"_pool") as Array).size(), pool_before, "petla poza pula SFX")
	Hourglass.add_sand(DB.balance.s_to_ticks(10.0), &"test")
	assert_false(Hourglass.alarm)
	assert_false(h.is_loop_playing("alarm_loop"), "alarm_ended -> cisza")
	GameAPI.end_life(&"test")
	DB.reload()


func test_alarm_loop_stops_in_pause_and_resumes() -> void:
	GameAPI.start_life({"seed": 3})
	var h := _loop_hub()
	_enter_alarm()
	assert_true(h.is_loop_playing("alarm_loop"))
	Hourglass.push_pause(&"menu")
	assert_false(h.is_loop_playing("alarm_loop"), "pauza -> cisza (jak tykanie)")
	Hourglass.pop_pause(&"menu")
	assert_true(h.is_loop_playing("alarm_loop"), "koniec pauzy, alarm trwa -> petla wraca")
	EventBus.emit(&"menu_opened", {"kind": "main", "source": "test"})
	assert_false(h.is_loop_playing("alarm_loop"), "menu -> cisza")
	GameAPI.end_life(&"test")
	DB.reload()


func test_alarm_loop_not_started_while_paused() -> void:
	GameAPI.start_life({"seed": 3})
	var h := _loop_hub()
	Hourglass.push_pause(&"shackles")
	_enter_alarm()
	assert_true(Hourglass.alarm)
	assert_false(h.is_loop_playing("alarm_loop"), "alarm w pauzie (Kajdany) – petla czeka")
	Hourglass.pop_pause(&"shackles")
	assert_true(h.is_loop_playing("alarm_loop"))
	GameAPI.end_life(&"test")
	DB.reload()


func test_alarm_loop_stops_on_death() -> void:
	GameAPI.start_life({"seed": 3})
	var h := _loop_hub()
	_enter_alarm()
	assert_true(h.is_loop_playing("alarm_loop"))
	GameAPI.end_life(&"sand_out")
	assert_false(Run.is_alive)
	assert_false(h.is_loop_playing("alarm_loop"), "life_ended -> cisza")
	EventBus.emit(&"pause_changed", {"paused": false, "reason": "test", "reasons": []})
	assert_false(h.is_loop_playing("alarm_loop"), "bez zycia recheck nie wlacza petli")
	DB.reload()


func test_quit_requested_releases_players() -> void:
	# Movie Maker: playbacki zatrzymane dopiero w _exit_tree zostaja w AudioServer (wyciek przy wyjsciu, 21.12.2026).
	hub.play_music("cellar_loop")
	assert_ne(hub.music_id, "")
	EventBus.quit_requested.emit({})
	assert_eq(hub.music_id, "", "quit_requested: muzyka zdjeta od razu")


## Autor 24.12.2026: dźwięk zapowiedzi bonusu tylko, gdy czaszki układają linię – na bębnie, który ją domyka.
func test_bonus_announce_only_on_line() -> void:
	var sym := ReelSystem.bonus_trigger_sym()
	var n := ReelSystem.cols()
	var stop_for := func(cells: Array, extra: Dictionary) -> int:
		var g: Array = []
		g.resize(n * ReelSystem.rows())
		g.fill("")
		for i: int in cells:
			g[i] = sym
		var wins := ReelSystem.wins_for(g)
		var hit := ReelSystem.bonus_triggered_by(wins)
		return ReelSfx.bonus_line_stop({"grid": g, "wins": wins, "bonus_triggered": hit,
			"trigger_sym": sym if hit else ""}.merged(extra), n)
	assert_eq(stop_for.call([], {}), -1, "bez czaszek")
	assert_eq(stop_for.call([0], {}), -1, "jedna czaszka – cisza")
	assert_eq(stop_for.call([0, 4], {}), -1, "dwie na linii – cisza")
	assert_eq(stop_for.call([0, 4, 5], {}), -1, "czaszka na każdym bębnie, ale nie w linii – cisza")
	var lines := ReelSystem.line_defs()
	assert_gt(lines.size(), 0)
	for cells: Array in lines:
		var last: int = cells.map(func(i: int) -> int: return i % n).max()
		assert_eq(stop_for.call(cells, {}), last, "linia %s – bęben domykający" % [cells])
	assert_eq(stop_for.call(lines[0], {"respin": true, "respin_reel": 1}), 1, "Cofnij bęben – cofany")
	assert_not_null(ReelSfx.entry(ReelSfx.SND_BONUS_LINE))
