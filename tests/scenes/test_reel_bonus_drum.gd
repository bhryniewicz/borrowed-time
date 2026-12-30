extends GutTest
# Wielki bęben bonusu (ReelBonusDrum, 24.12.2026): jedyna runda bonusu – staje na polu z payloadu, nagroda dolicza się
# żetonami jak wygrana linii, schemat gra „zdobyto schemat”; „Ogranicz ruch” – wynik od razu.

const STEP := 1.0 / 60.0
const LIMIT := 2000
## nagrody, które czekają na taśmę pokazu (Animator) – na razie na środku stoi sam symbol z bębna
const WITHOUT_TAPE: Array[String] = ["big_scrap"]

var _panel: SidePanelJ4
var _motion := false


func before_each() -> void:
	_motion = Settings.reduce_motion
	Save.enabled = false
	Meta.reset()
	GameAPI.start_life({"seed": 5})
	_panel = SidePanelJ4.new()
	_panel.size = Vector2(SidePanelJ4.frame_width(), 1080)
	add_child_autofree(_panel)
	await get_tree().process_frame  # warstwy pokazu nagrody dochodza odroczone (ReelBonusPrize._attach)


func after_each() -> void:
	Settings.reduce_motion = _motion
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _drum() -> ReelBonusDrum:
	return (_panel.find_child("ReelBonus", true, false) as ReelBonus).drum


## Rzut z nagrodą `id` (waga reszty 0) – bęben rusza ze zdarzenia reels_bonus_spun.
func _throw(id: String) -> Dictionary:
	var bag: Array = (DB.balance.get_value("reels.bonus.symbols", []) as Array).duplicate(true)
	for d: Dictionary in bag:
		d["weight"] = 1 if str(d["id"]) == id else 0
	DB.balance.override("reels.bonus.symbols", bag)
	var p := Run.reels.spin_bonus()
	return p


func _run() -> int:
	var n := 0
	while _drum().busy() and n < LIMIT:
		_drum().advance(STEP)
		n += 1
	return n


func test_stops_on_field_and_pays_like_line_win() -> void:
	var d := _drum()
	d.reset(Run.snapshot()["reels"])
	var res := _panel.find_child("Resources", false, false) as ResourceRowJ4
	var p := _throw("big_blood")
	assert_eq(int(res._held.get(&"blood", 0)), int(p["amount"]), "licznik czeka na żetony")
	var frames := _run()
	assert_lt(frames, LIMIT)
	assert_gt(frames * STEP, d.spin_s(), "obrót, pokaz, wypłata")
	assert_eq(d.face(), int(p["field"]), "bęben stoi na wylosowanym polu")
	assert_eq(int(res._held.get(&"blood", 0)), 0, "żetony doliczone")


func test_reduced_motion_shows_result_at_once() -> void:
	Settings.reduce_motion = true
	var p := _throw("big_souls")
	assert_eq(_drum().face(), int(p["field"]))
	assert_true(_drum()._tokens.is_empty())
	assert_lt(_run() * STEP, 2.0, "bez animacji – krótka nieruchoma klatka")


func test_schematic_plays_found_schematic() -> void:
	Meta.scars = 100000
	var p := _throw("schematic")
	assert_eq(p["res"], "schematic")
	assert_true(_drum().prize.prepared(), "pokaz „zdobyto schemat” gotowy")
	var seen := false
	var n := 0
	while _drum().busy() and n < LIMIT:
		_drum().advance(STEP)
		seen = seen or _drum().prize._active
		n += 1
	assert_true(seen)
	assert_false(_drum().prize.prepared(), "pokaz posprzątany")


func test_fallback_field_shows_what_it_pays() -> void:
	var f := {"sym": "schematic", "res": "blood", "amount": 60, "fallback": true}
	assert_eq(ReelBonusDrum.icon_of(f), ReelBonusDrum.icon_of({"sym": "big_blood", "res": "blood"}))
	assert_false(ReelBonusDrum.is_rare(f))


## Każda nagroda bębna ma własny pokaz na środku pola gry; po nim taśma jest zwolniona, a runda nie dłuższa niż limit.
func test_every_prize_has_its_own_show() -> void:
	Meta.scars = 100000
	var tapes := {}
	for d: Dictionary in DB.balance.get_value("reels.bonus.symbols", []):
		var id := str(d["id"])
		var tape := StringName(ReelBonusPrize.TAPE % id)
		assert_eq(UiAssets.has_file(tape), not WITHOUT_TAPE.has(id), "taśma: %s" % tape)
		if not WITHOUT_TAPE.has(id):
			var ev: Dictionary = UiAssets.entry(tape)["events"]
			assert_true(ev.has_all(["hit", "out", "still"]), "zdarzenia: %s" % tape)
			tapes[UiAssets.entry(tape)["file"]] = true
		_drum().reset(Run.snapshot()["reels"])
		_throw(id)
		assert_true(_drum().prize.prepared(), id)
		assert_eq(_drum().prize._sym, id)
		assert_lt(_drum().prize.length_s(), 4.0, "%s: nie dłużej niż dawny pokaz schematu" % id)
		assert_lt(_run(), LIMIT)
		assert_false(_drum().prize.prepared(), "%s posprzątany" % id)
	assert_eq(tapes.size(), 6, "sześć różnych animacji")


