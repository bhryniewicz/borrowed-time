# Plansza tytułowa piętra (scripts/ui/transitions/floor_title.gd): zamiast windy przy zejściu. Przed 1. piętrem
# planszy nie ma (`start_title` false); testy `start_title` pilnują przełącznika, który ją przywraca.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const HUB := preload("res://scripts/ui/transitions/_hub.gd")
const HOLD := {"phase.transitions.floor.pauses_sand": true}
const SWITCH := "phase.transitions.start_title"
const STEP := 0.05

var _hud: PhaseHud
var _hub: HUB


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = false
	TranslationServer.set_locale("pl")
	var cellar := CELLAR.instantiate()
	add_child_autofree(cellar)
	_hud = cellar.find_child("PhaseHud", true, false) as PhaseHud
	_hub = cellar.find_child("Transitions", true, false) as HUB


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false
	TranslationServer.set_locale("en")
	DB.reset_overrides()


func _seconds() -> float:
	return float(DB.balance.get_value("phase.transitions.floor_title_seconds"))


func _descend(over: Dictionary = {}) -> void:
	FLOW.start(HOLD.merged(over))
	assert_true(FLOW.until(PhaseSystem.OFFER))
	assert_true(FLOW.act(PhaseSystem.ACTION_DESCEND))


func _start_life(with_title := true) -> void:
	_hub.start_cards = true
	FLOW.start({SWITCH: true} if with_title else {})


func _click() -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	_hub.title._gui_input(e)


func _paused() -> bool:
	return Hourglass.is_paused_by(Hourglass.PAUSE_TRANSITION)


func _run(s: float) -> void:
	for i in ceili(s / STEP):
		_hub.title._process(STEP)


func test_descend_shows_the_title_at_once() -> void:
	_descend()
	var t := _hub.title
	assert_true(t.active() and t.visible)
	assert_false(_hub.lift.active())
	assert_eq(t.modulate.a, 1.0, "zasłania od pierwszej klatki")
	assert_eq(t._title.text, "Archiwum Spraw")
	assert_eq(t._number.text, "Piętro 2")
	assert_eq(t._art, HUB.CARD.ARTS[1])
	assert_false(_hud.sign_view.busy())
	assert_true(_paused())


## Piętra NIMB-u (niebo) i Piekła (brama) mają własne ilustracje; inne rodzaje pięter – dawne plansze.
func test_floor_path_picks_the_art() -> void:
	FLOW.start({})
	var t := _hub.title
	for path: String in PhaseSystem.FloorPath.kinds():
		Run.phase.paths.walked.assign([path])
		t.play({"to_depth": 6, "name": "UI_FLOOR_NAME_6", "seconds": 1.0})
		assert_eq(t._art, HUB.CARD.SKIES.get(path, HUB.CARD.ARTS[2]), path)
		assert_not_null(t._tapes.texture(t._art), path)
	assert_eq(HUB.CARD.SKIES, {"nimbus": &"floor_sky_nimbus", "hell": &"floor_gate_hell"})
	assert_eq(HUB.CARD.BANDED, [&"floor_sky_nimbus"] as Array[StringName], "pas tylko na jasnym niebie")
	t.drop()


