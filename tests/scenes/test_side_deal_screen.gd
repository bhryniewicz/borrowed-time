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
const PLAN := [[{"kind": "wave", "count": 1}, {"kind": "wave", "count": 1}, {"kind": "horde", "count": 1}]]


func before_each() -> void:
	Settings.reduce_motion = true
	Flow.start({"phase.route.random": false, "phase.route.event": {"enabled": true, "every_floors": 1, "before": [2]},
		"side_deals.doors.enabled": true, "side_deals.doors.single_chance": 0.0}, PLAN)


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


func test_opens_with_doors_then_contracts() -> void:
	var s := _screen()
	assert_true(s.visible)
	assert_true(s.at_doors())
	assert_eq(s.doors.buttons.size(), 2)
	var t := _texts(s.doors)
	for firm: String in ["nimbus", "sulphur"]:
		assert_string_contains(t, Bits.risk(Run.side_deals.risk_of(firm)))
	s.doors.buttons[1].pressed.emit()
	s.sync(Run.snapshot())
	assert_false(s.at_doors())
	assert_between(s.papers.size(), 2, 3)
	for p in s.papers:
		assert_eq(str(p.deal["firm"]), "sulphur")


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
		before_each()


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
	assert_eq(s._rep.texture, Bits.frame(&"deal_hell_rep", Bits.UPSET))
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


func test_closed_door_and_walk_past() -> void:
	var s := _screen()
	Run.side_deals.doors[0].merge({"open": false, "why": "door_closed"}, true)
	s.sync(Run.snapshot())
	assert_true(s.doors.buttons[0].disabled)
	assert_string_contains(_texts(s.doors), tr("WHY_DOOR_CLOSED"))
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
