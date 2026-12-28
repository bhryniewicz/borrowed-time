# Samouczek na ekranie (scripts/ui/tutorial): pytanie, odebranie rozmowy, wskazanie celu czerwonym kółkiem, ptaszek po
# czynności, brak pominięcia. Prawdziwa gra (main.tscn); decyzje klikane przyciskami okna albo przez GameAPI.
extends GutTest

const MAIN := preload("res://scenes/main/main.tscn")
const FLOW := preload("res://tests/fixtures/flow.gd")
const VIEWS := preload("res://scripts/ui/tutorial/call_screen.gd").View
const MODES := preload("res://scripts/ui/tutorial/live_window.gd").Mode
const BUTTON := preload("res://scripts/ui/tutorial/tut_button.gd")
const WAIT := 400
## Stale losowanie: po duzej wygranej albo bonusie z wajchy HR slusznie czeka z nastepnym krokiem dluzej niz WAIT.
const SEED := 7
const LAYOUTS: Array[String] = ["ring", "eight", "horseshoe", "core", "diamond", "stairs"]

var _main: Node
var _hub: Node


func before_each() -> void:
	GameAPI.end_life(&"test")
	FLOW.reset_between()
	Settings.persist = false
	Settings.reduce_motion = true
	Meta.reset()
	EventBus.life_started.connect(_fix_seed)
	MainMenuScreen.skip_intro = true
	_main = MAIN.instantiate()
	add_child_autofree(_main)
	await wait_process_frames(2)
	_hub = get_tree().get_first_node_in_group(&"tutorial_hub")


func after_each() -> void:
	EventBus.life_started.disconnect(_fix_seed)
	GameAPI.end_life(&"test")
	Run.tutorial.reset()
	GameAPI.main_menu_open = false
	GameAPI.menu_open = false
	Hourglass.reset()
	FLOW.reset_between()
	Settings.reduce_motion = false
	Meta.reset()
	DB.reset_overrides()


## Szkolenie zaczyna zycie z seedem z zegara; life_started leci przed wylosowaniem pietra.
func _fix_seed(_p: Dictionary) -> void:
	Rng.set_seed(SEED)


func _act(id: StringName) -> bool:
	for a: Dictionary in GameAPI.available_actions():
		if a["id"] == id and bool(a["enabled"]):
			return bool(GameAPI.decide({"id": id, "params": a.get("params", {})})["ok"])
	return false


func _until(ready_now: Callable) -> bool:
	for i in WAIT:
		if ready_now.call():
			return true
		await wait_process_frames(1)
	return false


func _shows(step: String) -> bool:
	return _hub.live.mode == MODES.FULL and _hub._sig.begins_with(step + "|")


## Od menu do pokazanego kroku `clock`.
func _to_job() -> void:
	_act(&"next_life")
	_act(&"tutorial_start")
	_act(&"tutorial_answer_call")
	_act(&"tutorial_next")
	assert_true(await _until(_shows.bind("clock")), "notatka w zleceniu")


func test_question_only_first_time() -> void:
	_act(&"next_life")
	await wait_process_frames(2)
	assert_eq(_hub.call_screen.view, VIEWS.ASK)
	_hub.call_screen.answered.emit(false)
	await wait_process_frames(3)
	assert_eq(_hub.call_screen.view, VIEWS.NONE)
	assert_true(Meta.tutorial_asked)
	assert_eq(GameAPI.between_screen, GameAPI.SCREEN_CHARACTER_SELECT)


## Klik i Enter: najpierw odcisk w kreskowanym polu, dopiero potem odpowiedź – raz.
func test_answer_is_stamped_first(p: Array = use_parameters([[0, false], [1, false], [0, true], [1, true]])) -> void:
	Settings.reduce_motion = p[1]
	_act(&"next_life")
	await wait_process_frames(2)
	var ask: Control = _hub.call_screen.ask
	var got: Array = []
	_hub.call_screen.answered.disconnect(_hub.call_screen.answered.get_connections()[0]["callable"])
	ask.answered.connect(func(yes: bool) -> void: got.append(yes))
	ask.pick(0)
	ask.pick(p[0])
	ask.accept()
	assert_true(ask.stamped())
	ask.choices[1 - int(p[0])].press()
	ask.accept()
	assert_eq(got, [], "najpierw pieczątka")
	assert_true(await _until(func() -> bool: return ask.choices[p[0]].imprint.visible))
	assert_eq(got, [])
	assert_false(ask.choices[1 - int(p[0])].imprint.visible, "jeden odcisk")
	await wait_seconds(1.2)
	assert_eq(got, [p[0] == 0])


