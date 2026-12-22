# Zrzuty kontrolne M11 (Grafik): wybór postaci, plansza odblokowania, wybór Paktu – NA PRAWDZIWYM STANIE: gra
# (main.tscn) + Meta ustawiona przed startem (jak testy GUT M11) + akcje GameAPI (`next_life`, `debug_end_life`).
# Użycie: godot --path . res://tests/scenes/m11_screens_probe.tscn --write-movie <out>.png --fixed-fps 5 \
#   --quit-after 12 -- --state=<stan> [--locale=pl] [--motion=reduced]
# Stany: select (3 odblokowane, zaznaczony Rzeźnik), select_penitent (wzorzec v6 odblokowanej), select_gambler
#   (zablokowany, ANY ONE OF – wzorzec v6 zablokowanej), select_clockmaker (zablokowany, 1 cel), select_clockmaker_open
#   (odblokowany – plus/minus, Q-212), select_first (Skazaniec), unlock (po 2. życiu – THE BUTCHER),
#   unlock_two (dwie plansze naraz – pierwsza), pact (Krąg V, 3 wyryte – nic nie wybrane), pact_flesh (wybrany
#   Pakt Ciała), pact_none (NO PACT), pact_two (2 wyryte – karty na środku).
extends Node

const MAIN := preload("res://scenes/main/main.tscn")

var _state := "select"


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.begins_with("--state="):
			_state = a.get_slice("=", 1)
		elif a.begins_with("--locale="):
			TranslationServer.set_locale(a.get_slice("=", 1))
		elif a == "--motion=reduced":
			Settings.reduce_motion = true
	# M12: bez ostrzeżenia i intro (świeży HOME), bez zapisu ustawień
	Settings.persist = false
	Settings.content_warning_seen = true
	Settings.intro_seen = true
	Settings.tutorial_skip = true  # D250: samouczek modalny przykrywał zrzut
	Save.enabled = false
	Meta.reset()
	Meta.tutorial_flags = {}
	_setup_meta()
	add_child(MAIN.instantiate())
	_after.call_deferred()


func _setup_meta() -> void:
	Meta.scars = 34
	Meta.best_years = 23
	Meta.best_life_s = 372
	match _state:
		"unlock":
			Meta.lives_played = 1
		"unlock_two":
			Meta.lives_played = 3
			Meta.characters_unlocked = [&"condemned"] as Array[StringName]
			Meta.character_goals = {"recruited_total": 5, "lives_by_character": {"condemned": 3}}
		_:
			Meta.lives_played = 3
			Meta.characters_unlocked = [&"condemned", &"butcher", &"penitent"] as Array[StringName]
			Meta.character_goals = {"recruited_total": 6, "lives_by_character": {"condemned": 2, "penitent": 1}}
			if _state == "select_clockmaker_open":
				Meta.characters_unlocked.append(&"clockmaker")
	if _state.begins_with("pact"):
		var ids: Array[StringName] = [&"pact_of_hours", &"pact_of_flesh", &"pact_of_the_flock"]
		if _state == "pact_two":
			ids = [&"pact_of_hours", &"pact_of_the_flock"]
		Meta.perks_owned = ids
		for id in ids:
			Meta.perks_paid[String(id)] = 0
		Meta.circle_unlocked = 5
		Meta.scars = 212


func _after() -> void:
	await _wait(0.3)
	# M12: gra startuje w menu głównym – BEGIN (`next_life`) prowadzi do wyboru postaci / Paktu
	# (odblokowanie: najpierw życie z menu, potem `debug_end_life` – inaczej zrzut zostaje w menu)
	if true:
		for a: Dictionary in GameAPI.available_actions():
			if a["id"] == &"next_life" and a.get("enabled", true):
				GameAPI.decide({"id": "next_life"})
				if not _state.begins_with("select"):
					GameAPI.decide({"id": "begin_life"})  # Pakt: Krąg V → pact_choice; reszta: życie
				await _wait(0.3)
				break
	match _state:
		"unlock", "unlock_two":
			for a: Dictionary in GameAPI.available_actions():
				if a["id"] == &"debug_end_life":
					GameAPI.decide({"id": "debug_end_life", "params": a["params"]})
					break
		"select", "select_penitent", "select_gambler", "select_clockmaker", "select_first", "select_clockmaker_open":
			var steps := {"select": 1, "select_penitent": 2, "select_gambler": 3, "select_clockmaker": -1,
				"select_clockmaker_open": -1, "select_first": 0}
			var n: int = steps[_state]
			for i in absi(n):
				_key(KEY_E if n > 0 else KEY_Q)
				await _wait(0.1)
		"pact_flesh":
			_key(KEY_E)
			await _wait(0.1)
			_key(KEY_E)
		"pact_none":
			_key(KEY_N)
	await _wait(0.5)
	print("probe m11: state=%s screen=%s" % [_state, GameAPI.between_screen])


func _key(k: Key) -> void:
	for pressed in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = pressed
		Input.parse_input_event(e)


func _wait(s: float) -> void:
	await get_tree().create_timer(s).timeout
