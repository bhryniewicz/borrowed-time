# Oferty wspólnego wyboru na cały ekran (ChoiceFullscreen) z prawdziwych danych – dla testów i sond. Logika nie zna
# jeszcze poziomów perków, więc „było → będzie” ulepszenia jest przykładowe.
extends RefCounted

const KINDS: Array[String] = ["perk", "ocalony", "kary"]
const PERKS: Array[String] = ["quick_recruit", "sand_reserve", "third_hand"]
const PERKS_TWO: Array[String] = ["sand_reserve", "quick_recruit"]
const FATES: Array[String] = ["alembic", "executioner", "confessor"]
const SHACKLES: Array[String] = ["usury", "short_fuse", "dull_blades", "heavy_sand"]


static func head(kind: String) -> Dictionary:
	match kind:
		"perk":
			return ChoiceOffers.perk_head()
		"ocalony":
			return ChoiceOffers.survivor_head(TranslationServer.translate("UI_REEL_SURVIVOR_SUB"))
	return ChoiceOffers.shackle_head(true)


static func offers(kind: String, n := 3) -> Array:
	match kind:
		"perk":
			return (PERKS_TWO if n == 2 else PERKS).slice(0, n).map(_perk)
		"ocalony":
			return FATES.slice(0, n).map(fate)
	return SHACKLES.slice(0, n).map(_shackle)


static func perk_item(id: String) -> Dictionary:
	return PerkStrip.perk_item(load("res://data/perks/%s.tres" % id) as PerkDef)


static func _perk(id: String) -> Dictionary:
	var it := perk_item(id)
	it["level"] = 0
	if id == "sand_reserve":
		it.merge({"level": 1, "next_level": 2, "was_text": "+0:30", "will_text": "+1:00",
			"delta_text": TranslationServer.translate("UI_PERK_PICK_DEMO_SAND")}, true)
	return ChoiceOffers.perk(it)


static func fate(id: String, why := "") -> Dictionary:
	return ChoiceOffers.survivor({"key": id, "photo": id, "enabled": why == "",
		"name": TranslationServer.translate("UI_FATE_" + id.to_upper()),
		"desc": TranslationServer.translate("UI_FATE_%s_DESC" % id.to_upper())})


static func _shackle(id: String) -> Dictionary:
	var def := load("res://data/shackles/%s.tres" % id) as ShackleDef
	return {"key": id, "doc": TranslationServer.translate("UI_DECREE_NO_FMT"),
		"name": TranslationServer.translate(def.name_key), "desc": TextFmt.text(def), "photo": String(def.icon),
		"cut": ChoiceOffers.ICON_CUT, "stamp": ChoiceOffers.SHACKLE_STAMP}
