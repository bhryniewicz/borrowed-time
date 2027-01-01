# Ekrany spotkań na trasie (EncounterScreen przez PanelTabs): otwierają się same, pasek trasy zostaje, decyzje idą
# przez GameAPI, wyjście klikiem w świecący przystanek; rzut monetą nie zdradza wyniku na karcie.
extends GutTest

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const PATH := "phase.route.encounters."
const Route := preload("res://scripts/systems/floor_route.gd")
const MYSTERY := "phase.route.choice.mystery.weights"
const EncounterBits := preload("res://scripts/ui/encounter/encounter_bits.gd")
const CLICKED: Array[String] = ["crystal", "contracts"]  # bez wyboru wychodzi się klikiem w pasek
const RICH := 900
const POOR := 1

var tabs: PanelTabs


func before_each() -> void:
	Settings.persist = false
	Settings.reduce_motion = true
	tabs = PanelTabs.new()
	add_child_autofree(tabs)


func after_each() -> void:
	tabs.close()
	Flow.stop()
	Settings.reduce_motion = false


func _meet(kind: String, money: int = RICH, over: Dictionary = {},
		opts: Dictionary = {}) -> EncounterScreen:
	var bad := not kind in Route.OPEN
	var plan := [{"kind": "wave", "count": 1, "stops": [], "template": "standard"},
		{"kind": "wave", "count": 1, "stops": ["mystery" if bad else kind], "template": "standard"},
		{"kind": "horde", "count": 1, "stops": [], "template": ""}]
	if bad:
		over = over.merged({MYSTERY: {kind: 1, "standard": 0.000001}})
	Flow.start(over, [plan, plan], Flow.SEED, opts)
	assert_true(Flow.until(PhaseSystem.CLEARED))
	Run.blood = money
	Run.souls = money
	Run.scrap = money
	Run.crystals = {}
	for _i in 2:
		Run.survivors.brew(Run.survivors.spawn(1))
	Flow.go_on()
	await wait_process_frames(3)
	return tabs._screen as EncounterScreen


func _met() -> Dictionary:
	return Run.phase.encounter.to_json()


func _texts(n: Node) -> String:
	return "\n".join(n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))


func test_opens_alone_with_the_route_bar_and_leaves_by_it() -> void:
	for kind: String in EncounterScreen.VIEWS:
		var s := await _meet(kind)
		assert_eq(tabs.open_tab, PanelTabs.ENCOUNTER, kind)
		assert_eq(s.kind, kind)
		var gate: Control = s.get_node("RouteStop").bar.gate
		await wait_process_frames(2)
		assert_eq(gate.visible, kind in CLICKED, kind + ": przystanek świeci tylko tam, gdzie się go klika")
		tabs.open(&"machines")
		assert_eq(tabs.open_tab, PanelTabs.ENCOUNTER, "zakładki czekają")
		assert_true(tabs.button(&"machines").disabled)
		gate.emit_signal(&"pressed")
		assert_ne(Run.phase.phase, PhaseSystem.ENCOUNTER)
		await wait_process_frames(2)
		assert_eq(tabs.open_tab, &"")
		assert_false(tabs.button(&"machines").disabled)
		Flow.stop()


## Druki stoją co najmniej 100 px od prawej krawędzi ekranu (razem z cieniem) i pod napisem „Dalej…”.
func test_sheets_keep_away_from_the_right_edge() -> void:
	for kind: String in EncounterScreen.VIEWS:
		var s := await _meet(kind)
		var sheets := s.view.find_children("Sheet", "TextureRect", true, false)
		assert_eq(sheets.size(), {"crystal": 3, "regroup": 4}.get(kind, 1), kind)
		for t: Control in sheets:
			var r: Rect2 = s.view.get_global_transform().affine_inverse() * t.get_global_rect()
			assert_lte(r.end.x + EncounterBits.SHADOW.x, EncounterScreen.FIELD.STAGE.x - 100.0, kind)
			assert_gt(r.position.y, 150.0, kind)
		Flow.stop()


