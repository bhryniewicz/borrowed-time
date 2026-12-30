extends GutTest
# TextFmt (Q-095, M5): liczby w opisach z danych – formaty, zrodla (sciezka, @pole, iloczyn), --override, walidacja.


func after_each() -> void:
	DB.reset_overrides()
	TranslationServer.set_locale("en")


func test_formats() -> void:
	assert_eq(TextFmt.fmt(0.1, "pct"), "10")
	assert_eq(TextFmt.fmt(0.025, "pct"), "2.5")
	assert_eq(TextFmt.fmt(0.8, "inv_pct"), "20")
	assert_eq(TextFmt.fmt(1.5, "over_pct"), "50")
	assert_eq(TextFmt.fmt(1.25, "mult"), "×1.25")
	assert_eq(TextFmt.fmt(15, "mmss"), "0:15")
	assert_eq(TextFmt.fmt(75, "mmss"), "1:15")
	assert_eq(TextFmt.fmt(-1, "int"), "-1")
	assert_eq(TextFmt.fmt([25, 50, 100], "list"), "25 / 50 / 100")


func test_sources_and_override() -> void:
	assert_eq(TextFmt.value("counter.discount_pct"), DB.balance.get_value("counter.discount_pct"))
	assert_almost_eq(float(TextFmt.value("counter.discount_sand_s*counter.discount_pct")),
		float(DB.balance.get_value("counter.discount_sand_s")) * float(DB.balance.get_value("counter.discount_pct")), 0.0001)
	var def := DB.machine(&"relic_mill")
	assert_eq(int(TextFmt.value("@crystal_slots", def)), 2)
	assert_eq(int(TextFmt.value("@effect.count", DB.counter_item(&"quartz"))), 1)
	DB.balance.override("counter.discount_pct", 0.3)
	var t := TextFmt.text(DB.counter_item(&"discount"))
	assert_true(t.contains("30%"), "opis idzie za --override: %s" % t)
	assert_false(t.contains("{"))


func test_machine_desc_resolves() -> void:
	for def: Resource in DB.all(&"machines"):
		var t := TextFmt.text(def)
		assert_false(t.contains("{"), t)
		assert_ne(t, "", str(def.get(&"id")))


func test_plural_key() -> void:
	var want := {0: "MANY", 1: "ONE", 2: "FEW", 4: "FEW", 5: "MANY", 11: "MANY", 12: "MANY", 14: "MANY", 21: "MANY",
		22: "FEW", 45: "MANY", 102: "FEW", 112: "MANY", 1002: "FEW", -3: "FEW"}
	for n: int in want:
		assert_eq(TextFmt.plural_key("X", n), "X_" + str(want[n]), str(n))
	assert_eq(TextFmt.plural_key("X", 1102, true), "X_MANY", "1.1k DUSZ")
	assert_eq(TextFmt.plural_key("X", 3, true), "X_FEW")


func test_plural_texts() -> void:
	TranslationServer.set_locale("pl")
	var got: Array = [1, 3, 45].map(func(n: int) -> String: return tr(TextFmt.plural_key("UI_SOULS", n)))
	assert_eq(got, ["EKTOPLAZMY", "EKTOPLAZMY", "EKTOPLAZMY"], "niepoliczalna: po liczbie zawsze dopelniacz")
	assert_eq(tr(TextFmt.plural_key("HUD_REEL_WIN_SOULS", 45, true)).format({"n": 45}), "+45 EKTOPLAZMY")
	for row: Array in [[1, "+1 DEMON"], [2, "+2 DEMONY"], [45, "+45 DEMONÓW"]]:
		assert_eq(tr(TextFmt.plural_key("HUD_REEL_WIN_SURVIVOR", row[0])).format({"n": row[0]}), row[1])
	assert_eq(tr("HUD_REEL_WIN_BLOOD_FMT").format({"n": 45}), "+45 MONET")
	TranslationServer.set_locale("en")
	for n: int in [1, 3, 45]:
		assert_eq(tr(TextFmt.plural_key("UI_SOULS", n)), "ECTOPLASM")


