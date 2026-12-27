# ChoiceOffers – treść wspólnego ekranu wyboru (ChoiceFullscreen): nagłówek i druki dla trzech wyborów z gry –
# perk, los Ocalonego, nieprawidłowości (kara). Tylko układa gotowe teksty i id grafik; nic nie liczy.
class_name ChoiceOffers
extends RefCounted

const PERK_ICON := "perk_pick_icon_"  # dokładniejszy zestaw ikon perków
const PHOTO_CUT := Rect2(0.025, 0.03, 0.95, 0.94)  # odbitka `form_photo_*` bez ramki i zszywek
const CURRENCY_ICONS := {"blood": &"icon_blood", "souls": &"icon_soul", "scrap": &"icon_scrap"}
const SHACKLE_STAMP := &"stamp_control_paper"  # karę podbija kontroler, nie firma (autor 24.12.2026)
const DECREE := "decree"  # tag kary DecreeDef w ofercie (reszta to dawne Kajdany)
const ICON_CUT := Rect2(0.07, 0.14, 0.86, 0.715)  # ikona Kajdan bez ramki kafla, na wysokość obiektu


static func _t(key: String) -> String:
	return TranslationServer.translate(key)


# --- perk ---

static func perk_head() -> Dictionary:
	return {"title": _t("UI_PERK_PICK_TITLE"), "line": _t("UI_PERK_PICK_LINE")}


## `it` – {id, icon_id, name_key, desc albo desc_key, price?, level?, next_level?, was_text?, will_text?,
## delta_text?} (PerkStrip.perk_item + poziomy od logiki); `level` = 0 – nowy perk.
static func perk(it: Dictionary) -> Dictionary:
	var fine := PERK_ICON + str(it.get("id", ""))
	var desc := str(it.get("desc", _t(str(it.get("desc_key", "")))))
	if str(it.get("price", "")) != "":
		desc += "\n" + str(it["price"])
	var out := {"key": str(it.get("id", "")), "doc": _t("UI_PERK_PICK_DOC_FMT"), "kind": _t("UI_PERK_PICK_NEW"),
		"name": _t(str(it.get("name_key", ""))), "desc": desc, "pixel": true,
		"photo": fine if UiAssets.has(StringName(fine)) else str(it.get("icon_id", ""))}
	for k: String in ["level", "next_level", "was_text", "will_text", "delta_text"]:
		if it.has(k):
			out[k] = it[k]
	return out


## Wypłata zamiast perka, gdy pula się kończy: `c` – karta z `run.phase.reward.choices` (kind = supply).
static func supply(c: Dictionary) -> Dictionary:
	return {"key": str(c["id"]), "doc": _t("UI_PERK_PICK_DOC_FMT"), "name": _t(str(c["name_key"])),
		"desc": _t(str(c["desc_key"])).format(c["desc_args"]), "pixel_fit": true,
		"photo": String(CurrencySkin.icon(StringName(str(c["icon_id"]))))}


# --- Ocalony ---

static func survivor_head(line: String) -> Dictionary:
	return {"title": _t("UI_REEL_SURVIVOR_TITLE"), "line": line}


## `o` – opcja z SurvivorOptions.
static func survivor(o: Dictionary) -> Dictionary:
	return {"key": o["key"], "doc": _t("UI_FATE_NO_FMT"), "name": o["name"], "desc": o["desc"],
		"photo": "form_photo_%s" % str(o["photo"]), "cut": PHOTO_CUT, "enabled": o["enabled"]}


# --- nieprawidłowości (Kajdany z progu fali i po kontroli) ---

static func shackle_head(by_controller: bool) -> Dictionary:
	return {"title": _t("UI_VISIT_TITLE"), "line": _t("UI_VISIT_LINE" if by_controller else "UI_DECREE_LINE")}


## Druki z bieżącej oferty `run.years_state.offer`.
static func shackles() -> Array:
	var out: Array = []
	for c: Dictionary in (ShackleBits.shackle_state().get("offer", {}) as Dictionary).get("cards", []):
		var it := {"key": str(c.get("id", "")), "doc": _t("UI_DECREE_NO_FMT"), "name": ShackleBits.shackle_name(c),
			"desc": ShackleBits.shackle_desc(c), "photo": String(ShackleBits.icon_id(c)), "cut": ICON_CUT,
			"stamp": SHACKLE_STAMP}
		if str(c.get("tag", "")) == DECREE:
			it.erase("cut")
			it.merge(decree_photo(c), true)
		out.append(it)
	return out


## Zdjęcie kary: rysunek kary (DecreeDef.icon) i mały znak tego, co zabiera (`badge`: perk, pułapka, kryształ, waluta).
## Bez pliku rysunku – zastępczy z pól `fallback` i `badge` wpisu w manifeście, a bez niego duży sam przedmiot kary.
static func decree_photo(c: Dictionary) -> Dictionary:
	var def := DB.get_def(&"decrees", StringName(str(c.get("id", "")))) as DecreeDef
	var art := def.icon if def != null else &""
	var what := _decree_subject(c, art)
	if not UiAssets.has_file(art):
		var e := UiAssets.entry(art)
		art = StringName(str(e.get("fallback", "")))
		what = StringName(str(e.get("badge", ""))) if what == &"" else what
	if art == &"":
		return {"photo": String(what), "pixel_fit": true}
	return {"photo": String(art), "pixel_fit": true, "badge": String(what)}


## Ikona tego, co kara zabiera; `&""` – nie ma czego pokazać (zamknięcie piętra).
static func _decree_subject(c: Dictionary, art: StringName) -> StringName:
	if c.has("currency"):
		return CurrencySkin.icon(CURRENCY_ICONS.get(str(c["currency"]), &""))
	var fine := StringName(PERK_ICON + str(c.get("perk", "")))
	if c.has("perk") and UiAssets.has(fine):
		return fine
	var ic := ShackleBits.icon_id(c)
	return ic if ic != art else &""