func test_answering_the_call() -> void:
	_act(&"next_life")
	await wait_process_frames(2)
	_hub.call_screen.answered.emit(true)
	await wait_process_frames(2)
	assert_eq(_hub.call_screen.view, VIEWS.RING)
	assert_eq(_hub.call_screen.buttons.size(), 1, "tylko ODBIERZ")
	_hub.call_screen.buttons[0].press()
	await wait_process_frames(2)
	assert_eq(_hub.call_screen.view, VIEWS.CALL)
	assert_eq(_hub.call_screen.bubble._text, tr("TUT_HELLO"))
	_hub.call_screen.bubble.next.press()
	await wait_process_frames(2)
	assert_true(Run.is_alive)


## Teczka pieczątki pokazuje jako zdjęcie to, co jest na ekranie: ma być samo biuro, bez druku pytania.
func test_stamp_photo_has_no_question_form(still: bool = use_parameters([true, false])) -> void:
	Settings.reduce_motion = still
	_act(&"next_life")
	await wait_process_frames(2)
	assert_not_null(_hub.call_screen.ask)
	var seen: Array = []
	_hub.call_screen.show_scene(func() -> void:
		seen.append([_hub.call_screen.view, _hub.call_screen.ask, _hub.call_screen._body.get_child_count()]))
	assert_true(await _until(func() -> bool: return not seen.is_empty()))
	assert_eq(seen, [[VIEWS.SCENE, null, 0]])


## Ta sama kolejność co bez szkolenia: pieczątka, plansza piętra, dopiero potem dzwonek.
func test_call_waits_for_the_floor_title() -> void:
	var moves := _main.find_child("Transitions", true, false)
	moves.start_cards = true
	_act(&"next_life")
	await wait_process_frames(2)
	_hub.call_screen.answered.emit(true)
	var title: Control = moves.title
	assert_true(Run.is_alive)
	assert_true(title.active(), "plansza piętra 1")
	assert_eq(str(Run.tutorial.to_json()["call_state"]), "ringing")
	for i in 5:
		_hub._sync()
		assert_eq(_hub.call_screen.view, VIEWS.NONE, "pod planszą nic nie dzwoni")
		await wait_process_frames(1)
	assert_true(title.active())
	title.drop()
	assert_true(await _until(func() -> bool: return _hub.call_screen.view == VIEWS.RING))
	assert_true(Hourglass.is_paused(), "piasek stoi do końca rozmowy")
	_hub.call_screen.accept()
	await wait_process_frames(2)
	assert_eq(_hub.call_screen.view, VIEWS.CALL)
	assert_true(Hourglass.is_paused())


## 27.12.2026: szkolenie nie jest pozycją menu głównego; powtórkę zamawia wiersz w Ustawieniach (STEROWANIE).
func test_training_only_from_settings_replay() -> void:
	assert_null(_main.find_child("Training", true, false))
	Meta.tutorial_asked = true
	Meta.lives_played = 3
	SettingsScreen.last_tab = &"controls"
	_main.show_screen(&"settings")
	await wait_process_frames(2)
	var row := _main.find_child("Row_tutorial_replay", true, false) as SettingsRow
	assert_not_null(row)
	assert_eq(row.value, false)
	row.pressed.emit()
	assert_true(Meta.tutorial_replay)
	assert_eq(row.value, true)
	_main.close_screen()
	await wait_process_frames(2)
	_act(&"next_life")
	await wait_process_frames(2)
	assert_ne(_hub.call_screen.view, VIEWS.ASK, "bez pytania")
	assert_true(Run.is_alive, "szkolenie rusza od razu")
	assert_false(Meta.tutorial_replay)
	assert_true(await _until(func() -> bool: return _hub.call_screen.view == VIEWS.RING))