func test_polish_decimal_comma() -> void:
	TranslationServer.set_locale("pl")
	assert_eq(TextFmt.fmt(1.25, "mult"), "×1,25")


func test_validate_clean_and_detects_missing_arg() -> void:
	assert_eq(DB.validate(), [] as Array[String])
	var h := {"desc_key": "COUNTER_DISCOUNT_DESC", "desc_args": {"sand": ["counter.discount_sand_s", "mmss"]}}
	var errs := DB._validate_desc("probe", h, "desc_key", "desc_args")
	assert_gt(errs.size(), 0, "brak {pct} w desc_args")
	var h2 := {"desc_key": "X", "desc_args": {"a": ["no.such.path", "int"], "b": [1, "zly"]}}
	assert_eq(DB._validate_desc("probe", h2, "desc_key", "desc_args").size(), 2)


func test_literal_digit_detection() -> void:
	assert_true(TextFmt.has_literal_digits("+0:15 sand"))
	assert_false(TextFmt.has_literal_digits("+{sand} sand for {pct}%"))
	assert_eq(TextFmt.placeholders("{a} and {b} and {a}"), ["a", "b"] as Array[String])


func test_no_hardcoded_digits_in_m5_m6_scope() -> void:
	# Q-158: perki i krysztaly tez na {x} + desc_args (Q-154 d) – bez filtra.
	assert_eq(DB.desc_warnings(), [] as Array[String],
			"Lada, Kaplica, Maszyny, perki, krysztaly, samouczek, Szczegolni Choru, pomocnicy – liczby z danych (Q-095, Q-125)")


func test_desc_holders_cover_m6() -> void:
	var names: Array = []
	for h: Array in DB._desc_holders():
		names.append(str(h[0]))
	for hd: Resource in DB.all(&"helpers"):
		assert_has(names, "helpers/%s" % hd.get(&"id"))


func test_array_index_in_path() -> void:
	var h := {"effects": [{"value": 5, "every_s": 60}, {"value": 0.05}], "tags": [7, 8]}
	assert_eq(int(TextFmt.value("@effects.0.value", h)), 5)
	assert_eq(int(TextFmt.value("@effects.0.every_s", h)), 60)
	assert_almost_eq(float(TextFmt.value("@effects.1.value", h)), 0.05, 0.0001)
	assert_eq(int(TextFmt.value("@tags.1", h)), 8)
	assert_null(TextFmt.value("@effects.2.value", h), "indeks poza tablica")
	assert_null(TextFmt.value("@effects.-1.value", h), "indeks ujemny")
	assert_null(TextFmt.value("@effects.x.value", h), "indeks nie liczba")
	var spec := {"sand": ["@effects.0.value", "mmss"], "every": ["@effects.0.every_s", "mmss"]}
	assert_eq(TextFmt.args(spec, h), {"sand": "0:05", "every": "1:00"})
	assert_eq(TextFmt.spec_errors({"a": ["@effects.3.value", "int"]}, h).size(), 1)


func test_perk_and_crystal_desc_args_q111() -> void:
	var names: Array = []
	for h: Array in DB._desc_holders():
		names.append(str(h[0]))
	for pd: Resource in DB.all(&"perks"):
		assert_has(names, "perks/%s" % pd.get(&"id"))
	assert_true(names.any(func(n: String) -> bool: return n.begins_with("crystals/quartz/")))
	var c := DB.crystal(&"quartz") as CrystalDef
	c.desc_args = {"x": ["@effects.mech.0.value", "mult"]}
	var h := c.desc_holder(&"mech")
	assert_eq(TextFmt.args(h["desc_args"], h)["x"], TextFmt.fmt(c.value(&"mech", &"trap_rate_mult"), "mult"),
		"sciezka @effects.<rodzina>.<i>.value -> liczba z balance.json")
	c.desc_args = {}
