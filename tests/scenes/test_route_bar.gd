# Pasek trasy piętra (RouteBar w PhaseHud i na Sklepie-przystanku): węzły i stany ze snapshotu, wózek „tu jesteś”
# jedzie przy wejściu do następnego węzła, przed falą nie reaguje na mysz (przejście dalej: test_next_room), pasek
# bossa zastępuje trasę w walce, przełącznik `ui.route_bar` przywraca dawny sztandar.
extends GutTest

const FLOW := preload("res://tests/fixtures/phase_flow.gd")
const CELLAR := preload("res://scenes/cellar/cellar.tscn")
const ROUTE := preload("res://scripts/ui/route/route_bar.gd")
const STATES: Array[String] = ["done", "current", "next", "locked"]
const KINDS: Array[String] = ["battle", "mini_boss", "shop", "event", "choice", "mystery", "crystal", "gift",
	"wager", "regroup", "boss"]
const PLAN := [{"kind": "wave", "count": 1}, {"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]
const LONG_S := 10.0
const MAX_STEPS := 400
const MYSTERY_PATH := "phase.route.choice.mystery."
const ROOMS: Array[String] = ["elite", "mini_boss", "shop"]  # co wypada za „?”
const KINDS_INSIDE := {"elite": "battle"}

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
			assert_true(UiAssets.has(ROUTE.node_id({"kind": k, "state": s})), "%s %s" % [k, s])
			assert_true(ROUTE.GATE.TINTS.has(k), k)


## Dobry event to podkowa, zły – czarny kot; pozostałe znaki (także dawna paczka) są zapasowe.
func test_event_signs_can_be_swapped() -> void:
	var good := ROUTE.GATE.good_look
	var bad := ROUTE.GATE.bad_look
	assert_eq([good, bad], ["good_horseshoe", "bad_cat"])
	assert_has(ROUTE.GATE.GOOD_LOOKS, "gift_parcel")
	assert_has(ROUTE.GATE.BAD_LOOKS, "bad_warning")
	for look: String in ROUTE.GATE.GOOD_LOOKS + ROUTE.GATE.BAD_LOOKS:
		ROUTE.GATE.good_look = look
		ROUTE.GATE.bad_look = look
		for s in STATES:
			for kind: String in ["gift", "saboteur"]:
				var id := ROUTE.node_id({"kind": kind, "state": s})
				assert_eq(id, StringName(ROUTE.FMT % [look, s]))
				assert_true(UiAssets.has(id), id)
	var wager := ROUTE.GATE.wager_look
	assert_eq(wager, "wager", "wpięty automat, moneta to zapas")
	for look: String in ROUTE.GATE.WAGER_LOOKS:
		ROUTE.GATE.wager_look = look
		for s in STATES:
			var id := ROUTE.node_id({"kind": "wager", "state": s})
			assert_eq(id, StringName(ROUTE.FMT % [look, s]))
			assert_true(UiAssets.has(id), id)
	ROUTE.GATE.wager_look = wager
	ROUTE.GATE.good_look = good
	ROUTE.GATE.bad_look = bad


## Bossowie: domyślnie zestaw bestii, każdy znak do zmiany jedną wartością; znak wychodzący na ramkę ma `_over`.
func test_boss_signs_can_be_swapped() -> void:
	var gate := ROUTE.GATE
	var was := [gate.mini_boss_look, gate.floor_boss_look, gate.boss_look]
	assert_eq(was, ["mini_boss_beast", "floor_boss_beast", "boss_beast"], "wpięte znaki z jednego zestawu")
	assert_eq(gate.MINI_BOSS_LOOKS.size(), gate.BOSS_LOOKS.size())
	assert_eq(gate.FLOOR_BOSS_LOOKS.size(), gate.BOSS_LOOKS.size())
	for i in gate.BOSS_LOOKS.size():
		gate.mini_boss_look = gate.MINI_BOSS_LOOKS[i]
		gate.floor_boss_look = gate.FLOOR_BOSS_LOOKS[i]
		gate.boss_look = gate.BOSS_LOOKS[i]
		for s in STATES:
			var mini := {"kind": "mini_boss", "state": s}
			var ids := [ROUTE.node_id(mini), ROUTE.node_id(mini, true), ROUTE.node_id({"kind": "boss", "state": s})]
			var looks := [gate.mini_boss_look, gate.floor_boss_look, gate.boss_look]
			for k in ids.size():
				assert_eq(ids[k], StringName(ROUTE.FMT % [looks[k], s]))
				assert_true(UiAssets.has(ids[k]), ids[k])
			assert_eq(UiAssets.texture(ids[1]).get_size(), UiAssets.texture(ids[2]).get_size(), "szerokie okienko")
			assert_null(gate.over_of(mini))
			assert_not_null(gate.over_of(mini, true), gate.floor_boss_look)
			assert_not_null(gate.over_of({"kind": "boss", "state": s}), gate.boss_look)
	gate.mini_boss_look = was[0]
	gate.floor_boss_look = was[1]
	gate.boss_look = was[2]


## „?” zdradza tylko dobry i zły event, i dopiero po wejściu.
func test_mystery_reveals_only_good_and_bad_events() -> void:
	var signs := {"gift": "good_horseshoe", "saboteur": "bad_cat", "capsule_escape": "bad_cat",
		"broken_drum": "bad_cat", "clockmaker": "bad_cat"}
	for room: String in signs:
		var n := {"kind": "mystery", "mystery": true, "inside": "", "state": "next"}
		assert_eq(ROUTE.node_id(n), &"route_mystery_next_violet", room)
		for s: String in ["current", "done"]:
			assert_eq(ROUTE.node_id(n.merged({"inside": room, "state": s}, true)),
				StringName(ROUTE.FMT % [signs[room], s]), room)
	for room: String in ["contracts", "crystal", "wager", "shop", "battle"]:
		assert_eq(ROUTE.node_id({"kind": "mystery", "mystery": true, "inside": room, "state": "done"}),
			&"route_mystery_done", room)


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


func test_bar_has_no_floor_name() -> void:
	await _start()
	var bar := _hud.route
	var link := UiAssets.texture(&"route_link").get_width() * ROUTE.SC
	var cap := UiAssets.texture(&"route_cap_l").get_width() * ROUTE.SC
	assert_almost_eq(bar.node_rect(0).position.x, cap + link, 0.01, "pierwszy węzeł zaraz za końcem ramy")
	assert_almost_eq(bar.position.x + bar.size.x * bar.scale.x * 0.5, _hud.size.x * 0.5, 1.0, "pasek na środku pola")


func test_mini_boss_at_the_end_has_the_wide_window() -> void:
	for s in STATES:
		var n := {"kind": ROUTE.MINI, "state": s}
		var last := ROUTE.node_id(n, true)
		assert_true(UiAssets.has(last), last)
		assert_ne(last, ROUTE.node_id(n), s)
		assert_eq(UiAssets.texture(last).get_size(), UiAssets.texture(ROUTE.node_id({"kind": "boss", "state": s})).get_size())


## Wybrany pokój rozgrywa się w miejscu „Co dalej?”: klocek z drzwiami zostaje, trasa się nie wydłuża (autor).
func test_picked_choice_stays_on_the_bar() -> void:
	var plan: Array = PLAN.duplicate(true)
	for e: Dictionary in plan:
		e["stops"] = []
	plan[1]["stops"] = ["choice"]
	FLOW.start({"ui.route_bar": true}, [plan])
	assert_true(FLOW.until(PhaseSystem.CHOICE))
	_sync()
	var bar := _hud.route
	assert_eq(bar.states()[1], "choice:current")
	var n := bar.states().size()
	assert_true(bool(GameAPI.decide({"id": "choice_pick", "params": {"index": 0}})["ok"]))
	_sync()
	assert_eq(bar._node_id(1), &"route_choice_current")
	assert_eq(ROUTE.spot(Run.phase.route_nodes()), 1, "wózek zostaje przy drzwiach")
	assert_eq(bar.states().size(), n, "trasa bez zmian")
	_tick_until(PhaseSystem.HORDE_READY)
	assert_eq(bar._node_id(1), &"route_choice_done")
	assert_eq(bar.states().size(), n, "trasa bez zmian")


## Pokój „?” (autor 30.12.2026): po wejściu, w środku i po zaliczeniu wciąż „?”, bez względu na wylosowany pokój.
func test_mystery_doors_stay_a_question_mark() -> void:
	Settings.reduce_motion = false
	for room: String in ROOMS:
		_enter_mystery(room)
		_check_mystery(room, "choice?")
		FLOW.stop()


## „?” jako zwykły przystanek trasy: ten sam znak od początku piętra do końca, w każdym stanie.
func test_mystery_stop_stays_a_question_mark() -> void:
	Settings.reduce_motion = false
	for room: String in ROOMS:
		FLOW.start({"ui.route_bar": true, MYSTERY_PATH + "weights": {room: 1}}, [_plan_with("mystery", 2)])
		_sync()
		assert_eq(_node(2), &"route_mystery_locked", room)
		assert_true(FLOW.until(PhaseSystem.BREAK))
		_sync()
		assert_eq(_node(2), &"route_mystery_next_violet", room)
		_leave_room(1)
		FLOW.go_on()
		_sync()
		_check_mystery(room, "mystery")
		FLOW.stop()


## Wózek stoi przy „?”, w którym jest `room`: znak nie zmienia się ani po chwili, ani po wyjściu dalej.
func _check_mystery(room: String, kind: String) -> void:
	var bar := _hud.route
	var at := ROUTE.spot(Run.phase.route_nodes())
	var count := bar.states().size()
	assert_eq(str(Run.phase.route_nodes()[at]["inside"]), KINDS_INSIDE.get(room, room), room)
	assert_eq(bar.states()[at], kind + ":current", room)
	for s: float in [0.0, LONG_S, LONG_S]:
		_sync(s)
		assert_eq(_node(at), &"route_mystery_current_violet", room)
	_leave_room(at)
	_sync()
	assert_eq(_node(at), &"route_mystery_done", room)
	assert_eq(bar.states().size(), count, "trasa bez zmian")


## Kończy pokój, przy którym stoi wózek.
func _leave_room(at: int) -> void:
	for i in MAX_STEPS:
		if str(Run.phase.route_nodes()[at]["state"]) == ROUTE.DONE:
			return
		if Run.phase.phase == PhaseSystem.SHOP:
			FLOW.act(PhaseSystem.ACTION_LEAVE_SHOP)
		elif Run.phase.phase == PhaseSystem.EVENT:
			FLOW.act(&"side_deal_decline")
		else:
			GameAPI.decide({"id": PhaseSystem.ACTION_DEBUG_SKIP})
			GameAPI.advance(1)


func _node(i: int) -> StringName:
	return _hud.route._node_id(i)


## Mały plan z jednym przystankiem `stop` przed wpisem `at`.
func _plan_with(stop: String, at: int) -> Array:
	var plan: Array = []
	for i in at + 1:
		plan.append({"kind": "wave", "count": 1, "stops": [stop] if i == at else []})
	return plan + [{"kind": "horde", "count": 1, "stops": []}]


## Wchodzi w drzwi „?”, za którymi na pewno jest `room`.
func _enter_mystery(room: String) -> void:
	FLOW.start({"ui.route_bar": true, MYSTERY_PATH + "chance": 1.0, MYSTERY_PATH + "weights": {room: 1}},
		[_plan_with("choice", 1)])
	_sync()
	assert_true(FLOW.until(PhaseSystem.CHOICE))
	_sync()
	assert_eq(_hud.route._node_id(1), &"route_choice_current", "przed wejściem nic nie zdradza „?”")
	for o: Dictionary in Run.phase.choice.options:
		if o["kind"] == "mystery":
			assert_true(bool(GameAPI.decide({"id": "choice_pick", "params": {"index": o["index"]}})["ok"]))
	_sync()


## Autor: po najechaniu na trasę nie dzieje się nic, także gdy da się zacząć falę.
func test_hover_does_nothing() -> void:
	await _start()
	var bar := _hud.route
	assert_true(bar.ready_to_start)
	assert_eq(_hud.plaque.mouse_filter, Control.MOUSE_FILTER_IGNORE)
	assert_eq(_hud.plaque.tooltip_text, "")
	var light := bar._light(ROUTE.CURRENT)
	for i in bar.states().size():
		var at := bar.node_rect(i).get_center()
		bar.notification(Control.NOTIFICATION_MOUSE_ENTER)
		assert_eq(bar.get_tooltip(at), "", "klocek %d" % i)
		assert_eq(bar.get_cursor_shape(at), Control.CURSOR_ARROW, "klocek %d" % i)
	_sync()
	assert_eq(bar._light(ROUTE.CURRENT), light)


## Falę startuje PLAY, nie pasek (autor 30.12.2026).
func test_click_does_not_start_the_wave() -> void:
	await _start()
	var click := InputEventMouseButton.new()
	click.button_index = MOUSE_BUTTON_LEFT
	click.pressed = true
	assert_true(_hud.route.ready_to_start)
	assert_false(_hud.route.gate.visible)
	_hud.route.gui_input.emit(click)
	assert_eq(Run.phase.phase, PhaseSystem.PREP_START)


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
	assert_almost_eq(bar.get_global_rect().get_center().x, stop.get_global_rect().get_center().x, 1.0, "środek ekranu")
	assert_eq(bar.global_position.y, _hall_spot(bar).y, "wysokość jak w sali")
	assert_eq(bar.marker_x(), bar.node_rect(ROUTE.spot(Run.phase.route_nodes())).get_center().x)


## Jedna lista ekranów bez paska: zakładki panelu (po zamknięciu pasek wraca) i ekrany decyzji.
func test_no_bar_on_tabs() -> void:
	await _start()
	var tabs := get_tree().root.find_children("*", "PanelTabs", true, false)[0] as PanelTabs
	for t: Array in PanelTabs.TABS:
		assert_has(ROUTE.NO_BAR_TABS, t[0])
		tabs.open(t[0])
		assert_eq(PanelTabs.open_id(), t[0])
		_sync()
		assert_false(_hud.route.is_visible_in_tree(), t[0])
		tabs.close()
		_sync()
		assert_true(_hud.route.is_visible_in_tree(), "sala po zamknięciu")
	assert_false(ROUTE.NO_BAR_TABS.has(PanelTabs.SHOP))


func test_no_bar_on_decisions() -> void:
	await _start()
	for phase: StringName in [PhaseSystem.CHOICE, PhaseSystem.REWARD, PhaseSystem.OFFER]:
		var snap := Run.snapshot().duplicate(true)
		snap["phase"]["phase"] = String(phase)
		_hud._last = {}
		_hud.sync(snap, 0.0)
		assert_false(_hud.route.is_visible_in_tree(), phase)


## Sztandar nazwy ekranu wisi na linii paska (autor 29.12.2026).
func test_banner_hangs_on_the_line_of_the_bar() -> void:
	var b := ScreenBanner.attach(self, "SCREEN_TITLE_SHOP")
	assert_almost_eq(b.position.y + b.cloth_height() * 0.5, ROUTE.mid_y(), 0.5)
	b.free()


## Gdzie w sali stałby pasek tej szerokości.
func _hall_spot(bar: ROUTE) -> Vector2:
	return _hud.global_position + Vector2(roundf((_hud.size.x - bar.size.x * bar.scale.x) * 0.5), PhaseHud.ROUTE_TOP)


func _long(n: int, here: int) -> Dictionary:
	var out: Array = []
	for i in n:
		var st := "done" if i < here else ("current" if i == here else "locked")
		out.append({"index": i, "kind": "boss" if i == n - 1 else "battle", "state": st})
	return {"depth": 1, "route": out}


func test_long_route_fits_its_place() -> void:
	await _start()
	var bar := _hud.route
	bar.max_w = 500.0
	bar.sync(_long(13, 0), 0.0, 0.0)
	assert_lt(bar.scale.x, 1.0)
	assert_almost_eq(bar.size.x * bar.scale.x, bar.max_w, 0.1)


func test_window_shows_ten_nodes_and_follows_the_marker() -> void:
	await _start()
	var bar := _hud.route
	var top := ROUTE.max_visible()
	assert_eq(top, int(DB.balance.get_value("ui.route_max_visible")))
	bar.sync(_long(top, 0), 0.0, 0.0)
	var w := bar.size.x
	for here in top + 4:
		bar.sync(_long(top + 4, here), 0.0, 0.0)
		assert_almost_eq(bar.size.x, w, 0.1, "szerokość jak przy %d węzłach" % top)
		var whole := 0
		for i in top + 4:
			var r := bar.node_rect(i)
			whole += int(r.position.x > -0.1 and r.end.x < bar.size.x + 0.1)
		assert_eq(whole, top, "całe węzły w oknie, wózek przy %d" % here)
		assert_between(bar.marker_x(), 0.0, bar.size.x)
		assert_almost_eq(bar.marker_x(), bar.node_rect(here).get_center().x, 0.1)
		var more: Vector2 = (bar.material as ShaderMaterial).get_shader_parameter(&"more")
		assert_eq(more.x > 0.0, bar.first_visible(here) > 0, "blaknie z lewej")
		assert_eq(more.y > 0.0, bar.first_visible(here) < 4, "blaknie z prawej")


func test_window_slides_smoothly() -> void:
	await _start()
	Settings.reduce_motion = false
	var bar := _hud.route
	var here := ROUTE.max_visible() / 2
	bar.sync(_long(14, here), 0.0, 0.0)
	bar.sync(_long(14, here), 0.0, LONG_S)
	var from := bar._scroll
	bar.sync(_long(14, here + 1), 0.0, 0.0)
	assert_eq(bar._scroll, from, "najpierw stoi")
	bar.sync(_long(14, here + 1), 0.0, ROUTE.WAIT_S + float(DB.balance.get_value("ui.route_slide_s")) * 0.5)
	assert_gt(bar._scroll, from)
	assert_lt(bar._scroll, bar._scroll_for(here + 1))
	bar.sync(_long(14, here + 1), 0.0, LONG_S)
	assert_eq(bar._scroll, bar._scroll_for(here + 1))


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
