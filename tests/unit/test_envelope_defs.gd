# Walidacja klas danych M4: EnvelopeDef, FateCardDef (+ efekt).
extends GutTest

const M4 := preload("res://tests/fixtures/m4_cards.gd")
const WEIGHTS: Array[float] = [1.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]


func _errors(problems: PackedStringArray) -> PackedStringArray:
	var out := PackedStringArray()
	for p in problems:
		if not p.begins_with("UWAGA:"):
			out.append(p)
	return out


func test_valid_card_has_no_errors() -> void:
	var c := M4.card(&"ok", FateCardDef.Type.TIME, 1, M4.add_sand(45.0))
	assert_eq(c._validate().size(), 0)


func test_card_without_effect_is_error() -> void:
	var c := M4.card(&"bad", FateCardDef.Type.TIME, 1, null)
	assert_eq(_errors(c._validate()).size(), 1)


func test_card_effect_errors_propagate() -> void:
	var c := M4.card(&"bad", FateCardDef.Type.TIME, 1, M4.add_sand(0.0))
	assert_eq(_errors(c._validate()).size(), 1)


func test_odd_timing_is_warning() -> void:
	var c := M4.card(&"odd", FateCardDef.Type.TIME, 1, M4.add_sand(5.0), FateCardDef.Timing.HAND)
	var p := c._validate()
	assert_eq(_errors(p).size(), 0)
	assert_eq(p.size(), 1)


func test_default_timing_per_type() -> void:
	assert_eq(FateCardDef.default_timing(FateCardDef.Type.SCHEMATIC), FateCardDef.Timing.PERMANENT)
	assert_eq(FateCardDef.default_timing(FateCardDef.Type.KEY), FateCardDef.Timing.PERMANENT)
	assert_eq(FateCardDef.default_timing(FateCardDef.Type.VICTIM), FateCardDef.Timing.HAND)
	assert_eq(FateCardDef.default_timing(FateCardDef.Type.PACT), FateCardDef.Timing.HAND)
	assert_eq(FateCardDef.default_timing(FateCardDef.Type.CURSE), FateCardDef.Timing.INSTANT)


func test_envelope_weights_must_have_seven_values() -> void:
	var short: Array[float] = [1.0, 1.0]
	var e := M4.envelope(&"e", EnvelopeDef.PriceType.BLOOD, 8.0, 3, short)
	assert_gt(_errors(e._validate()).size(), 0)


func test_envelope_weights_sum_positive() -> void:
	var zero: Array[float] = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var e := M4.envelope(&"e", EnvelopeDef.PriceType.BLOOD, 8.0, 3, zero)
	assert_gt(_errors(e._validate()).size(), 0)


func test_envelope_for_sale_needs_price() -> void:
	var e := M4.envelope(&"e", EnvelopeDef.PriceType.SAND, 0.0, 1, WEIGHTS)
	assert_gt(_errors(e._validate()).size(), 0)
	var ev := M4.envelope(&"wax", EnvelopeDef.PriceType.EVENT, 0.0, 5, WEIGHTS)
	assert_eq(_errors(ev._validate()).size(), 0)


func test_envelope_allows_types() -> void:
	var allowed: Array[FateCardDef.Type] = [FateCardDef.Type.PARTS]
	var e := M4.envelope(&"e", EnvelopeDef.PriceType.BLOOD, 8.0, 3, WEIGHTS, allowed)
	assert_true(e.allows(M4.card(&"p", FateCardDef.Type.PARTS, 1, M4.add_sand(1.0))))
	assert_false(e.allows(M4.card(&"t", FateCardDef.Type.TIME, 1, M4.add_sand(1.0))))
	assert_false(e.allows(null))


# Format .tres z EFEKTY.md (wzor dla Projektanta) wczytuje sie poprawnie.
func test_tres_formats_load() -> void:
	var c := load("res://tests/fixtures/card_test_curse.tres") as FateCardDef
	assert_not_null(c)
	assert_eq(c.type, FateCardDef.Type.CURSE)
	assert_eq(c.timing, FateCardDef.Timing.INSTANT)
	assert_true(c.effect is SandSpeedMult)
	assert_almost_eq((c.effect as SandSpeedMult).duration, 20.0, 0.0001)
	assert_eq(_errors(c._validate()).size(), 0)
	var e := load("res://tests/fixtures/envelope_test_grey.tres") as EnvelopeDef
	assert_not_null(e)
	assert_eq(e.rarity_weights.size(), 7)
	assert_eq(e.allowed_types.size(), 3)
	assert_true(e.allows(c))