func test_crystal_trade_by_clicking_the_card() -> void:
	var s := await _meet("crystal")
	var offers: Array = _met()["data"]["offers"]
	assert_eq([offers.size(), s.view.buttons.size()], [3, 3])
	assert_eq(s.view.find_children("*", "PlaqueButton", true, false).size(), 0, "karta jest przyciskiem")
	var lore := {}
	for i in 3:
		assert_eq(s.view.buttons[i].find_child("Pay", true, false).text, "×%d" % offers[i]["amount"])
		assert_eq(s.view.buttons[i].find_child("Get", true, false).text, "×1")
		assert_not_null(s.view.buttons[i].find_child("StampField", true, false))
		var said: String = s.view.buttons[i].find_child("Lore", true, false).text
		assert_false(said.contains("ENCOUNTER_"), said)
		lore[said] = true
		var pay: Control = s.view.buttons[i].find_child("Pay", true, false)
		var got: Control = s.view.buttons[i].find_child("Get", true, false)
		assert_eq(pay.position.y, got.position.y, "ikony w jednym rzędzie")
		assert_lt(pay.position.x, got.position.x)
	assert_eq(lore.size(), 3, "każdy druk ma inny opis")
	for c: Control in s.view.find_children("*", "Control", true, false):
		assert_eq(c.tooltip_text, "", "druki bez dymków")
	assert_false(_texts(s).contains(MachinePanelTray.name_of(StringName(str(offers[1]["crystal"])))), "bez nazw")
	_click(s.view.buttons[0])  # dalsze zasłania okno GUT
	await wait_process_frames(2)
	assert_eq(_met()["result"], offers[0])
	assert_eq(int(Run.crystals[StringName(str(offers[0]["crystal"]))]), 1)
	assert_not_null(s.view.buttons[0].find_child("Stamp", true, false))
	for i: int in [1, 2]:
		assert_null(s.view.buttons[i].find_child("Stamp", true, false))
	assert_true(s.view.buttons.all(func(b: Button) -> bool: return b.disabled), "jedna wymiana")


## Przegrupowanie: trzy druki z historyjką obok; każdy pokazuje, co gracz dostaje, klik w druk = wybór i stempel.
func test_regroup_by_clicking_the_card() -> void:
	var s := await _meet("regroup")
	var d: Dictionary = _met()["data"]
	assert_eq((s.find_child("ScreenBanner", true, false) as ScreenBanner).title_key, d["name_key"])
	assert_true(UiAssets.has_file(s.view.bg(_met())))
	assert_eq(s.view.find_child("Story", true, false).text, tr(d["desc_key"]))
	assert_eq(s.view.buttons.size(), 3)
	for i in 3:
		var o: Dictionary = d["options"][i]
		var card: Button = s.view.buttons[i]
		assert_eq(card.find_child("Title", true, false).text, tr(o["name_key"]))
		assert_eq(card.find_child("About", true, false).text, tr(o["desc_key"]).format(o["desc_args"]))
		if o["kind"] == "upgrade":
			assert_eq(card.find_child("Machine", true, false).text,
				ScreenBanner.title_case(tr(o["machine_name_key"])))
			for n: int in [o["level_from"], o["level_to"]]:
				assert_eq(card.find_child("Level_%d" % n, true, false).text,
					tr("UI_PERK_PICK_LEVEL_FMT").format({"n": n}))
		else:
			assert_eq(card.find_child("Get", true, false).text, card.value_text(o))
	assert_false(_texts(s.view).contains("ENCOUNTER_"), "wszystkie napisy przetłumaczone")
	s.view.buttons[1].pressed.emit()
	assert_eq(_met()["result"], d["options"][1])
	for i in 3:
		assert_eq(s.view.buttons[i].find_child("Stamp", true, false) != null, i == 1)
	assert_true(s.view.buttons.all(func(b: Button) -> bool: return b.disabled), "jeden wybór")
	s.view.buttons[1].mouse_exited.emit()
	assert_gt(s.view.buttons[1]._body.modulate.v, s.view.buttons[0]._body.modulate.v, "wybrany druk zostaje jasny")
	tabs.close()
	await wait_process_frames(3)
	s = tabs._screen as EncounterScreen
	assert_not_null(s.view.buttons[1].find_child("Stamp", true, false), "po wczytaniu wynik stoi")


