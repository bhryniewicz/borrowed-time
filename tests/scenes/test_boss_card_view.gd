# Plansza bossa (scripts/ui/boss_card.gd): stoi od zdarzenia do końca karty, klik wpuszcza do sali, w sali zostaje
# sama figura, bez drugiej zapowiedzi (przełącznik phase.boss_card.hides_intro; sztandar: test_boss_intro).
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const CARD := preload("res://scripts/ui/boss_card.gd")
const HUB := preload("res://scripts/ui/transitions/_hub.gd")
const ON := {"phase.boss_card.enabled": true}
const PLAN := [{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]
const STEP := 0.05

var _cellar: Control
var _card: CARD


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = false
	TranslationServer.set_locale("pl")
	_cellar = CELLAR.instantiate()
	add_child_autofree(_cellar)
	_card = _cellar.find_child("BossCard", true, false) as CARD


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false
	TranslationServer.set_locale("en")


func _to_card(main := false) -> void:
	FLOW.start(ON, [PLAN] if main else [PLAN, PLAN])
	if not main:  # koniec piętra ma dziś losowego bossa ze scenką (test_boss_splash), tu zwykła plansza
		Run.phase.bosses.floor_id = "mini"
	assert_true(FLOW.until(PhaseSystem.BOSS_CARD))


func _click() -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = true
	_card._gui_input(e)


func _run(s: float) -> void:
	for i in ceili(s / STEP):
		_card._process(STEP)


func test_covers_everything_at_once() -> void:
	_to_card(true)
	assert_true(_card.active() and _card.is_visible_in_tree())
	assert_eq(_card.modulate.a, 1.0)
	assert_eq(_card.mouse_filter, Control.MOUSE_FILTER_STOP)
	assert_eq(_card._art, "bosscard_main")
	assert_eq(_card._boss.text, "Audytor Generalny")
	assert_eq(_card._floor.text, "Piętro 1 · Piwnica Zakładowa")  # nazwa idzie z numeru piętra (27.12.2026)
	assert_ne(_card._hint.text, "UI_BOSS_CARD_HINT")


func test_mini_has_its_own_art() -> void:
	_to_card()
	assert_eq(_card._art, "bosscard_mini")
	assert_eq(_card._boss.text, "Młodszy Audytor")


func test_art_of_an_unknown_boss() -> void:
	assert_eq(CARD.art_of("nowy"), CARD.DEFAULT_ART)
	for kind: String in ["mini", "main"]:
		for l in CARD.LAYERS:
			assert_true(UiAssets.has_file(StringName(CARD.art_of(kind) + str(l["id"]))))


func test_click_enters_the_room() -> void:
	_to_card()
	_click()
	assert_eq(Run.phase.phase, PhaseSystem.BOSS_CARD, "klik z walki nie zdejmuje planszy")
	_run(CARD.GUARD_S + STEP)
	_click()
	assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY)
	assert_true((_cellar.find_child("Transitions", true, false) as HUB).room.active(), "pod planszą rusza sala")
	assert_eq(_card.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	_run(CARD.OUT_S + STEP)
	assert_false(_card.active() or _card.visible)
	assert_false(Hourglass.is_paused())


func test_logic_ends_it_without_a_click() -> void:
	_to_card()
	_run(0.5)
	GameAPI.advance(DB.balance.s_to_ticks(PhaseSystem.BossCard.seconds()) + 1)
	assert_eq(Run.phase.phase, PhaseSystem.HORDE_READY)
	_run(CARD.OUT_S + STEP)
	assert_false(_card.active())


func test_menu_stops_the_picture() -> void:
	_to_card()
	assert_true(FLOW.act(&"open_menu"))
	_run(1.0)
	assert_eq(_card._t, 0.0)
	assert_true(FLOW.act(&"resume"))
	_run(1.0)
	assert_gt(_card._t, 0.0)


func test_save_under_the_card() -> void:
	_to_card()
	var copy: Dictionary = JSON.parse_string(JSON.stringify(Save.run_to_dict()))
	_card.drop()
	assert_true(bool(GameAPI.resume_from_save(copy)["ok"]))
	assert_true(_card.active())
	assert_eq(_card._boss.text, "Młodszy Audytor")
	FLOW.stop()
	assert_false(_card.active())


func test_reduced_motion_stands_still() -> void:
	Settings.reduce_motion = true
	_to_card()
	assert_true(_card._whole, "jeden obraz bez warstw")
	assert_eq([_card._boss.scale, _card._boss.modulate.a, _card._hint.modulate.a], [Vector2.ONE, 1.0, 1.0])
	_run(CARD.GUARD_S + STEP)
	assert_eq(_card._look, Vector2.ZERO)
	_click()
	assert_false(_card.visible, "bez przenikania")


func test_no_banner_after_the_card() -> void:
	var intro := _fight_after_card()
	assert_false(intro.busy(), "imię padło już na planszy")
	assert_false(intro.visible)
	var fig := _cellar.find_child("BossFigure", true, false) as BossFigure
	assert_true(fig.active())
	fig._process(STEP)
	assert_true(fig.visible, "boss wchodzi od razu, nie czeka na sztandar")


func test_banner_after_the_card_can_be_switched_on() -> void:
	assert_true(_fight_after_card({"phase.boss_card.hides_intro": false}).busy())


func _fight_after_card(o: Dictionary = {}) -> BossIntro:
	FLOW.start(ON.merged(o), [PLAN, PLAN])
	assert_true(FLOW.until(PhaseSystem.BOSS_CARD))
	_run(CARD.GUARD_S + STEP)
	_click()
	var intro := _cellar.find_child("BossIntro", true, false) as BossIntro
	assert_false(intro.busy(), "przygotowanie bez sztandaru")
	assert_true(FLOW.act(PhaseSystem.ACTION_START_HORDE))
	assert_false(_card.active())
	return intro


func test_every_name_fits() -> void:
	FLOW.start(ON)
	for lang: String in ["pl", "en"]:
		TranslationServer.set_locale(lang)
		for kind: String in ["mini", "main"]:
			for n in range(1, 10):
				Run.circle = n
				_card.open({"boss": kind, "name": "UI_BOSS_%s_NAME" % kind.to_upper(), "depth": 3, "seconds": 1.0})
				for l: Label in [_card._floor, _card._boss, _card._hint]:
					var w := l.get_theme_font(&"font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
						l.get_theme_font_size(&"font_size")).x
					assert_lte(w, float(UiAssets.entry(StringName(_card._art))["text_area"][2]), l.text)
	_card.drop()
