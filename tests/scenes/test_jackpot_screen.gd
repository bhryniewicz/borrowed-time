# Ekran wyboru po jackpocie (PhaseOfferFlow.jackpot): te same druki co premia, prawdziwe poziomy i liczby z
# `run.jackpot.options`, stempel = `jackpot_pick`, bez wyjścia bez wyboru; poziom na pasku perków.
extends GutTest

const Flow := preload("res://tests/fixtures/phase_flow.gd")
const GiftCard := preload("res://scripts/ui/encounter/gift_card.gd")
const Levels := preload("res://scripts/systems/perk_levels.gd")
const POOL: Array = ["careful_hands", "chalk_outline", "ripe_sinners", "quartz_seed"]
const WAIT_S := 3.0

var _flow: PhaseOfferFlow


func before_each() -> void:
	Settings.reduce_motion = true


func after_each() -> void:
	Flow.stop()
	Settings.reduce_motion = false
	TranslationServer.set_locale("en")


func _open(perks: Array = ["careful_hands"], levels := {}) -> ChoiceFullscreen:
	Flow.start({"phase.reward.pool": POOL}, Flow.PLANS, Flow.SEED, {"perks": perks, "perk_levels": levels})
	_flow = PhaseOfferFlow.new()
	add_child_autofree(_flow)
	_hit()
	return _flow.jackpot


func _hit() -> void:
	Run.jackpot.request(1)
	Hourglass.push_pause(Hourglass.PAUSE_REELS_BONUS_ANIM)
	GameAPI.advance(1)
	_flow.sync(Run.snapshot())
	assert_eq(_flow.jackpot.state, ChoiceFullscreen.St.HIDDEN, "najpierw pokaz nagrody")
	Hourglass.pop_pause(Hourglass.PAUSE_REELS_BONUS_ANIM)
	GameAPI.advance(1)
	_flow.sync(Run.snapshot())


func _texts(n: Node) -> String:
	return "\n".join(n.find_children("*", "Label", true, false).map(func(l: Label) -> String: return l.text))


func test_sheets_come_from_the_options() -> void:
	for loc: String in ["pl", "en"]:
		TranslationServer.set_locale(loc)
		var s := _open()
		assert_eq(s.state, ChoiceFullscreen.St.OPEN)
		assert_eq([s._title.text, s._line.text], [tr("UI_JACKPOT_TITLE"), tr("UI_JACKPOT_LINE")])
		assert_eq(s.forms().size(), Run.jackpot.options.size())
		for i in s.forms().size():
			var o: Dictionary = Run.jackpot.options[i]
			var f := s.forms()[i]
			var t := _texts(f)
			assert_string_contains(t, tr(str(o["name_key"])).to_upper())
			assert_string_contains(t, "J-%d" % (i + 1))
			assert_eq(f.find_child("Upgrade", true, false) != null, o["kind"] == "upgrade")
			assert_eq(f.find_child("Change", true, false) != null, o["kind"] == "upgrade")
			assert_eq(t.contains(tr("UI_JACKPOT_NEW_FMT").format({"n": 1})), o["kind"] == "new")
			assert_false("{" in t)
		Flow.stop()


func test_stamp_takes_the_card_and_closes() -> void:
	var s := _open(["careful_hands"], {"careful_hands": 2})
	assert_eq([s.forms()[0].opt["level"], s.forms()[0].opt["next_level"]], [2, 3])
	s.pick(0)
	assert_eq(GameAPI.overlay(), Hourglass.PAUSE_JACKPOT, "decyzja dopiero po zgaszeniu ekranu")
	await wait_for_signal(s.closed, WAIT_S)
	assert_eq(Run.perk_level(&"careful_hands"), 3)
	assert_eq(GameAPI.overlay(), &"")
	_flow.sync(Run.snapshot())
	assert_false(s.visible)
	_hit()
	assert_eq(s.state, ChoiceFullscreen.St.OPEN, "następny jackpot znowu otwiera wybór")