func _click(c: Control) -> void:
	for down: bool in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = down
		e.position = c.get_global_rect().get_center()
		e.global_position = e.position
		get_viewport().push_input(e, true)


## Pełny ekran: panel znika na czas przystanku, pasek trasy stoi na środku ekranu, w rogu samo menu; pod menu
## pauzy i po wyjściu panel jest z powrotem.
func test_full_screen_hides_the_panel_until_leaving() -> void:
	var panel := SidePanelJ4.new()
	add_child_autofree(panel)
	var own := tabs
	tabs = panel.tabs()
	own.free()
	for kind: String in EncounterScreen.VIEWS:
		await _meet(kind)
		await _check_full(panel, kind)
		Flow.stop()


func _check_full(panel: SidePanelJ4, kind: String) -> void:
	await wait_process_frames(2)
	var s := tabs._screen
	assert_false(panel.visible, kind)
	assert_eq(s.get_node("Field").size.x, s.size.x, "tło na cały ekran")
	var bg: Control = s.get_node("Field/Background")
	assert_true(bg.get_rect().encloses(Rect2(Vector2.ZERO, s.size)), kind + ": tło zakrywa ekran")
	var stop: Control = s.get_node("RouteStop")
	var bar: Control = stop.bar
	assert_almost_eq(bar.position.x + bar.size.x * bar.scale.x * 0.5, s.size.x * 0.5, 1.0)
	assert_eq(stop.hint.text, tr("ENCOUNTER_GO_ROUTE"))
	assert_eq(stop.hint.visible, kind in CLICKED, kind)
	assert_null(stop.find_child("Wallet", true, false), "zasobów nie widać")
	assert_not_null(stop.get_node_or_null("MenuCorner"))
	GameAPI.decide({"id": "open_menu"})
	await wait_process_frames(2)
	assert_true(panel.visible, "menu pauzy nad zwykłą Piwnicą")
	GameAPI.decide({"id": "resume"})
	await wait_process_frames(2)
	assert_false(panel.visible)
	bar.gate.emit_signal(&"pressed")
	await wait_process_frames(2)
	assert_eq(tabs.open_tab, &"")
	assert_true(panel.visible, "panel wrócił")


## Napis pod paskiem trasy: od razu tylko na pierwszych przystankach w grze, potem po bezczynności – i zostaje.
func test_route_hint_only_until_learned() -> void:
	var times := int(DB.balance.get_value("ui.route_hint_times"))
	var idle := float(DB.balance.get_value("ui.route_hint_idle_s"))
	for passed: int in [times - 1, times]:
		var plan := [{"kind": "wave", "count": 1, "stops": [], "template": "standard"},
			{"kind": "wave", "count": 1, "stops": ["crystal"], "template": "standard"},
			{"kind": "horde", "count": 1, "stops": [], "template": ""}]
		Flow.start({}, [plan, plan])
		Meta.full_stops = passed
		assert_true(Flow.until(PhaseSystem.CLEARED))
		Flow.go_on()
		await wait_process_frames(3)
		var stop: Control = tabs._screen.get_node("RouteStop")
		stop.set_process(false)
		assert_eq(stop.hint.visible, passed < times, "po %d przystankach" % passed)
		if passed == times:
			stop.bar.gate.locked = true
			stop._process(idle)
			assert_false(stop.hint.visible, "trwa animacja – jeszcze nie ma dokąd iść")
			stop.bar.gate.locked = false
			stop._process(idle * 0.9)
			stop._input(InputEventMouseMotion.new())
			stop._process(idle * 0.9)
			assert_false(stop.hint.visible, "ruch liczy od nowa")
			stop._process(idle * 0.2)
			assert_true(stop.hint.visible, "gracz stoi")
			stop._input(InputEventMouseMotion.new())
			stop._process(0.1)
			assert_true(stop.hint.visible, "zostaje do wyjścia")
		stop.bar.gate.emit_signal(&"pressed")
		assert_eq(Meta.full_stops, passed + 1)
		await wait_process_frames(2)
		Flow.stop()


