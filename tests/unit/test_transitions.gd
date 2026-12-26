extends GutTest
# Przejscia sal i pieter (FloorMoves, pole PhaseSystem.moves): zdarzenia, pauza piasku, pomijanie, zapis, brak wplywu
# na bieg.

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const Recorder := preload("res://tests/fixtures/event_recorder.gd")
const Moves := preload("res://scripts/systems/floor_moves.gd")
const NAMES := ["wave_paid", "room_transition", "break_started", "horde_ready", "floor_descended", "floor_transition",
	"floor_entered", "transition_ended"]
const HOLD := {"phase.transitions.floor.pauses_sand": true}

var rec: RefCounted


func before_each() -> void:
	Flow.start(HOLD)
	rec = Recorder.new(NAMES)


func after_each() -> void:
	rec.call(&"stop")
	Flow.stop()


func _of(n: String) -> Array:
	return rec.call(&"of", n)


func _snap() -> Dictionary:
	return GameAPI.snapshot()["run"]["phase"]


func _descend() -> void:
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_true(Flow.act(&"descend_floor"))


func test_room_transition_between_rooms() -> void:
	assert_eq([_snap()["room"], _snap()["rooms_on_floor"]], [1, 4])
	assert_true(Flow.until(PhaseSystem.HORDE_READY))
	var p: Dictionary = _of("room_transition")[0]
	assert_eq([p["from"], p["to"], p["room"], p["rooms"], p["depth"]], [1, 2, 2, 4, 1])
	assert_true(Moves.DIRS.has(str(p["dir"])))
	assert_gt(float(p["seconds"]), 0.0)
	assert_false(bool(p["pauses"]))
	assert_false(Hourglass.is_paused(), "zmiana sali nie zatrzymuje piasku")
	assert_eq(_snap()["room"], 2)
	assert_true(Flow.until(PhaseSystem.OFFER))
	assert_eq(_of("room_transition").size(), 1, "do decyzji gracz stoi w tej samej sali")
	assert_true(Flow.act(&"stay_floor"))
	assert_eq(_of("room_transition")[1]["to"], 3)


func test_room_dirs_never_turn_back() -> void:
	var back := {"left": "right", "right": "left", "up": "down", "down": "up"}
	for depth in range(1, 5):
		for room in range(1, 12):
			assert_ne(Moves.room_dir(depth, room + 1), str(back[Moves.room_dir(depth, room)]))


func test_floor_transition_pauses_then_ends_alone() -> void:
	_descend()
	var p: Dictionary = _of("floor_transition")[0]
	assert_eq([p["from_depth"], p["to_depth"], p["pauses"]], [1, 2, true])
	assert_ne(tr(str(p["name"])), str(p["name"]), "nazwa pietra to klucz z strings.csv")
	assert_true(Hourglass.is_paused_by(Hourglass.PAUSE_TRANSITION))
	assert_eq([_snap()["room"], _snap()["depth"]], [1, 2])
	assert_eq(str(_snap()["transition"]["kind"]), "floor")
	var sand := Run.sand_ticks
	var n := DB.balance.s_to_ticks(Moves.seconds(Moves.FLOOR))
	GameAPI.advance(n - 1)
	assert_true(Hourglass.is_paused())
	GameAPI.advance(1)
	assert_false(Hourglass.is_paused())
	assert_eq(Run.sand_ticks, sand, "piasek stal cale przejscie")
	assert_eq(_of("transition_ended"), [{"kind": "floor", "skipped": false, "left_s": 0.0}])
	GameAPI.advance(1)
	assert_lt(Run.sand_ticks, sand)


func test_descend_event_order() -> void:
	_descend()
	var names: Array = (rec.get(&"events") as Array).map(func(e: Dictionary) -> String: return String(e["e"]))
	assert_eq(names.slice(-3), ["floor_descended", "floor_transition", "floor_entered"])


func test_skip_action() -> void:
	assert_true(Flow.action(&"skip_transition").is_empty(), "poza przejsciem akcji nie ma")
	assert_false(Flow.act(&"skip_transition"))
	_descend()
	assert_true(Flow.act(&"skip_transition"))
	assert_false(Hourglass.is_paused())
	assert_true(bool(_of("transition_ended")[0]["skipped"]))
	assert_false(Flow.act(&"skip_transition"))
	assert_eq(Run.phase.phase, PhaseSystem.PREP_START)


func test_start_wave_ends_transition() -> void:
	_descend()
	assert_true(Flow.act(&"start_wave"))
	assert_false(Hourglass.is_paused())
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)


func test_menu_holds_countdown_and_life_end_clears() -> void:
	_descend()
	var left := Run.phase.moves.left_ticks
	assert_true(Flow.act(&"open_menu"))
	GameAPI.advance(left * 2)
	assert_eq(Run.phase.moves.left_ticks, left)
	assert_true(Flow.act(&"abandon_run"))
	assert_false(Hourglass.is_paused())


## Nazwy z data/floors.json: kazde pietro inna, ostatnie pietro zycia zawsze ta sama, glebiej = ostatnia z listy.
func test_floor_names() -> void:
	var keys: Array = DB.floors["name_keys"]
	var bottom := str(DB.floors["bottom_name_key"])
	DB.balance.override("phase.depths", keys.size() + 3)
	for i in keys.size():
		assert_eq(Moves.name_key(i + 1), str(keys[i]))
	assert_eq(Moves.name_key(keys.size() + 1), str(keys.back()))
	assert_eq(Moves.name_key(keys.size() + 3), bottom)
	var locale := TranslationServer.get_locale()
	for lang: String in ["en", "pl"]:
		TranslationServer.set_locale(lang)
		var seen: Dictionary = {}
		for k: String in keys + [bottom]:
			var text := String(TranslationServer.translate(k))
			assert_ne(text, k, "%s: brak %s" % [lang, k])
			seen[text] = true
		assert_eq(seen.size(), keys.size() + 1, "nazwy sie nie powtarzaja")
	TranslationServer.set_locale(locale)


func test_save_mid_transition() -> void:
	_descend()
	GameAPI.advance(5)
	assert_eq(GameAPI.run_save_block(), &"", "wyjscie w trakcie przejscia zapisuje")
	var before := JSON.stringify(Run.snapshot())
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_eq(JSON.stringify(Run.snapshot()), before)
	GameAPI.advance(Run.phase.moves.left_ticks)
	assert_false(Hourglass.is_paused(), "pauza po wczytaniu sama sie konczy")


## Ten sam bieg z pauza i bez niej: czas, waluty i fale identyczne.
func test_no_effect_on_run() -> void:
	var got: Array = []
	for on: bool in [true, false]:
		Flow.stop()
		Flow.start({"phase.transitions.floor.pauses_sand": on})
		_descend()
		if on:
			GameAPI.advance(Run.phase.moves.left_ticks)
		assert_true(Flow.until(PhaseSystem.HORDE_READY))
		got.append([Run.sand_ticks, Run.life_time_ticks, Run.blood, Run.souls, Run.scrap, Run.chute.waves, Rng.state()])
	assert_eq(got[0], got[1])