## Autor 24.12.2026: pod pokazem tylko ikona i liczba (bez waluty i opisu), przy schemacie nazwa Maszyny.
func test_caption_is_short() -> void:
	DB.balance.override("phase.reels_sand_mult", 1.0)  # pelne sekundy
	Meta.scars = 100000
	var lang := TranslationServer.get_locale()
	for loc: String in ["pl", "en"]:
		TranslationServer.set_locale(loc)
		for d: Dictionary in DB.balance.get_value("reels.bonus.symbols", []):
			var id := str(d["id"])
			_drum().reset(Run.snapshot()["reels"])
			var p := _throw(id)
			var what := ReelBonusPrizeCaption.what_text(p)
			assert_false(what == "" or what.contains("HUD_") or what.contains("_NAME") or what.contains("{"), what)
			if str(p["res"]) in ["blood", "souls", "scrap"]:
				assert_eq(what, "+%d" % int(p["amount"]))
			elif str(p["res"]) == "sand":
				assert_eq(what, "+" + Hourglass.format_seconds(int(p["amount"])))
			_run()
	TranslationServer.set_locale(lang)
	DB.reset_overrides()


func test_fallback_plays_the_resource_it_pays() -> void:
	var p := {"sym": "schematic", "res": "blood", "amount": 60, "ids": [], "field": 0,
		"fields": [{"sym": "schematic", "res": "blood", "amount": 60, "fallback": true}]}
	assert_eq(ReelBonusPrize.pick(p)["sym"], "big_blood")
	assert_eq(ReelBonusPrizeCaption.what_text(p), "+60")


## Autor 25.12.2026: na bębnie tylko symbole – osobny na każdą nagrodę, bez ikon zasobów, liczb i napisów.
func test_fields_are_symbols_only() -> void:
	for d: Dictionary in DB.balance.get_value("reels.bonus.symbols", []):
		assert_true(UiAssets.has_file(StringName(ReelBonusDrum.ICON_ID % d["id"])), "grafika: %s" % d["id"])
	var d := _drum()
	d.reset(Run.snapshot()["reels"])
	assert_eq(d._syms.size(), (DB.balance.get_value("reels.bonus.symbols", []) as Array).size(), "każde pole raz")
	assert_true(d.find_children("*", "Label", true, false).is_empty(), "pola bez tekstu")
	_throw("big_blood")
	_run()
	assert_true(d.find_children("*", "Label", true, false).is_empty(), "po zatrzymaniu nic nie dopisane")


## Nieużywane pola logiki i starego ekranu nie wracają do UI.
func test_old_reels_removed() -> void:
	for path in ["res://scripts/ui/j4/reel_bonus_reels.gd", "res://scripts/ui/j4/reel_bonus_plaque.gd"]:
		assert_false(ResourceLoader.exists(path), path)


## 29.12.2026: jeden Ocalony na bębnie = ten sam wybór losu co linia 3× – dopiero po powrocie z maszyny bonusowej.
func test_survivor_opens_choice_after_bonus() -> void:
	DB.balance.override("helpers.enabled", true)
	DB.balance.override("helpers.require_free_machine", false)
	var bonus := _panel.find_child("ReelBonus", true, false) as ReelBonus
	var ch := _panel.survivor_choice()
	bonus.state = ReelBonus.St.SPIN
	assert_eq(int(_throw("survivor")["survivor_pending"]), 1)
	for i in 3:
		ch._process(ReelSurvivorChoice.REOPEN_S)
	assert_eq(ch.state, ReelSurvivorChoice.St.HIDDEN, "w trakcie bonusu wybór czeka")
	assert_false(Hourglass.is_paused_by(Hourglass.PAUSE_REELS_SURVIVOR_ANIM))
	_run()
	bonus.state = ReelBonus.St.IDLE
	for i in 3:
		ch._process(ReelSurvivorChoice.REOPEN_S)
	assert_ne(ch.state, ReelSurvivorChoice.St.HIDDEN, "druki losu Ocalonego")
	assert_true(Hourglass.is_paused_by(Hourglass.PAUSE_REELS_SURVIVOR_ANIM), "decyzja – piasek stoi")


## Ocalony bez wolnej opcji: ten sam pokaz, ale podpis i żetony to Dusze, które naprawdę wpłynęły.
func test_routed_survivor_pays_souls() -> void:
	var p := {"sym": "survivor", "res": "survivor", "amount": 1, "ids": [], "field": 0, "survivor_pending": 0,
		"survivor_routed": [ReelSystem.ROUTE_SOULS], "fields": [{"sym": "survivor", "res": "survivor", "amount": 1}]}
	_drum().start(p)
	assert_eq(_drum()._res(), "souls")
	assert_eq(_drum().prize._sym, "survivor")
	assert_eq(ReelBonusPrizeCaption.what_text(_drum()._p), "+%d" % ReelSystem.survivor_souls_value())
	assert_lt(_run(), LIMIT)