func test_crystal_trade_too_expensive() -> void:
	var s := await _meet("crystal", POOR)
	for b: Button in s.view.buttons:
		assert_true(b.disabled)
		assert_eq((b.find_child("Pay", true, false) as Label).get_theme_color(&"font_color"), Pal.BLOOD)
	_click(s.view.buttons[0])
	assert_false(_met()["done"])


## Każda odmiana: swoje tło i sztandar, historyjka bez liczb, nagroda; klik w druk = odbiór i stempel.
func test_gift_variants_taken_by_clicking_the_sheet() -> void:
	var stories := {}
	for v: Dictionary in DB.balance.get_value(PATH + "gift.variants"):
		var s := await _meet("gift", RICH, {PATH + "gift.variants": [v]})
		var d: Dictionary = _met()["data"]
		assert_eq(d["variant"], v["id"])
		assert_true(UiAssets.has_file(s.view.bg(_met())), v["id"])
		assert_eq((s.find_child("ScreenBanner", true, false) as ScreenBanner).title_key, v["name_key"])
		var card: Button = s.view.buttons[0]
		var story: String = card.find_child("Story", true, false).text
		assert_eq(story, tr(v["desc_key"]))
		assert_false(RegEx.create_from_string("[0-9]").search(story) != null, "historyjka bez liczb")
		stories[story] = true
		assert_eq(card.find_child("Reward", true, false).text, card.reward_text(d["reward"]))
		assert_eq(s.view.find_children("*", "PlaqueButton", true, false).size(), 0, "druk jest przyciskiem")
		for c: Control in s.view.find_children("*", "Control", true, false):
			assert_eq(c.tooltip_text, "", "druki bez dymków")
		card.pressed.emit()
		assert_true(_met()["done"])
		assert_true(card.disabled)
		assert_not_null(card.find_child("Stamp", true, false))
		Flow.stop()
	assert_eq(stories.size(), 5)


func test_gift_item_and_mentor_perk() -> void:
	var s := await _meet("gift", RICH, {PATH + "gift.rewards": {"item": {"weight": 1}},
		PATH + "gift.variants": [_variant("porter")]})
	assert_true(_met()["data"]["reward"]["kind"] in ["item", "crystal"])
	assert_ne(s.view.buttons[0].find_child("About", true, false).text, "")
	Flow.stop()
	s = await _meet("gift", RICH, {PATH + "gift.variants": [_variant("mentor")]})
	var r: Dictionary = _met()["data"]["reward"]
	assert_eq(r["level_from"], 0, "bez perków – nowy, sam poziom 1, bez strzałki")
	assert_null(s.view.buttons[0].find_child("Arrow", true, false))
	assert_null(s.view.buttons[0].find_child("Level_0", true, false))
	assert_eq(_level(s, 1), tr("UI_PERK_PICK_LEVEL_FMT").format({"n": 1}))
	s.view.buttons[0].pressed.emit()
	assert_true(Run.perks.has(StringName(str(r["perk"]))))
	Flow.stop()


func test_mentor_upgrades_an_owned_perk() -> void:
	var over := {PATH + "gift.variants": [_variant("mentor")]}
	var s := await _meet("gift", RICH, over, {"perks": ["careful_hands"], "perk_levels": {"careful_hands": 2}})
	assert_not_null(s.view.buttons[0].find_child("Arrow", true, false))
	for n: int in [2, 3]:
		assert_eq(_level(s, n), tr("UI_PERK_PICK_LEVEL_FMT").format({"n": n}))
	assert_not_null(s.view.buttons[0].find_child("Change", true, false))
	s.view.buttons[0].pressed.emit()
	assert_eq(Run.perk_level(&"careful_hands"), 3)


func _level(s: EncounterScreen, n: int) -> String:
	return s.view.buttons[0].find_child("Level_%d" % n, true, false).text


func _variant(id: String) -> Dictionary:
	return (DB.balance.get_value(PATH + "gift.variants") as Array).filter(func(v: Dictionary) -> bool:
		return v["id"] == id)[0]


