extends GutTest
# M8 §12 + D1/D111: karta THE KEY zawsze +1 klucz (nigdy +1 YEAR); uzycie Klucza przez use_key (pomieszczenie /
# +1 SLOT); gdy wszystko otwarte – zostaja slot i year (year NOT YET do M9).

const Fx := preload("res://tests/fixtures/envelope_fixtures.gd")


func before_each() -> void:
	EventBus.disable_log()
	GameAPI.max_ticks = 0
	Meta.reset()
	Fx.install()
	GameAPI.start_life({"seed": 9})
	Run.tutorial.skip_all()


func after_each() -> void:
	GameAPI.end_life(&"test")
	DB.reset_overrides()
	Meta.reset()


func _key_card() -> void:
	Run.envelopes.apply_card(EnvelopeSystem.card_def(&"the_key"))


func _use(target: String) -> Dictionary:
	return GameAPI.decide({"id": "use_key", "params": {"target": target}})


func test_key_adds_counter() -> void:
	_key_card()
	assert_eq(Run.keys, 1)
	assert_eq(int(Run.snapshot()["keys"]), 1)


func test_key_card_never_turns_into_year() -> void:
	for t in Run.backroom.key_targets():
		if t != BackroomSystem.TARGET_SLOT and t != BackroomSystem.TARGET_YEAR:
			Run.add_keys(1, &"test")
			Run.backroom.use_key(t)
	assert_true(Run.backroom.all_open())
	var y := Run.years
	_key_card()
	assert_eq(Run.keys, 1, "wszystko otwarte – nadal klucz")
	assert_eq(Run.years, y, "nie +1 rok")


func test_use_key_opens_room() -> void:
	_key_card()
	var rooms := Run.backroom.key_targets().filter(func(t: StringName) -> bool:
		return t != BackroomSystem.TARGET_SLOT and t != BackroomSystem.TARGET_YEAR)
	if rooms.is_empty():
		pending("brak pomieszczeń za kluczem")
		return
	assert_true(bool(_use(String(rooms[0]))["ok"]))
	assert_true(Run.backroom.is_open(rooms[0]))


func test_use_key_slot_from_card_key() -> void:
	_key_card()
	var s := Run.slots_total
	assert_true(bool(_use("slot")["ok"]))
	assert_eq(Run.slots_total, s + 1, "+1 SLOT do końca życia")


func test_all_open_leaves_slot_and_year_options() -> void:
	DB.balance.override("years.enabled", true)  # 21.12.2026: Lata wylaczone w danych – test starej mechaniki
	for t in Run.backroom.key_targets():
		if t != BackroomSystem.TARGET_SLOT and t != BackroomSystem.TARGET_YEAR:
			Run.add_keys(1, &"test")
			Run.backroom.use_key(t)
	_key_card()
	var acts := GameAPI.available_actions().filter(func(a: Dictionary) -> bool: return a["id"] == &"use_key")
	var targets := acts.map(func(a: Dictionary) -> String: return str(a["params"]["target"]))
	assert_eq(targets, ["slot", "year"])
	var year: Dictionary = acts[1]
	assert_true(bool(year["enabled"]), "+1 YEAR aktywny od M9 (D1)")