## Piętra NIMB-u mają własne nazwy (autor 2.01.2027); inne ścieżki – zwykłe, a sala dalej idzie po starym kluczu.
func test_nimbus_floors_have_own_names() -> void:
	var real := {}  # piętra z danych: nazwy liczą się od piętra base
	for k: String in ["phase.floors.base", "phase.floors.deep"]:
		real[k] = DB.balance.get_value(k)
	FLOW.start(real)
	var t := _hub.title
	var base := PhaseSystem.Depth.base()
	var seen := {}
	for d in range(base + 1, PhaseSystem.Depth.deep() + 1):
		var key := PhaseSystem.Moves.name_key(d)
		var room := str(_hub.ROOMS.get(key, ""))
		var plain := ScreenBanner.title_case(LevelPaper.circle_name(key))
		var own := "UI_FLOOR_NAME_NIMBUS_%d" % (d - base)
		Run.phase.paths.walked.assign(["nimbus"])
		for lang: String in ["en", "pl"]:
			TranslationServer.set_locale(lang)
			t.play({"to_depth": d, "name": key, "seconds": 1.0})
			assert_ne(tr(own), own, "brak tekstu %s" % own)
			assert_eq(t._title.text, ScreenBanner.title_case(tr(own)), "piętro %d %s" % [d, lang])
			assert_false(seen.has(lang + t._title.text), "nazwa się nie powtarza")
			seen[lang + t._title.text] = true
			assert_lte(t._title.get_minimum_size().x, HUB.CARD.TITLE.size.x, "mieści się: %s" % t._title.text)
		assert_eq(LevelPaper.floor_name(d), tr(own), "sztandar i karta bossa")
		assert_eq(PhaseSystem.Moves.name_key(d), key, "klucz sali bez zmian")
		assert_eq(str(_hub.ROOMS.get(PhaseSystem.Moves.name_key(d), "")), room)
		for path: String in ["hell", "sulphur", "wander"]:
			Run.phase.paths.walked.assign([path])
			t.play({"to_depth": d, "name": key, "seconds": 1.0})
			assert_eq(t._title.text, plain, "%s, piętro %d" % [path, d])
	Run.phase.paths.walked.clear()
	assert_eq(LevelPaper.floor_name(base + 1), LevelPaper.circle_name(PhaseSystem.Moves.name_key(base + 1)))
	t.drop()


func test_ends_with_the_logic() -> void:
	_descend()
	var sand := Run.sand_ticks
	GameAPI.advance(DB.balance.s_to_ticks(_seconds()))
	assert_false(_paused())
	assert_eq(Run.sand_ticks, sand, "piasek stał całą planszę")
	_run(0.2)
	assert_false(_hub.title.active())
	assert_false(_hub.title.visible)
	assert_eq(_hub.title.mouse_filter, Control.MOUSE_FILTER_IGNORE)


func test_click_skips() -> void:
	_descend()
	_run(0.3)
	_click()
	assert_false(_paused())
	_run(0.2)
	assert_false(_hub.title.active())


func test_lift_switch() -> void:
	_descend({"phase.transitions.floor_style": "lift"})
	assert_true(_hub.lift.active())
	assert_false(_hub.title.active())
	assert_eq(_hub.lift._s, float(DB.balance.get_value("phase.transitions.floor.seconds")))


## Autor 28.12.2026: 1. piętro jest zawsze to samo – po podbiciu zlecenia od razu gra; plansza dopiero od 2. piętra.
func test_first_floor_has_no_title_second_has() -> void:
	_start_life(false)
	assert_eq(Run.phase.depth, 1)
	assert_false(_hub.title.active() or _hub.title.visible)
	assert_false(_hud.sign_view.busy(), "sztandar też nie wraca")
	assert_false(Hourglass.is_paused(), "nic nie trzyma piasku")
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_false(_hub.title.active() or Hourglass.is_paused(), "wczytanie na 1. piętrze też od razu do gry")
	DB.balance.override("phase.transitions.floor.pauses_sand", true)
	assert_true(FLOW.until(PhaseSystem.OFFER))
	assert_true(FLOW.act(PhaseSystem.ACTION_DESCEND))
	assert_eq(Run.phase.depth, 2)
	assert_true(_hub.title.active() and _hub.title.visible)
	assert_eq(_hub.title._number.text, "Piętro 2")
	assert_true(_paused())


## Szkolenie bez planszy: stoi już tylko pauza rozmowy.
func test_tutorial_start_has_no_title() -> void:
	_start_tutorial()
	assert_false(_hub.title.active())
	assert_eq(Hourglass.pause_reasons(), [Hourglass.PAUSE_TUTORIAL] as Array[StringName])
	_stop_tutorial()