func test_wager_shows_only_the_stake_and_hides_the_result_until_the_coin_lands() -> void:
	for chance: float in [1.0, 0.0]:
		var s := await _meet("wager", 100, {PATH + "wager.currencies": ["blood"]})
		var n := str(int(_met()["data"]["amount"]))
		var stake: Label = s.view.find_child("Stake_0", true, false)
		assert_eq(stake.text, n)
		assert_null(s.view.find_child("Speech", true, false))
		assert_false(_texts(s.view).contains("%"), "bez szansy")
		Run.phase.encounter.data["chance"] = chance
		s.view.buttons[0].press()
		assert_true(s.view.busy())
		assert_ne(Run.blood, 100)
		await wait_process_frames(2)
		assert_eq(stake.text, n, "karta czeka na monetę")
		s.view.coin.finished.emit()
		assert_false(s.view.busy())
		assert_eq(stake.text, ("+" if chance > 0.0 else "−") + n)
		assert_true((s.view.find_child("Stamp", true, false) as Control).visible)
		Flow.stop()


func test_wager_refused_and_menu() -> void:
	var s := await _meet("wager", 100)
	GameAPI.decide({"id": "open_menu"})
	await wait_process_frames(2)
	assert_false(s.is_visible_in_tree(), "menu pauzy nad spotkaniem")
	GameAPI.decide({"id": "resume"})
	await wait_process_frames(2)
	assert_true(s.is_visible_in_tree())
	s.view.buttons[1].press()
	assert_ne(Run.phase.phase, PhaseSystem.ENCOUNTER)
	assert_eq([Run.blood, Run.souls, Run.scrap], [100, 100, 100])


## Po wczytaniu zapisu w środku spotkania druk od razu ma wynik.
func test_reopened_after_the_decision() -> void:
	await _meet("wager", 100)
	GameAPI.decide({"id": "wager_accept"})
	tabs.close()
	await wait_process_frames(3)
	var s := tabs._screen as EncounterScreen
	assert_true((s.view.find_child("Stamp", true, false) as Control).visible)
	assert_false(s.view.buttons.any(func(b: Control) -> bool: return b.available()))


# --- złe eventy --------------------------------------------------------------------------------------------------

## Każdy: swoje tło, sztandar i historyjka; bez ceny cały druk jest przyciskiem, z ceną – dwa pola ze znakami.
func test_bad_events_show_their_sheet() -> void:
	var seen := {}
	for kind: String in Route.BAD:
		var s := await _meet(kind)
		var d: Dictionary = _met()["data"]
		assert_true(UiAssets.has_file(s.view.bg(_met())), kind)
		seen[s.view.bg(_met())] = true
		assert_eq((s.find_child("ScreenBanner", true, false) as ScreenBanner).title_key, d["name_key"])
		assert_eq(s.view.find_child("Story", true, false).text, tr(d["desc_key"]))
		assert_eq(s.view.find_child("About", true, false).text,
			tr(d["penalty"]["desc_key"]).format(d["penalty"]["desc_args"]))
		assert_false(_texts(s.view).contains("ENCOUNTER_"), kind)
		assert_eq(s.view.buttons.size(), 2 if int(d["price"]) > 0 else 1, kind)
		for c: Control in s.view.find_children("*", "Control", true, false):
			assert_eq(c.tooltip_text, "", "druki bez dymków")
		Flow.stop()
	assert_eq(seen.size(), 4)


func test_bad_event_confirmed_by_the_stamp() -> void:
	for kind: String in ["saboteur", "broken_drum"]:
		var s := await _meet(kind)
		s.view.buttons[0].pressed.emit()
		assert_eq(_met()["result"]["outcome"], "accepted")
		assert_not_null(s.view.find_child("Stamp", true, false))
		assert_true(s.view.buttons[0].disabled)
		Flow.stop()


func _count(s: EncounterScreen, i: int) -> Label:
	return s.view.find_child("Col_%d" % i, true, false).get_node("Count")


