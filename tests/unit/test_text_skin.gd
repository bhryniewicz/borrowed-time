extends GutTest
# TextSkin (25.12.2026): slownik locale/skins/<skorka>.csv nadpisuje strings.csv wg ui.blood_skin; oryginaly z Krwia
# zostaja i wracaja przy "blood".

const COINS := "res://locale/skins/coins.csv"
const CSV := "res://locale/strings.csv"


func after_each() -> void:
	DB.reset_overrides()
	TextSkin.apply(_skin())
	TranslationServer.set_locale("en")


static func _skin() -> String:
	return str(DB.balance.get_value(TextSkin.SKIN_PATH, TextSkin.DEFAULT))


func _use(skin: String) -> int:
	DB.balance.override(TextSkin.SKIN_PATH, skin)
	return TextSkin.apply(_skin())


func _in(loc: String, key: String) -> String:
	TranslationServer.set_locale(loc)
	return tr(key)


func test_start_loads_skin_from_balance() -> void:
	assert_eq(_skin(), "coins", "domyslna skorka")
	assert_eq(_in("pl", "HUD_BLOOD"), "MONETY", "nalozona przez DB._ready, bez apply w tescie")


func test_coins_override_both_languages_and_survive_locale_change() -> void:
	assert_gt(_use("coins"), 0)
	for i in 2:
		assert_eq(_in("pl", "HUD_BLOOD"), "MONETY")
		assert_eq(_in("en", "HUD_BLOOD"), "COINS")
	assert_eq(_in("pl_PL", "HUD_BLOOD"), "MONETY", "jezyk systemu przed Settings.apply")
	assert_eq(_in("en_US", "HUD_BLOOD"), "COINS")
	assert_eq(_in("pl", "HUD_SAND"), "CZAS", "klucz spoza skorki – oryginal")
	assert_eq(String(TranslationServer.translate("MACHINE_BLOOD_JAR_NAME")), "SKARBONKA")


func test_every_skin_text_is_shown() -> void:
	_use("coins")
	var rows := TextSkin.read(COINS)
	for loc: String in ["en", "pl"]:
		TranslationServer.set_locale(loc)
		for key: String in rows:
			assert_eq(tr(key), rows[key][loc], "%s %s" % [loc, key])


func test_blood_restores_originals() -> void:
	_use("coins")
	assert_eq(_use("blood"), 0)
	var base := TextSkin.read(CSV)
	for loc: String in ["en", "pl"]:
		TranslationServer.set_locale(loc)
		for key: String in TextSkin.read(COINS):
			assert_eq(tr(key), base[key][loc], "%s %s" % [loc, key])
	assert_eq(_in("pl", "HUD_BLOOD"), "KREW")


func test_missing_file_keeps_originals() -> void:
	assert_eq(_use("no_such_skin"), 0)
	assert_eq(_in("pl", "HUD_BLOOD"), "KREW")
	assert_eq(_in("en", "HUD_BLOOD"), "BLOOD")


func test_repeated_apply_does_not_pile_up() -> void:
	_use("coins")
	var n := TranslationServer.get_or_add_domain(&"").get_translations().size()
	_use("coins")
	assert_eq(TranslationServer.get_or_add_domain(&"").get_translations().size(), n)


func test_keys_and_placeholders_match_originals() -> void:
	var base := TextSkin.read(CSV)
	var rows := TextSkin.read(COINS)
	assert_gt(rows.size(), 0)
	var re := RegEx.create_from_string("\\{[^}]*\\}|%[0-9.+-]*[dsf]")
	var marks := func(t: String) -> Array:
		var out: Array = re.search_all(t).map(func(m: RegExMatch) -> String: return m.get_string())
		out.sort()
		return out
	for key: String in rows:
		assert_true(base.has(key), "%s w strings.csv" % key)
		if not base.has(key):
			continue
		assert_eq(rows[key].keys(), ["en", "pl"], key)
		for loc: String in rows[key]:
			assert_ne(str(rows[key][loc]).strip_edges(), "", "%s %s" % [key, loc])
			assert_eq(marks.call(rows[key][loc]), marks.call(base[key][loc]), "znaczniki %s %s" % [key, loc])
