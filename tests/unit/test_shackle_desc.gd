extends GutTest
# Q-184: opisy 6 przerobionych Kajdan (P-059 A) z PRAWDZIWYCH data/shackles/ – EN i PL bez surowych {…},
# liczby z danych: Wyschniete Zyly 7.5 s, Zimny Chor 5%, Gluchy Kat 10 Krwi / 0:30, Slepy Spowiednik 0:06 / 0:30,
# Zardzewiale Tryby 25%, Bunt 15 Krwi + 0:09 / 0:30 (P-065: ×3).

const CASES := {
	"dry_veins": {"en": ["7.5 s"], "pl": ["7,5 s"]},
	"cold_choir": {"en": ["5%"], "pl": ["5%"]},
	"deaf_executioner": {"en": ["10 Blood", "0:30"], "pl": ["10 Krwi", "0:30"]},
	"blind_confessor": {"en": ["0:06", "0:30"], "pl": ["0:06", "0:30"]},
	"rusted_gears": {"en": ["25%"], "pl": ["25%"]},
	"mutiny": {"en": ["15 Blood", "0:09", "0:30"], "pl": ["15 Krwi", "0:09", "0:30"]},
}


func after_each() -> void:
	TranslationServer.set_locale("en")


func test_reworked_shackle_descs() -> void:
	for loc: String in ["en", "pl"]:
		TranslationServer.set_locale(loc)
		for id: String in CASES:
			var def := DB.get_def(&"shackles", StringName(id))
			assert_not_null(def, id)
			if def == null:
				continue
			var t := TextFmt.text(def)
			gut.p("%s %s: %s" % [loc, id, t])
			assert_false(t.contains("{") or t.contains("}"), "%s/%s bez {…}: %s" % [loc, id, t])
			assert_ne(t, String(def.get(&"desc_key")), "%s/%s przetlumaczony" % [loc, id])
			for want: String in CASES[id][loc]:
				assert_true(t.contains(want), "%s/%s zawiera '%s': %s" % [loc, id, want, t])