func test_no_way_out_without_a_choice() -> void:
	var s := _open()
	for k: Key in [KEY_ESCAPE, KEY_SPACE]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = true
		get_viewport().push_input(e, true)
	assert_eq([s.state, GameAPI.overlay()], [ChoiceFullscreen.St.OPEN, Hourglass.PAUSE_JACKPOT])


func test_nothing_to_give_opens_no_screen() -> void:
	var top := {}
	for id: String in POOL:
		top[id] = (DB.perk(StringName(id)) as PerkDef).max_level()
	var s := _open(POOL, top)
	assert_eq([s.state, GameAPI.overlay()], [ChoiceFullscreen.St.HIDDEN, &""])


func test_menu_hides_the_choice_and_brings_it_back() -> void:
	var s := _open()
	assert_true(Flow.act(&"open_menu"))
	_flow.sync(Run.snapshot())
	assert_false(s.visible)
	Flow.act(&"resume")
	_flow.sync(Run.snapshot())
	assert_eq(s.state, ChoiceFullscreen.St.OPEN)


## Opis z obiema liczbami: znaczniki tylko przy tych, które się zmieniają; każdy perk z poziomami mieści się na druku
## jackpota i u Mentora, w obu językach.
func test_changed_text_fits() -> void:
	var box := ChoiceSheet.DESC.size - Vector2(0, ChoiceSheet.KIND_H + ChoiceSheet.KIND_GAP)
	for loc: String in ["pl", "en"]:
		TranslationServer.set_locale(loc)
		for r: Resource in DB.all(&"perks"):
			var def := r as PerkDef
			for n in range(1, def.max_level()):
				var s := ChoiceChange.changed(def.desc_key, Levels.args_at(def, n), Levels.args_at(def, n + 1))
				assert_gt(s.count(ChoiceChange.MARKS[1]), 0, "%s: co rośnie" % def.id)
				for b: Array in [[box, ChoiceSheet.DESC_MIN_PX], [GiftCard.ABOUT.size, GiftCard.ABOUT_MIN_PX]]:
					var rows := ChoiceChange._wrap(s, b[1], b[0].x)
					assert_lte(rows.size() * ChoiceChange._line_h(b[1]) - ChoiceChange.LEAD, b[0].y,
						"%s: %s" % [loc, def.id])
	var same := ChoiceChange.changed("PERK_RIPE_SINNERS_DESC", {"n": "1"}, {"n": "1"})
	assert_eq(same, tr("PERK_RIPE_SINNERS_DESC").format({"n": "1"}))


## Podpis pokazu sejfu nie obiecuje monety; nagroda zastępcza zostaje kwotą.
func test_prize_caption() -> void:
	assert_eq(ReelBonusPrizeCaption.what_text({"res": "perk", "amount": 1}), tr("UI_JACKPOT_TITLE").to_upper())
	assert_eq(ReelBonusPrizeCaption.what_text({"res": "blood", "amount": 200}), "+200")


func test_perk_without_art_gets_a_stand_in() -> void:
	var c := {"perk": "nowy", "icon_id": "icon_perk_nowy", "name_key": "X", "desc_key": "X", "desc_args": {},
		"desc_args_from": {}, "level_from": 0, "level_to": 1, "max_level": 1}
	var d := ChoiceOffers.jackpot(c)
	assert_true(UiAssets.has_file(StringName(str(d["photo"]))))
	assert_eq(d["kind"], tr("UI_PERK_PICK_NEW"), "bez poziomów – sam nowy perk")


func test_strip_item_has_the_real_level() -> void:
	var def := DB.perk(&"careful_hands") as PerkDef
	var it := PerkStrip.perk_item(def, 2)
	assert_eq([it["level"], it["max_level"]], [2, 3])
	assert_string_contains(it["desc"], "75")
	assert_string_contains(PerkStrip.perk_item(def)["desc"], "50")
