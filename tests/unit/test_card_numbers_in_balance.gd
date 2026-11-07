extends GutTest
# Q-158 / D83: kazda liczba w efektach kart z data/fate_cards/*.tres to sciezka balance.json (cards.*) –
# --override=cards.* dziala na cala talie. Wyjatek: 0/1 techniczne (count 1, charges 1, flaga 1, set 0, n 1).
# Czyta pliki gry wprost (nie DB.all – testy M8 podmieniaja talie na fixture).

const CARDS_DIR := "res://data/fate_cards/"
const TECHNICAL: Array[float] = [0.0, 1.0]


func _cards() -> Array[FateCardDef]:
	var out: Array[FateCardDef] = []
	var names := Array(DirAccess.get_files_at(CARDS_DIR))
	names.sort()
	for f: String in names:
		var n := f.trim_suffix(".remap")
		if n.ends_with(".tres"):
			out.append(load(CARDS_DIR + n) as FateCardDef)
	return out


func _walk(v: Variant, where: String, bad: Array[String], paths: Array[String]) -> void:
	if v is Dictionary:
		for k: Variant in (v as Dictionary):
			_walk((v as Dictionary)[k], "%s.%s" % [where, k], bad, paths)
	elif v is Array:
		for i in (v as Array).size():
			_walk((v as Array)[i], "%s[%d]" % [where, i], bad, paths)
	elif v is int or v is float:
		if not TECHNICAL.has(float(v)):
			bad.append("%s = %s" % [where, v])
	elif (v is String or v is StringName) and String(v).begins_with("cards."):
		paths.append("%s -> %s" % [where, v])


func test_card_effect_numbers_are_balance_paths() -> void:
	var cards := _cards()
	assert_gt(cards.size(), 48, "talia gry (katalog + D107)")
	var bad: Array[String] = []
	var paths: Array[String] = []
	for c: FateCardDef in cards:
		_walk(c.effects, String(c.id), bad, paths)
	assert_eq(bad, [] as Array[String], "liczby kart -> balance.json cards.* (D83, Q-158)")
	for p: String in paths:
		var key := p.get_slice(" -> ", 1)
		assert_true(DB.balance.has_value(key), "brak klucza %s w balance.json (%s)" % [key, p])


func test_d107_card_override_reaches_effect() -> void:
	# Nowa karta D107 (stolen_evening) – wartosc idzie przez resolve_numbers, wiec override dziala.
	var c := load(CARDS_DIR + "stolen_evening.tres") as FateCardDef
	var before: Variant = DB.balance.get_value("cards.stolen_evening_s")
	DB.balance.override("cards.stolen_evening_s", 123)
	var e := EffectSystem.resolve_numbers(c.effects[0])
	assert_eq(int(e["value"]), 123)
	DB.balance.override("cards.stolen_evening_s", before)
