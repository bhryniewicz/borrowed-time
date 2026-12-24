extends GutTest
# Wielki bęben bonusu (ReelBonusDrum, 24.12.2026): jedyna runda bonusu – staje na polu z payloadu, nagroda dolicza się
# żetonami jak wygrana linii, schemat gra „zdobyto schemat”; „Ogranicz ruch” – wynik od razu.

const STEP := 1.0 / 60.0
const LIMIT := 2000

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
	assert_lt(_run() * STEP, 2.0)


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


## Autor 25.12.2026: na bębnie tylko symbole – osobny na każdą nagrodę, bez ikon zasobów, liczb i napisów.
func test_fields_are_symbols_only() -> void:
	for st: String in ["a", "b"]:
		var seen := {}
		for d: Dictionary in DB.balance.get_value("reels.bonus.symbols", []):
			var id := StringName("reel_drum_%s_%s" % [st, d["id"]])
			assert_true(UiAssets.has_file(id), "grafika: %s" % id)
			seen[id] = true
		assert_eq(seen.size(), (DB.balance.get_value("reels.bonus.symbols", []) as Array).size())
	var d := _drum()
	d.reset(Run.snapshot()["reels"])
	assert_eq(d._strip.get_child_count(), ReelBonusDrum.FIELDS)
	assert_true(d._strip.find_children("*", "Label", true, false).is_empty(), "pasek pól bez tekstu")
	_throw("big_blood")
	_run()
	assert_true(d.find_children("*", "Label", true, false).is_empty(), "po zatrzymaniu nic nie dopisane")


## Nieużywane pola logiki i starego ekranu nie wracają do UI.
func test_old_reels_removed() -> void:
	for path in ["res://scripts/ui/j4/reel_bonus_reels.gd", "res://scripts/ui/j4/reel_bonus_plaque.gd"]:
		assert_false(ResourceLoader.exists(path), path)
