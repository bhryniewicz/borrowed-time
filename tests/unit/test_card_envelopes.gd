# Q-051: FateCardDef.envelopes – wylacznosc karty dla wybranych Kopert (pula, szanse, _validate).
extends GutTest

const M7 := preload("res://tests/fixtures/m7_world.gd")
const EPS := 0.0001


func before_each() -> void:
	M7.reset()


func after_each() -> void:
	M7.restore()


func test_empty_envelopes_fits_every_envelope() -> void:
	var c := _card(&"fx_any", FateCardDef.Type.TIME, 6, [])
	assert_true(c.fits_envelope(M7.BLACK))
	assert_true(c.fits_envelope(M7.WAX))


func test_exclusive_card_only_in_listed_envelope_pool() -> void:
	_only_cards([_card(&"fx_black_only", FateCardDef.Type.TIME, 6, [M7.BLACK]),
		_card(&"fx_any", FateCardDef.Type.TIME, 6, [])])
	assert_true(_pool_ids(M7.BLACK).has(&"fx_black_only"))
	assert_true(_pool_ids(M7.BLACK).has(&"fx_any"))
	assert_false(_pool_ids(M7.WAX).has(&"fx_black_only"), "TIME dozwolony w Lakowej, ale karta tylko do Czarnej")
	assert_true(_pool_ids(M7.WAX).has(&"fx_any"))


func test_exclusive_card_still_needs_allowed_type() -> void:
	# Lakowa testowa nie dopuszcza KLATWY – wpis w envelopes nie omija allowed_types.
	_only_cards([_card(&"fx_curse_wax", FateCardDef.Type.CURSE, 6, [M7.WAX])])
	assert_false(_pool_ids(M7.WAX).has(&"fx_curse_wax"))


func test_chances_exclude_cards_of_other_envelopes() -> void:
	# Jedyna karta rz. 6 jest wylaczna dla Czarnej -> w Lakowej szansa rz. 6 = 0, w Czarnej > 0 (uczciwe szanse).
	_only_cards([_card(&"fx_black_r6", FateCardDef.Type.TIME, 6, [M7.BLACK]),
		_card(&"fx_any_r5", FateCardDef.Type.TIME, 5, []),
		_card(&"fx_black_curse_r5", FateCardDef.Type.CURSE, 5, [M7.BLACK])])
	var wax := EnvelopeSystem.rarity_chances(M7.WAX)
	assert_almost_eq(wax[5], 0.0, EPS)
	assert_almost_eq(wax[4], 1.0, EPS)
	var black := EnvelopeSystem.rarity_chances(M7.BLACK)
	assert_gt(black[5], 0.0)
	assert_false(EnvelopeSystem.card_chances(M7.WAX).has(&"fx_black_r6"))
	assert_false(EnvelopeSystem.card_chances(M7.WAX).has(&"fx_black_curse_r5"))
	assert_almost_eq(float(EnvelopeSystem.outcome_chances(M7.WAX).bad), 0.0, EPS)
	assert_gt(float(EnvelopeSystem.outcome_chances(M7.BLACK).bad), 0.0)
	for i in 2000:
		assert_ne(EnvelopeSystem.draw_card(M7.WAX), &"fx_black_r6")


func test_validate_warns_on_unknown_envelope() -> void:
	var ok := _card(&"fx_ok", FateCardDef.Type.TIME, 6, [&"black"])
	assert_eq(_warnings(ok._validate(), "envelopes"), 0, "black istnieje w data/envelopes/")
	var bad := _card(&"fx_bad", FateCardDef.Type.TIME, 6, [&"no_such_envelope", &"black", &"black"])
	var out := bad._validate()
	assert_eq(_warnings(out, "nie istnieje"), 1)
	assert_eq(_warnings(out, "zdublowane"), 1)
	for line in out:
		assert_true(line.begins_with("UWAGA:"), "tylko ostrzezenia: " + line)
	var empty := _card(&"fx_empty", FateCardDef.Type.TIME, 6, [&""])
	assert_eq(_warnings(empty._validate(), "puste id"), 1)


func _warnings(out: PackedStringArray, needle: String) -> int:
	var n := 0
	for line in out:
		if line.contains(needle):
			n += 1
	return n


func _pool_ids(envelope_id: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	for c in EnvelopeSystem.card_pool(envelope_id):
		out.append(c.id)
	return out


func _only_cards(cards: Array[FateCardDef]) -> void:
	DB._defs[&"cards"] = {}
	for c in cards:
		DB.register(&"cards", c)


static func _card(id: StringName, type: FateCardDef.Type, rarity: int, envs: Array[StringName]) -> FateCardDef:
	var c := FateCardDef.new()
	c.id = id
	c.type = type
	c.rarity = rarity
	c.timing = FateCardDef.default_timing(type)
	c.envelopes = envs
	var eff := AddSandScaled.new()
	eff.ratio = -0.1 if type == FateCardDef.Type.CURSE else 0.1
	c.effect = eff
	return c