func test_ring_goes_around_lever_and_action_ticks() -> void:
	await _to_job()
	assert_true(_hub.live.bubble.next.visible, "krok do przeczytania ma DALEJ")
	_hub.live.bubble.next.press()
	assert_true(await _until(_shows.bind("lever")))
	var lever: Rect2 = _hub.targets.panel.lever().get_global_rect()
	assert_eq(_hub.mark.rects.size(), 1)
	assert_true(_hub.mark.rects[0].intersects(lever), "kółko przy wajsze")
	await wait_process_frames(2)
	assert_true(_hub.mark.settled(), "ogranicz ruch: kółko od razu gotowe")
	var ring: TextureRect = _hub.mark._rings[0]
	assert_true(ring.visible)
	assert_true(ring.get_global_rect().encloses(_hub.mark._inside(lever)), "kółko obejmuje wajchę")
	assert_eq((ring.material as ShaderMaterial).get_shader_parameter(&"done"), 1.0)
	for c: Control in [_hub.mark] + _hub.mark.find_children("*", "Control", true, false):
		assert_eq(c.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	var cam: Rect2 = _hub.live.rects()[0]
	assert_eq(cam, Rect2(24, 24, 156, 156), "kamerka w lewym gornym rogu, odsunieta od krawedzi")
	var note: Rect2 = _hub.live.rects()[1]
	assert_false(note.intersects(cam.grow(12.0)), "druk nie styka sie z kamerka")
	for bar: Rect2 in _hub.targets.top_bar():
		assert_false(note.intersects(bar) or cam.intersects(bar), "pasek trasy odsloniety")
	assert_false(_hub.live.bubble.next.visible)
	assert_true(_hub.live.bubble.has_task())
	assert_true(_act(&"pull_lever"))
	assert_true(_hub.live.bubble.ticked, "ptaszek po czynnosci")
	assert_true(_shows("lever"), "najpierw ptaszek, potem nastepna kwestia")


## Krok budowy ma trzy etapy: zakladka, druk, gniazdo; kazdy ma swoj cel i kwestie, a okno niczego nie zaslania.
func test_build_step_points_at_every_click(id: String = use_parameters(LAYOUTS)) -> void:
	DB.balance.override("phase.paths.layout", id)
	await _to_job()
	_act(&"tutorial_next")
	_act(&"pull_lever")
	_act(&"tutorial_next")
	assert_true(await _until(_shows.bind("build")), "krok budowy")
	var t: RefCounted = _hub.targets
	assert_eq(_marked(), [t._tab(&"machines")[0]], "zakladka")
	assert_true(_hub._sig.ends_with(tr("TUT_BUILD")))
	_clear_of(t.nests_keep())
	t.panel.tabs().open(&"machines")
	assert_true(await _until(func() -> bool: return _hub._sig.ends_with(tr("TUT_BUILD_PERMIT"))), "druk")
	assert_eq(_marked(), t._permits())
	assert_eq(_hub.live.bubble._task.text, tr("TUT_BUILD_PERMIT_DO"))
	await wait_seconds(0.8)  # druki stanely, okno samo z nich zeszlo
	_clear_of(t.panel.tabs().find_children("*", "MachinePermit", true, false).map(
		func(p: Control) -> Rect2: return p.get_global_rect()))
	var hub: Node = t.cellar.get_node(^"Nests")
	t.panel.tabs().close()
	hub.mode.build(&"horn_crusher")
	assert_true(await _until(func() -> bool: return _hub._sig.ends_with(tr("TUT_BUILD_NEST"))), "gniazdo")
	assert_eq(_hub.mark.rects.size(), t.NESTS_MAX)
	_clear_of(t.nests_keep())
	assert_true(_act(&"build_machine"))
	assert_true(_hub.live.bubble.ticked)


func _marked() -> Array:
	return Array(_hub.mark.rects)


func _clear_of(keep: Array) -> void:
	assert_gt(keep.size(), 0)
	for r: Rect2 in _hub.live.rects():
		for k: Rect2 in keep:
			assert_false(r.intersects(k), "okno %s na %s" % [r, k])


## Ekran wyboru: kolko dookola kazdego druku, ktory mozna wziac, dopiero gdy druki stana.
func test_choice_sheets_are_circled() -> void:
	await _to_job()
	var view := ChoiceFullscreen.new()
	_hub.targets.cellar.add_child(view)
	var offers := range(3).map(func(i: int) -> Dictionary:
		return {"name": "x", "desc": "y", "photo": &"choice_sheet_fog", "enabled": i != 1})
	view.open({"title": "t", "line": "l"}, offers)
	var spots: Array = _hub.targets.spots(["reward"])
	assert_eq(spots.map(func(s: Dictionary) -> Rect2: return s["rect"]),
		[view.forms()[0].get_global_rect(), view.forms()[2].get_global_rect()], "niedostepnego nie zakresla")
	for r: Rect2 in spots.map(func(s: Dictionary) -> Rect2: return s["rect"]):
		for p: Vector2 in _hub.MARK.loop(r):
			assert_true(r.grow(14.0).has_point(p) and not r.grow(-60.0).has_point(p), "kreska idzie brzegiem druku")
	assert_eq(_hub.targets.spots(["report"]), [], "na raporcie nic")
	view.state = ChoiceFullscreen.St.PICK
	assert_eq(_hub.targets.spots(["reward"]), [], "po pieczatce petle znikaja")
	view.free()


func test_every_highlight_has_a_place() -> void:
	for d: Dictionary in Run.TutorialSystem.steps() + Run.TutorialSystem.asides():
		for n: String in d.get("highlight", []):
			assert_true(n in _hub.TARGETS.SCREENS or n == "permits" or _hub.targets._map().has(n), n)


## 27.12.2026: szkolenia nie da się pominąć – ani w oknie, ani w menu pauzy.
func test_no_skip_anywhere() -> void:
	await _to_job()
	for w: Control in [_hub.live, _hub.live._wide, _hub.live._slim]:
		assert_eq(w.find_children("Skip*", "", true, false), [])
	assert_eq(_buttons(_hub.live._wide), [_hub.live._wide.next], "na kartce tylko DALEJ")
	_hub.live.mini(Rect2(0, 0, 1400, 1080), [])
	assert_eq(_buttons(_hub.live._win), [], "kamerka bez przycisków")
	_act(&"open_menu")
	await wait_process_frames(2)
	var menu := _main.find_children("*", "PauseMenuScreen", true, false)
	assert_eq(menu.size(), 1)
	assert_not_null(menu[0].find_child("AbandonRun", true, false))
	assert_null(menu[0].find_child("Tutorial*", true, false))


## 27.12.2026: na raporcie rozmowę kończy sama czerwona słuchawka; pożegnanie nie ma napisu w rogu.
func test_last_step_hangs_up_with_icon() -> void:
	await _to_job()
	GameAPI.end_life(&"level_closed")
	assert_true(await _until(_shows.bind("life_end")))
	for b: Control in [_hub.live._wide, _hub.live._slim]:
		assert_eq([b.next.kind, b.next.text], [BUTTON.Kind.ART_STRIP, ""])
		assert_ne(b.next.tooltip_text, "")
		assert_true(Rect2(Vector2.ZERO, b.size).encloses(b.next.get_rect()), "słuchawka w druku")
	_hub.live.bubble.next.press()
	assert_false(Run.tutorial.active)
	await wait_process_frames(2)
	assert_eq([_hub.live.bubble._text, _hub.live.bubble._head.text], [tr("UI_TUT_BYE"), ""])
	assert_false(_hub.live.bubble.next.visible)


func _buttons(root: Node) -> Array:
	return root.find_children("*", "Control", true, false).filter(
		func(c: Node) -> bool: return c.get_script() == BUTTON)


## Ocaleni bez wolnego naczynia (kilka linii naraz) nie zamykają zakładek – krok build musi dać się zrobić.
func test_stuck_survivors_leave_tabs_open() -> void:
	await _to_job()
	Run.reels.survivor_pending = 2
	assert_eq(PanelTabs.blocked(), "reels", "jest wolne naczynie – najpierw wybor")
	assert_true(bool(Run.reels.pick_survivor("alembic")["ok"]))
	assert_false(Run.reels.survivor_waiting())
	assert_eq(PanelTabs.blocked(), "")


## Dwoje drzwi obcych firm: okno staje między skrzydłami, nie zasłania skrzydeł, tabliczek ani OMIŃ.
func test_window_leaves_both_doors_visible() -> void:
	var doors: Control = (load("res://scripts/ui/side_deal/side_deal_doors.gd") as GDScript).new()
	var open := {"open": true, "risk_pct": 15.0, "deals": 3, "chance_before": 1.2, "chance_after": 1.4,
		"name_key": "TUT_A_EVENT_DO"}
	doors.setup([open.merged({"firm": "nimbus"}), open.merged({"firm": "sulphur"})])
	add_child_autofree(doors)
	var soft: Array[Rect2] = _hub.TARGETS.clickable(doors, null, true)
	var clear: Array[Rect2] = doors.keep_clear()
	assert_eq(clear.size(), 4)
	for loc: String in ["en", "pl"]:
		TranslationServer.set_locale(loc)
		_hub.live.say(tr("TUT_A_EVENT"), {"next_enabled": false, "next_key": "", "index": 1,
			"total": 9, "aside": "a_event"}, tr("TUT_A_EVENT_DO"), Rect2(0, 0, 1920, 1080), [], soft)
		for r: Rect2 in _hub.live.rects():
			for d in clear:
				assert_false(r.intersects(d), "%s: okno %s na drzwiach %s" % [loc, r, d])
	TranslationServer.set_locale("en")
