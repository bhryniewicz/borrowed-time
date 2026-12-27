# Przycisk PLAY obok tabliczki czasu (scripts/ui/j4/play_button.gd): wysuwa się, gdy jest co zacząć, klik startuje falę
# akcją z kontraktu, w walce chowa się pod zwykłą tabliczkę, a decyzja na ekranie go gasi.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const PLAY := preload("res://scripts/ui/j4/play_button.gd")
const PLANS := [[{"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}],
	[{"kind": "horde", "count": 1}]]

var _cellar: Control
var _play: PLAY
var _niche: HourglassNiche


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = true
	TranslationServer.set_locale("en")
	_cellar = CELLAR.instantiate()
	add_child_autofree(_cellar)
	var panel := _cellar.find_children("*", "SidePanelJ4", true, false)[0] as SidePanelJ4
	_play = panel.play_button()
	_niche = panel.get_node(^"HourglassNiche") as HourglassNiche


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false


func _start(wait_for_play := true) -> void:
	FLOW.start({"phase.wait_for_play": wait_for_play, "phase.route.shop_every_floors": 0}, PLANS)
	_step()


func _step(delta := 1.0) -> void:
	_play._process(delta)


func _click() -> void:
	for down: bool in [true, false]:
		var b := InputEventMouseButton.new()
		b.button_index = MOUSE_BUTTON_LEFT
		b.pressed = down
		b.position = _play.button().size * 0.5
		_play._on_input(b)


func test_hidden_without_a_life() -> void:
	GameAPI.end_life(&"test")
	_step()
	assert_false(_play.shown())
	assert_false(_play.button().visible)


func test_waiting_moves_the_clock_and_shows_the_button() -> void:
	_start()
	assert_true(_play.ready_to_press())
	assert_true(_play.button().visible)
	assert_lt(_niche.timer_rect.end.x, _niche._home.end.x, "tabliczka zwężona")
	assert_false(Rect2(_niche.position + _niche.timer_rect.position, _niche.timer_rect.size).intersects(
		Rect2(_play.position + _play.button().position, _play.button().size)), "czas nie wchodzi na przycisk")
	assert_true(_niche.waits())
	assert_eq(_niche._timer.get_theme_color(&"font_color"), Pal.BONE)
	assert_eq(_niche._timer.text, Hourglass.format_mmss(Run.sand_ticks))


func test_click_starts_the_wave_and_hides() -> void:
	_start()
	_click()
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)
	_step()
	assert_false(_play.shown())
	assert_false(_play.button().visible)
	assert_eq(_niche.timer_rect, _niche._home, "tabliczka wróciła")
	_click()
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)


func test_tooltip_says_what_starts() -> void:
	_start()
	assert_eq(_play.button().tooltip_text, tr("UI_PLAY_WAVE").format({"n": 1, "of": 2, "count": 1}))
	assert_true(FLOW.until(PhaseSystem.HORDE_READY))
	_step()
	assert_eq(_play.button().tooltip_text, tr("UI_PLAY_HORDE").format({"count": 1}))
	_play._play["next"] = {"kind": "boss", "entry": "main", "wave": 1, "waves": 1, "count": 4}
	assert_eq(_play.tip(), tr("UI_PLAY_BOSS").format({"count": 4}))
	_play._play["next"] = {"kind": "room", "entry": "main", "wave": 1, "waves": 1, "count": 4}
	assert_eq(_play.tip(), tr("UI_PLAY_ROOM").format({"what": tr("UI_ROUTE_BOSS")}))


func test_menu_blocks_the_button() -> void:
	_start()
	assert_true(FLOW.act(&"open_menu"))
	_step()
	assert_false(_play.enabled())
	assert_eq(_play.cell(), PLAY.Cell.OFF)
	assert_string_contains(_play.tip(), tr("UI_PLAY_NOT_NOW"))
	_click()
	assert_eq(Run.phase.phase, PhaseSystem.PREP_START)


func test_pulse_only_while_waiting_and_not_in_reduced_motion() -> void:
	_start()
	_play._t = float(DB.balance.get_value("ui.play_button.pulse_seconds")) * 0.5
	assert_eq(_play.glow(), 0.0, "ogranicz ruch")
	Settings.reduce_motion = false
	assert_gt(_play.glow(), 0.0)
	_play._play["waiting"] = false
	assert_eq(_play.glow(), 0.0)


func test_slides_in_steps() -> void:
	Settings.reduce_motion = false
	_start()
	_play.slide = 0.0
	_step(float(DB.balance.get_value("ui.play_button.slide_seconds")) * 0.5)
	assert_between(_play.slide, 0.4, 0.6)
	assert_false(_play.ready_to_press(), "klik dopiero na miejscu")
	_step()
	assert_true(_play.ready_to_press())


func test_distillation_keeps_the_clock_centred() -> void:
	_start()
	_niche.centered = true
	_step()
	assert_false(_play.button().visible)
	assert_eq(_niche.timer_rect, _niche._home)
	_niche.centered = false


func test_old_mode_still_starts_from_the_button() -> void:
	_start(false)
	assert_true(_play.ready_to_press())
	assert_false(_niche.waits())
	_click()
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)