func test_life_start_holds_the_sand() -> void:
	_start_life()
	var t := _hub.title
	assert_true(t.active())
	assert_eq(t._number.text, "Piętro 1")
	assert_true(_paused())
	var sand := Run.sand_ticks
	GameAPI.advance(20)
	assert_eq(Run.sand_ticks, sand)
	_run(_seconds() * 0.5)
	assert_true(t.active())
	_run(_seconds() * 0.5 + STEP)
	assert_false(t.active())
	assert_false(Hourglass.is_paused())
	GameAPI.advance(20)
	assert_lt(Run.sand_ticks, sand)


## Szkolenie dzwoni od razu po starcie, ale plansza i tak dogrywa do końca, a piasek stoi dalej dla rozmowy.
func test_life_start_with_the_tutorial() -> void:
	_start_tutorial(true)
	assert_true(_hub.title.active())
	assert_eq(_hub.title._number.text, "Piętro 1")
	_run(_seconds() + STEP)
	assert_false(_hub.title.active())
	assert_false(_paused())
	assert_true(Hourglass.is_paused_by(Hourglass.PAUSE_TUTORIAL))
	_stop_tutorial()


func _start_tutorial(with_title := false) -> void:
	_hub.start_cards = true
	FLOW.stop()
	if with_title:
		DB.balance.override(SWITCH, true)
	GameAPI.tutorial_ui = true
	GameAPI.enter_main_menu()
	assert_true(FLOW.act(&"next_life"))
	assert_true(FLOW.act(&"tutorial_start"))


func _stop_tutorial() -> void:
	Run.tutorial._finish(Run.TutorialSystem.DONE_ABANDONED)  # koniec rozmowy
	assert_false(Hourglass.is_blocked())
	GameAPI.tutorial_ui = false


func test_life_start_click_and_menu() -> void:
	_start_life()
	assert_true(FLOW.act(&"open_menu"))
	_run(_seconds() * 2.0)
	assert_true(_hub.title.active(), "menu pauzy zatrzymuje planszę")
	assert_true(FLOW.act(&"resume"))
	_click()
	assert_false(Hourglass.is_paused())
	_run(0.2)
	assert_false(_hub.title.active())


func test_wave_or_new_life_drops_the_start_title() -> void:
	_start_life()
	assert_true(FLOW.act(PhaseSystem.ACTION_START_WAVE))
	assert_false(_hub.title.active())
	assert_false(Hourglass.is_paused())
	FLOW.stop()
	_start_life()
	FLOW.stop()
	assert_false(_hub.title.active())
	assert_false(Hourglass.is_paused())


func test_save_under_the_start_title() -> void:
	_start_life()
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_false(_hub.title.active())
	assert_false(_paused(), "wczytany bieg nie może zostać z pauzą planszy")


func test_no_title_without_a_screen() -> void:
	FLOW.start({SWITCH: true})
	assert_false(_hub.title.active(), "headless: start jak dotąd")
	assert_false(Hourglass.is_paused())


func test_reduced_motion_stands_still() -> void:
	Settings.reduce_motion = true
	_descend()
	var t := _hub.title
	for i in 5:
		assert_eq([t._title.scale, t._title.modulate.a, t.modulate.a], [Vector2.ONE, 1.0, 1.0])
		_run(0.2)
	_click()
	assert_false(t.active())


func test_every_circle_fits() -> void:
	FLOW.start({})
	for lang: String in ["pl", "en"]:
		TranslationServer.set_locale(lang)
		for n in range(1, 10):
			_hub.title.play({"to_depth": n, "name": "UI_CIRCLE_TITLE_%d" % n, "seconds": 1.0})
			var l: Label = _hub.title._title
			var w := l.get_theme_font(&"font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
				l.get_theme_font_size(&"font_size")).x
			assert_lte(w, HUB.CARD.TITLE.size.x, l.text)
	_hub.title.drop()
