# ChoiceOffers – treść wspólnego ekranu wyboru (ChoiceFullscreen): nagłówek i druki dla wyborów z gry – perk, los
# Ocalonego, nieprawidłowości (kara), drzwi do następnej sali („Co dalej?”).
# Tylko układa gotowe teksty i id grafik; nic nie liczy.
class_name ChoiceOffers
extends RefCounted

const PERK_ICON := "perk_pick_icon_"  # dokładniejszy zestaw ikon perków
const PHOTO_CUT := Rect2(0.025, 0.03, 0.95, 0.94)  # odbitka `form_photo_*` bez ramki i zszywek
const CURRENCY_ICONS := {"blood": &"icon_blood", "souls": &"icon_soul", "scrap": &"icon_scrap"}
const SHACKLE_STAMP := &"stamp_control_paper"  # karę podbija kontroler, nie firma (autor 24.12.2026)
const SURVIVOR_ICON := &"reel_sym_survivor"  # symbol z automatu obok tytułu
const DECREE := "decree"  # tag kary DecreeDef w ofercie (reszta to dawne Kajdany)
const DEAL := preload("res://scripts/ui/side_deal/side_deal_bits.gd")
const DEAL_DOORS := preload("res://scripts/ui/side_deal/side_deal_doors.gd")
const ROOM_SHOP := "shop"
const ROOM_EVENT := "event"
const ROOM_MYSTERY := "mystery"
const UNKNOWN := "?"
const DOOR_AJAR := 3  # klatka skrzydła: widać i drzwi, i pokój za nimi
const SHOP_VIEW := Rect2(61, -30, 1000, 771)  # lada z kupcem w świetle drzwi
const REP_VIEW := Rect2(314, 126, 416, 512)  # przedstawiciel firmy obok uchylonego skrzydła
const HALL_VIEW := Rect2(108, 40, 707, 600)  # zdjęcie piętra w świetle drzwi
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
	return {"title": _t("UI_REEL_SURVIVOR_TITLE"), "line": line, "icon": SURVIVOR_ICON}


## `o` – opcja z SurvivorOptions: Alembik ma zdjęcie, wypłata – ikonę swojej waluty.
static func survivor(o: Dictionary) -> Dictionary:
	var out := {"key": o["key"], "doc": _t("UI_FATE_NO_FMT"), "name": o["name"], "desc": o["desc"],
		"gain": str(o.get("gain", "")), "enabled": o["enabled"]}
	var cur := str(o.get("currency", ""))
	if CURRENCY_ICONS.has(cur):
		out.merge({"photo": String(CurrencySkin.icon(CURRENCY_ICONS[cur])), "pixel_fit": true})
	else:
		out.merge({"photo": "form_photo_%s" % str(o["photo"]), "cut": PHOTO_CUT})
	return out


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


# --- „Co dalej?” (przystanek `choice` na trasie piętra) ---

static func room_head() -> Dictionary:
	return {"title": _t("UI_ROUTE_CHOICE"), "line": _t("UI_CHOICE_LINE")}


## `o` – wpis z `run.phase.choice.options`, `hall` – id zdjęcia piętra (za drzwiami sali walki).
static func room(o: Dictionary, hall: StringName) -> Dictionary:
	var out := {"key": str(o["id"]), "doc": _t("UI_CHOICE_DOC_FMT"), "name": _t(str(o["name_key"])),
		"desc": _t(str(o["desc_key"])), "layers": room_layers(o, hall), "layers_w": DEAL_DOORS.DOOR_ART.x}
	var note := _t("UI_CHOICE_NO_CREATURES")
	if str(o["kind"]) == ROOM_MYSTERY:  # nie wiadomo nawet, czy w środku są stwory
		note = _t("UI_CHOICE_COUNT_FMT").format({"n": UNKNOWN})
	elif int(o["count"]) > 0:
		note = _t("UI_CHOICE_COUNT_FMT").format({"n": int(o["count"])})
	elif str(o["firm"]) != "":
		note = _t("UI_ROUTE_EVENT_" + str(o["firm"]).to_upper())
	out["kind"] = note.to_upper()
	return out


## Uchylone malowane drzwi, a za nimi pokój: sala piętra, lada Sklepu albo kantorek firmy z przedstawicielem.
## Drzwi „?” są zamknięte: znak na całym skrzydle i nic za nim.
static func room_layers(o: Dictionary, hall: StringName) -> Array:
	var kind := str(o["kind"])
	var firm := str(o["firm"])
	var door := "deal_%s_door_" % DEAL.ART.get(firm, "") if kind == ROOM_EVENT else "choice_%s_door_" % kind
	var out: Array = []
	match kind:
		ROOM_EVENT:
			out = [[UiAssets.texture(DEAL.art(firm, "booth")), Rect2(DEAL_DOORS.BOOTH_AT[firm], DEAL_DOORS.BOOTH)],
				[DEAL.frame(DEAL.art(firm, "rep"), DEAL.POLITE), REP_VIEW]]
		ROOM_MYSTERY:
			out = []
		ROOM_SHOP:
			out = [[UiAssets.texture(&"shop_bg"), SHOP_VIEW]]
		_:
			out = [[UiAssets.texture(hall), HALL_VIEW]]
	out.append([DEAL.frame(StringName(door + "leaf"), 0 if kind == ROOM_MYSTERY else DOOR_AJAR), DEAL_DOORS.LEAF])
	out.append([UiAssets.texture(StringName(door + "frame")), Rect2(Vector2.ZERO, DEAL_DOORS.DOOR_ART)])
	return out
