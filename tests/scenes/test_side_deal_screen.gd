# Ekran oferty obcej korporacji (26.12.2026) na prawdziwej logice: otwiera się z nakładką, drzwi → druki, liczby
# z danych widać na druku i tabliczce, brak waluty blokuje podpis, podpis i odmowa idą przez GameAPI, teksty mieszczą
# się w polach w EN i PL; wskaźnik w Piwnicy tylko przy umowach.
extends GutTest

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const SCENE := preload("res://scenes/screens/side_deal/side_deal_screen.tscn")
const Screen := preload("res://scripts/ui/side_deal/side_deal_screen.gd")
const Bits := preload("res://scripts/ui/side_deal/side_deal_bits.gd")
const Paper := preload("res://scripts/ui/side_deal/side_deal_paper.gd")
const Hud := preload("res://scripts/ui/side_deal/side_deal_hud.gd")
const Signs := preload("res://scripts/ui/side_deal/side_deal_signs.gd")
const PLAN := [[{"kind": "wave", "count": 1}, {"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]]


func before_each() -> void:
	Settings.reduce_motion = true
	_start("nimbus")


## Zycie z firma `firm` na przystanku juz na 1. pietrze.
func _start(firm: String) -> void:
	Flow.start({"phase.route.random": false, "phase.route.event": {"enabled": true, "before": [2]},
		"phase.route.firms.from_floor": 1, "phase.route.firms.good_chance": float(firm == "nimbus"),
		"phase.route.firms.min_chance": 0.0}, PLAN)


func after_each() -> void:
	Flow.stop()
	Settings.reduce_motion = false
	TranslationServer.set_locale("en")


func _screen() -> Screen:
	var s: Screen = SCENE.instantiate()
	add_child_autofree(s)
	assert_true(Flow.until(PhaseSystem.EVENT))
	s.sync(Run.snapshot())
	return s


func _offer(firm: String, coins := 5000) -> Screen:
	_start(firm)
	var s := _screen()
	for cur: StringName in [&"blood", &"souls", &"scrap"]:
		Run.spend(cur, Run.currency_value(cur), &"test")
		if coins > 0:
			Run.earn(cur, coins, &"test")
	s._enter(firm)
	s.sync(Run.snapshot())
	return s


func _texts(n: Node) -> String:
	var out := ""
	for l: Node in n.find_children("*", "Label", true, false):
		out += (l as Label).text + "\n"
	return out


func test_opens_with_door_then_contracts() -> void:
	var s := _screen()
	assert_true(s.visible)
	assert_true(s.at_doors())
	assert_eq(s.doors.buttons.size(), 1)
	var t := _texts(s.doors)
	assert_string_contains(t, Bits.risk(Run.side_deals.risk_of("nimbus")))
	s.doors.buttons[0].pressed.emit()
	s.sync(Run.snapshot())
	assert_false(s.at_doors())
	assert_between(s.papers.size(), 2, 3)
	for p in s.papers:
		assert_eq(str(p.deal["firm"]), "nimbus")


func test_numbers_are_on_the_paper() -> void:
	for firm: String in ["nimbus", "sulphur"]:
		var s := _offer(firm)
		for p in s.papers:
			var t := _texts(p)
			var d := p.deal
			assert_string_contains(t, "+%d%%" % roundi(float(d["risk_pct"])))
			assert_string_contains(t, Bits.chance_change(d))
			for cur: String in d["cost"]:
				assert_string_contains(t, str(d["cost"][cur]))
			assert_false("{" in t, "podstawione liczby: %s" % d["id"])
		Flow.stop()


## Siarka: ilustracja autora z postacią na całym ekranie, bez wycinanej postaci na wierzchu.
func test_sulphur_illustration() -> void:
	var s := _offer("sulphur")
	var bg := s.find_child("SceneBg", true, false) as TextureRect
	assert_not_null(bg)
	assert_eq(bg.texture, UiAssets.texture(&"deal_hell_bg"))
	assert_true(Rect2(bg.position, bg.size).encloses(Rect2(0, 0, 1920, 1080)), "zakrywa ekran")
	assert_false(s._rep.visible)
	assert_true(UiAssets.has(&"deal_hell_bg_light"))
	assert_string_contains(str(UiAssets.entry(&"deal_hell_bg")["file"]), "sulphur_office_amber", "wersja siarkowa")


## Drzwi Siarki: ta sama ilustracja w tle i za skrzydłem, bez kantorka i wycinanej postaci.
func test_sulphur_doors_show_the_illustration() -> void:
	_start("sulphur")
	var s := _screen()
	assert_true(s.at_doors())
	var tex := UiAssets.texture(&"deal_hell_bg")
	var shown := s.find_children("SceneBg", "TextureRect", true, false)
	assert_eq(shown.size(), 2, "tło ekranu i widok za drzwiami")
	for t: TextureRect in shown:
		assert_eq(t.texture, tex)
	assert_true(Rect2(shown[0].position, shown[0].size).encloses(Rect2(0, 0, 1920, 1080)), "tło zakrywa ekran")
	assert_true(s.doors.is_ancestor_of(shown[1]))
	assert_true(Rect2(shown[1].position, shown[1].size).encloses(Screen.Doors.LEAF), "zakrywa światło drzwi")
	for id: StringName in [&"deal_hell_booth", &"deal_hell_rep"]:
		assert_false(UiAssets.has(id), "stara grafika w archiwum: %s" % id)


func test_sign_goes_through_logic() -> void:
	var s := _offer("nimbus")
	var id := str(s.papers[0].deal["id"])
	s.sign_deal(id)
	assert_true(s.locked())
	assert_true(s.papers[0].is_stamped())
	assert_true(Run.side_deals.is_open(), "decyzja dopiero po odcisku")
	await wait_until(func() -> bool: return Run.side_deals.is_signed(id), 5.0)
	assert_true(Run.side_deals.is_signed(id))
	s.sync(Run.snapshot())
	assert_false(s.visible)
	assert_ne(Run.phase.phase, PhaseSystem.EVENT)


func test_decline_upsets_and_leaves() -> void:
	var s := _offer("sulphur")
	s.refuse()
	assert_false(s._rep.visible, "postać jest na ilustracji")
	assert_has(range(Bits.LINES).map(func(i: int) -> String: return Bits.line("sulphur", "DECLINE", i)), s.rep_line())
	s.hurry()
	assert_eq(Run.side_deals.signed.size(), 0)
	assert_ne(Run.phase.phase, PhaseSystem.EVENT)


func test_no_money_blocks_and_says_why() -> void:
	var s := _offer("nimbus", 0)
	for p in s.papers:
		assert_true(p.button.disabled)
		assert_string_contains((p.find_child("Have", true, false) as Label).text, tr("WHY_NO_CURRENCY"))
		s.sign_deal(str(p.deal["id"]))
	assert_false(s.locked())


func test_walk_past() -> void:
	var s := _screen()
	s.refuse()
	s.hurry()
	assert_ne(Run.phase.phase, PhaseSystem.EVENT)


## Pismo maszynowe zawija się i maleje; sprawdza, że każdy druk mieści się w swoim polu.
func test_texts_fit() -> void:
	for loc: String in ["en", "pl"]:
		TranslationServer.set_locale(loc)
		for o: Dictionary in DB.side_deals["offers"]:
			var p := Paper.new()
			add_child_autofree(p)
			p.setup(Run.side_deals.offer_json(str(o["id"])))
			for n: Node in p.find_children("*", "Label", true, false):
				var l := n as Label
				if l.autowrap_mode == TextServer.AUTOWRAP_OFF:
					continue
				assert_lte(l.position.x + l.size.x, Paper.SIZE.x, "%s %s szerokość: %s" % [loc, o["id"], l.text])
				var h := l.get_theme_font(&"font").get_multiline_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, l.size.x,
					l.get_theme_font_size(&"font_size")).y
				assert_lte(h, l.size.y + 1.0, "%s %s: %s" % [loc, o["id"], l.text])


func test_hud_only_with_contracts() -> void:
	var h := Hud.new()
	add_child_autofree(h)
	h.sync(Run.side_deals.to_json(), 0.0)
	assert_false(h.shown())
	assert_true(Flow.until(PhaseSystem.EVENT))
	Run.side_deals.choose_door("sulphur", 2)
	Run.side_deals.offered.assign(["overpressure"])
	Run.side_deals.accept("overpressure")
	h.sync(Run.side_deals.to_json(), 0.0)
	assert_true(h.shown())
	assert_string_contains(h._label.text, "100")
	Run.side_deals.on_controller()
	h.sync(Run.side_deals.to_json(), 0.0)
	assert_false(h.shown())
	assert_not_null(h._note, "stempel unieważnienia")


## Znak firmy przy pasku trasy: jeden na firmę, w dymku zysk i haczyk z liczbami z danych; unieważniona umowa znika.
func test_firm_sign_only_with_contracts() -> void:
	var h := Signs.new()
	add_child_autofree(h)
	h.sync(Run.side_deals.to_json())
	assert_eq(h.get_child_count(), 0)
	assert_true(Flow.until(PhaseSystem.EVENT))
	for id: String in ["overpressure", "head_contract", "merit_bonus"]:
		Run.earn(&"blood", 5000, &"test")
		Run.side_deals.offered.assign([id])
		Run.side_deals.accept(id)
	h.sync(Run.side_deals.to_json())
	assert_eq(h.get_child_count(), 2)
	for id: String in ["overpressure", "head_contract"]:
		var d: Dictionary = Run.side_deals.offer_json(id)
		var t := (h.get_node("Sign_sulphur") as Control).tooltip_text
		assert_string_contains(t, Bits.text(d["gain_key"], d["gain_args"]))
		assert_string_contains(t, tr("SIDE_UI_CATCH") + ": " + Bits.text(d["price_key"], d["price_args"]))
	assert_string_contains((h.get_node("Sign_nimbus") as Control).tooltip_text, tr("SIDE_UI_PAID"))
	Run.side_deals.on_controller()
	Run.side_deals.on_controller()
	h.sync(Run.side_deals.to_json())
	assert_null(h.get_node_or_null("Sign_sulphur"))


## NIMB ma za sobą niebo autora w obu krokach, a zdania stopki ciemną tabliczkę; Siarka bez zmian.
func test_nimbus_stands_in_the_sky() -> void:
	for firm: String in ["nimbus", "sulphur"]:
		_start(firm)
		var s := _screen()
		for step in 2:
			var sky := s._stage.get_node_or_null(^"Sky") as TextureRect
			assert_eq(sky != null, firm == "nimbus", firm)
			assert_eq(s._stage.get_node_or_null(^"Notes") != null, firm == "nimbus", firm)
			if step == 0:
				s._enter(firm)
				s.sync(Run.snapshot())
				await get_tree().process_frame
		Flow.stop()
