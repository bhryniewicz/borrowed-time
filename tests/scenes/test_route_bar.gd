# Pasek trasy piętra (RouteBar w PhaseHud i na Sklepie-przystanku): węzły i stany ze snapshotu, wózek „tu jesteś”
# jedzie przy wejściu do następnego węzła, podpowiedzi, klik startuje falę, pasek bossa zastępuje trasę w walce,
# przełącznik `ui.route_bar` przywraca dawny sztandar.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const ROUTE := preload("res://scripts/ui/route/route_bar.gd")
const STATES: Array[String] = ["done", "current", "next", "locked"]
const KINDS: Array[String] = ["battle", "mini_boss", "shop", "event", "boss"]
const PLAN := [{"kind": "wave", "count": 1}, {"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]
const LONG_S := 10.0

var _hud: PhaseHud
var _cellar: Control


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = true
	TranslationServer.set_locale("pl")
	_cellar = CELLAR.instantiate()
	add_child_autofree(_cellar)
	_hud = _cellar.find_child("PhaseHud", true, false) as PhaseHud


func after_each() -> void:
	FLOW.stop()
	Settings.reduce_motion = false
	TranslationServer.set_locale("en")


func _start(over := {}) -> void:
	FLOW.start({"ui.route_bar": true}.merged(over, true), [PLAN])
	await wait_process_frames(2)
	_sync()


func _sync(delta := 0.0) -> void:
	_hud.sync(Run.snapshot(), delta)


func _tick_until(phase: StringName) -> void:
	assert_true(FLOW.until(phase))
	_sync()


func test_every_node_has_its_picture() -> void:
	for k in KINDS:
		for s in STATES:
			assert_true(UiAssets.has(StringName(ROUTE.FMT % [k, s])), "%s %s" % [k, s])
			assert_ne(tr("UI_ROUTE_" + s.to_upper()), "UI_ROUTE_" + s.to_upper())
		assert_ne(tr("UI_ROUTE_" + k.to_upper()), "UI_ROUTE_" + k.to_upper())


func test_bar_replaces_the_sign_and_reads_the_route() -> void:
	await _start()
	assert_false(_hud.sign_view.busy(), "bez sztandaru piętra")
	assert_true(_hud.route.visible)
	assert_eq(_hud.route.states().size(), Run.phase.route_nodes().size())
	assert_eq(_hud.route.states()[0], "battle:current")
	assert_false(_hud.plaque._axis.visible, "dawny pasek fal nie rysuje znaczników")


func test_marker_rides_to_the_next_node() -> void:
	Settings.reduce_motion = false
	await _start()
	var bar := _hud.route
	var from := bar.marker_x()
	assert_eq(from, bar.node_rect(0).get_center().x)
	_tick_until(PhaseSystem.BREAK)
	var at := ROUTE.spot(Run.phase.route_nodes())
	assert_gt(at, 0)
	assert_true(bar.riding())
	_sync(LONG_S)
	assert_eq(bar.marker_x(), bar.node_rect(at).get_center().x)
	assert_false(bar.riding())


func test_reduced_motion_jumps() -> void:
	await _start()
	_tick_until(PhaseSystem.BREAK)
	assert_false(_hud.route.riding())
	assert_eq(_hud.route.marker_x(), _hud.route.node_rect(ROUTE.spot(Run.phase.route_nodes())).get_center().x)


func test_tooltip_names_the_node() -> void:
	await _start()
	var bar := _hud.route
	assert_eq(bar._get_tooltip(bar.node_rect(0).get_center()), "Walka\nJesteś tutaj")
	assert_eq(bar._get_tooltip(Vector2.ZERO), "", "rama bez dymka")


func test_bar_has_no_floor_name() -> void:
	await _start()
	var bar := _hud.route
	var link := UiAssets.texture(&"route_link").get_width() * ROUTE.SC
	var cap := UiAssets.texture(&"route_cap_l").get_width() * ROUTE.SC
	assert_almost_eq(bar.node_rect(0).position.x, cap + link, 0.01, "pierwszy węzeł zaraz za końcem ramy")
	assert_almost_eq(bar.position.x + bar.size.x * bar.scale.x * 0.5, _hud.size.x * 0.5, 1.0, "pasek na środku pola")


func test_tooltip_hangs_below_the_bar() -> void:
	await _start()
	var bar := _hud.route
	bar._get_tooltip(bar.node_rect(1).get_center())
	assert_eq(bar.tip_rect().get_center().x, bar.node_rect(1).get_center().x)
	assert_eq(bar.tip_rect().end.y, ROUTE.HEIGHT)


func test_mini_boss_at_the_end_has_the_wide_window() -> void:
	for s in STATES:
		var n := {"kind": ROUTE.MINI, "state": s}
		var last := ROUTE.node_id(n, true)
		assert_true(UiAssets.has(last), last)
		assert_ne(last, ROUTE.node_id(n), s)
		assert_eq(UiAssets.texture(last).get_size(), UiAssets.texture(StringName(ROUTE.FMT % ["boss", s])).get_size())


func test_tooltip_names_the_chosen_door() -> void:
	await _start()
	var bar := _hud.route
	bar.sync({"depth": 1, "route": [{"index": 0, "kind": "event", "state": "done", "door": "nimbus"}]}, 0.0, 0.0)
	assert_eq(bar.node_text(0), "Oferta na boku · NIMB\nZaliczone")


func test_click_starts_the_wave() -> void:
	await _start()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	assert_true(_hud.route.ready_to_start)
	_hud.route._gui_input(click)
	assert_eq(Run.phase.phase, PhaseSystem.WAVE)


## Walka z bossem (27.12.2026): pasek życia bossa zastępuje trasę, zaklęcia i ich nazwy stoją na lewo
## od niego, żeby nie zasłaniać bossa przy górnej ścianie (28.12.2026).
## Po walce trasa wraca: test_phase_hud, test_offer_opens_and_closes_after_the_choice.
func test_boss_life_replaces_the_route() -> void:
	await _start()
	_tick_until(PhaseSystem.HORDE)
	Run.battle._cast("frenzy", 1)
	_sync()
	assert_false(_hud.route.visible)
	assert_true(_hud.boss.visible and _hud.spells.visible)
	assert_lt(_hud.boss.position.y, ROUTE.HEIGHT)
	assert_gt(_hud.spells.position.x, 0.0)
	assert_lt(_hud.spells.position.x + _hud.spells.size.x, _hud.boss.position.x)
	assert_lt(_hud.calls.position.x + _hud.calls.size.x, _hud.boss.position.x)


func test_open_shop_shows_the_stop() -> void:
	await _start({"phase.route.shop_before": ["last"]})
	_tick_until(PhaseSystem.SHOP)
	await wait_process_frames(3)
	var stop := get_tree().root.find_child("RouteStop", true, false)
	assert_not_null(stop, "pasek na otwartym Sklepie")
	if stop == null:
		return
	var bar: ROUTE = stop.get("bar")
	assert_has(bar.states(), "shop:current")
	assert_eq(bar.marker_x(), bar.node_rect(ROUTE.spot(Run.phase.route_nodes())).get_center().x)


func test_long_route_fits_its_place() -> void:
	await _start()
	var long: Array = []
	for i in 13:
		long.append({"index": i, "kind": "battle", "state": "current" if i == 0 else "locked"})
	var bar := _hud.route
	bar.max_w = 900.0
	bar.sync({"depth": 1, "route": long}, 0.0, 0.0)
	assert_lt(bar.scale.x, 1.0)
	assert_almost_eq(bar.size.x * bar.scale.x, bar.max_w, 0.1)


func test_next_node_is_darker_than_the_current() -> void:
	await _start()
	var bar := _hud.route
	assert_eq(bar._light(ROUTE.CURRENT), Color.WHITE)
	assert_almost_eq(bar._light(ROUTE.NEXT).v, float(DB.balance.get_value("ui.route_next_light", 1.0)), 0.001)
	assert_lt(bar._light(ROUTE.NEXT).v, ROUTE.DIM, "ciemniejszy nawet od mrugnięcia bieżącego")


func test_switch_brings_the_old_sign_back() -> void:
	FLOW.start({"ui.route_bar": false}, [PLAN])
	assert_true(_hud.sign_view.busy())
	_hud.sign_view.clear()
	_sync()
	assert_false(_hud.route.visible)
	assert_true(_hud.plaque.visible)
	assert_eq(_hud.plaque.position.y, PhaseHud.TOP)