func test_bad_event_paid_or_taken() -> void:
	for kind: String in ["capsule_escape", "clockmaker"]:
		for i in 2:
			var s := await _meet(kind)
			var d: Dictionary = _met()["data"]
			assert_eq(_count(s, 0).text, str(int(d["price"])))
			assert_eq(_count(s, 0).get_theme_color(&"font_color"), Pal.INK)
			var note: String = s.view.find_child("About", true, false).text
			s.view.buttons[i].press()
			var r: Dictionary = _met()["result"]
			assert_eq(r["outcome"], ["paid", "accepted"][i])
			assert_eq(Run.blood, RICH - (int(d["price"]) if i == 0 else 0))
			assert_true((s.view.buttons[i].find_child("Stamp", true, false) as Control).visible)
			assert_null(s.view.buttons[1 - i].find_child("Stamp", true, false))
			assert_false(s.view.buttons.any(func(b: Control) -> bool: return b.available()))
			assert_ne(s.view.find_child("About", true, false).text, note, "na druku stoi wynik")
			Flow.stop()


func test_bad_event_too_expensive() -> void:
	for kind: String in ["capsule_escape", "clockmaker"]:
		var s := await _meet(kind, POOR)
		assert_eq(_count(s, 0).get_theme_color(&"font_color"), Pal.BLOOD)
		assert_false(s.view.buttons[0].available())
		s.view.buttons[0].press()
		assert_false(_met()["done"])
		assert_true(s.view.buttons[1].available())
		Flow.stop()


# --- Dział umów ------------------------------------------------------------------------------------------------------

func test_contracts_show_the_time_and_the_penalties() -> void:
	var s := await _meet("contracts")
	var d: Dictionary = _met()["data"]
	assert_eq((s.find_child("ScreenBanner", true, false) as ScreenBanner).title_key, d["name_key"])
	assert_eq(s.view.find_child("Story", true, false).text, tr(d["desc_key"]))
	assert_eq(s.view.find_child("Time", true, false).text, "+" + Hourglass.format_seconds(int(d["seconds"])))
	assert_eq(s.view.buttons.size(), d["terms"].size())
	assert_false(_texts(s.view).contains("%"), "bez hazardu")
	for i in s.view.buttons.size():
		var f: Control = s.view.buttons[i]
		var t: Dictionary = d["terms"][i]
		assert_eq(f.count.text, tr("ENCOUNTER_CONTRACTS_DECREE") if t["kind"] == EncounterBits.DECREE
			else str(int(t["amount"])))
		assert_eq(f.available(), t["affordable"])
		assert_eq(f.count.get_theme_color(&"font_color"), Pal.INK if t["affordable"] else Pal.BLOOD)
		if not t["affordable"]:
			f.press()
			assert_false(_met()["done"], "nie stać: pole nie działa")


func test_contracts_signed_by_the_stamp() -> void:
	var s := await _meet("contracts")
	var price := int(_met()["data"]["terms"][0]["amount"])
	assert_eq(_met()["data"]["terms"][0]["kind"], "blood")
	s.view.buttons[0].press()
	assert_true(_met()["done"])
	assert_eq(Run.blood, RICH - price)
	assert_true((s.view.buttons[0].find_child("Stamp", true, false) as Control).visible)
	assert_eq(s.view.buttons[0].count.text, "−%d" % price)
	assert_null(s.view.buttons[1].find_child("Stamp", true, false))
	assert_false(s.view.buttons.any(func(b: Control) -> bool: return b.available()), "jeden podpis")


## Trzecia kara: Kontrola z tą samą oprawą i kartkami co po symbolu, na ekranie umowy; pasek puszcza po wyborze.
func test_contracts_decree_calls_the_controller_on_the_same_screen() -> void:
	var flow := ControllerVisitFlow.new()
	add_child_autofree(flow)
	EventBus.screen_opened.connect(func(_p: Dictionary) -> void: flow.open_cards())  # w grze robi to Piwnica
	watch_signals(flow.fx)
	var s := await _meet("contracts")
	var gate: Control = s.get_node("RouteStop").bar.gate
	var field: Control = s.view.buttons[-1]
	var sign_icon: TextureRect = autofree(EncounterBits.icon(EncounterBits.DECREE, "", 84.0, Vector2.ZERO))
	assert_eq(field.icon.texture, sign_icon.texture)
	field.press()
	assert_eq(_met()["waiting"], "decree")
	assert_eq(field.count.text, tr("ENCOUNTER_CONTRACTS_DECREE"), "bez minusa")
	await wait_seconds(0.3)  # przystanek sprawdza stan co 0,2 s
	assert_signal_not_emitted(flow.fx, "alarm", "najpierw widać pieczątkę")
	assert_false(gate.visible)
	assert_false(s.get_node("RouteStop").hint.visible)
	await wait_for_signal(flow.fx.forms_due, 3.0)
	assert_signal_emitted(flow.fx, "alarm")
	GameAPI.advance(3)
	await wait_process_frames(3)
	assert_eq(tabs._screen, s, "ekran umowy zostaje pod kartkami")
	var cards := flow.choice().forms()
	assert_eq(cards.size(), 3)
	assert_gte(cards[0].position.x, 0.0)
	assert_lte(cards[2].position.x + ChoiceSheet.SIZE.x + ChoiceSheet.SHADOW.x, EncounterBits.SHEETS_RIGHT)
	assert_false(gate.visible, "wybór czeka")
	flow.choice().pick(1)
	await wait_until(func() -> bool: return flow.choice() == null, 3.0)
	await wait_seconds(0.3)
	assert_eq(_met()["waiting"], "")
	assert_eq(tabs._screen, s)
	assert_true(gate.visible)
	assert_false(s.get_node("RouteStop").hint.visible, "gra zaraz pójdzie dalej sama")
	await wait_until(func() -> bool: return Run.phase.phase != PhaseSystem.ENCOUNTER, 5.0)
	assert_ne(Run.phase.phase, PhaseSystem.ENCOUNTER)


## Pola Zakładu to ten sam komponent co na raporcie: ta sama wysokość, tusz i reakcja na najechanie.
func test_wager_fields_look_like_the_report() -> void:
	var s := await _meet("wager", 100)
	var report := SummaryGambleDrum.new({}, Callable(), s, autofree(SummarySheet.new()), 0.0)
	autofree(report)
	for pair: Array in [[s.view.buttons[0], report._stake], [s.view.buttons[1], report._take]]:
		assert_eq(pair[0].get_script(), pair[1].get_script())
		assert_eq(pair[0].icon.size, pair[1].icon.size)
		for on: bool in [false, true]:
			pair[0]._point(on)
			pair[1]._point(on)
			assert_eq(pair[0].icon.self_modulate, pair[1].icon.self_modulate)
			assert_eq(pair[0].tone(), pair[1].tone())


func test_encounter_right_after_an_encounter_gets_its_own_screen() -> void:
	var plan := [{"kind": "wave", "count": 1, "stops": [], "template": "standard"},
		{"kind": "wave", "count": 1, "stops": ["gift", "wager"], "template": "standard"},
		{"kind": "horde", "count": 1, "stops": [], "template": ""}]
	Flow.start({}, [plan, plan])
	assert_true(Flow.until(PhaseSystem.CLEARED))
	Flow.go_on()
	await wait_process_frames(3)
	var first := (tabs._screen as EncounterScreen).kind
	assert_eq(first, _met()["kind"])
	(tabs._screen as EncounterScreen).leave()
	await wait_process_frames(3)
	assert_eq(Run.phase.phase, PhaseSystem.ENCOUNTER)
	assert_ne(_met()["kind"], first)
	assert_eq((tabs._screen as EncounterScreen).kind, _met()["kind"])


## Zepsuty bęben: X na wajsze, dopóki niewypał czeka.
func test_dud_mark_on_the_lever() -> void:
	var s := await _meet("broken_drum")
	var lever := ReelLever.new()
	add_child_autofree(lever)
	await wait_process_frames(2)
	var mark: Control = lever.get_node("Dud")
	assert_false(mark.visible)
	s.view.buttons[0].pressed.emit()
	await wait_process_frames(2)
	assert_true(mark.visible)
	Run.reels.dud_next = false
	await wait_process_frames(2)
	assert_false(mark.visible)
