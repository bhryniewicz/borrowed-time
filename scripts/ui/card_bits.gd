# Klocki UI M8 (Koperty, Karty Losu, Ręka): teksty kart i Kopert z kluczy (tr), ikony, ceny Kopert, panele.
# Nic nie liczy – formatuje to, co podał stan (sesja Koperty / Ręka / sklep z available_actions).
# Kontrakt danych (Q-151, API.md §4.6): `run.envelopes` (sklep, sesja, Drobny Druk), `run.hand`, `run.demon.offer`.
class_name CardBits
extends RefCounted

const CARD := Vector2(240, 344)  # FateCard 120×172 ×2
const ART_AT := Vector2(12, 36)  # okno ilustracji ramki 6,18 ×2
const ART := Vector2(216, 144)
const ART_PX := Vector2i(108, 72)
const ENVELOPES: Array[StringName] = [&"grey", &"red", &"ash", &"black"]  # sklep (Drobny Druk tylko od demona)
const ENV_SMALL := Vector2(68, 48)  # ikona Koperty (EnvelopeRow, FINE PRINT) – stara 34×24 ×2 / v3 68×48 ×1
const ENV_LG := Vector2(198, 138)  # Koperta na stole – stara 66×46 ×3 / v3 132×92 (×1,5, filtr liniowy)
const CHIP := Vector2(32, 32)  # żeton EffectChip – stary 16×16 ×2 / v3 64×64 (z 128, Lanczos)


## Grafika Kopert i kart w STAŁYM rozmiarze ekranu `screen` (px 1920×1080), niezależnie od rozdzielczości pliku
## (pixel art ×2/×3 czy ilustracja v3); filtr z manifestu (UiAssets).
static func fit(r: TextureRect, id: StringName, screen: Vector2) -> void:
	UiAssets.fit(r, id, screen, false)


static func sprite(id: StringName, screen: Vector2) -> TextureRect:
	return UiAssets.boxed(id, screen, false)


## Tłumaczenie z rezerwą: brak klucza → `fallback` (nie pokazujemy surowego klucza).
static func tr_or(key: String, fallback: String, args: Dictionary = {}) -> String:
	if key == "":
		return fallback
	var t := TranslationServer.translate(key)
	if t == key:
		return fallback
	return t.format(args) if not args.is_empty() else t


## Nazwa karty: `name_key` z sesji / `CARD_<ID>_NAME` (Projektant); rezerwa – id wielkimi literami.
static func card_name(c: Dictionary) -> String:
	var id := str(c.get("id", c.get("card", "")))
	var key := str(c.get("name_key", "CARD_%s_NAME" % id.to_upper()))
	return tr_or(key, id.replace("_", " ").to_upper())


## Opis karty: `desc_key` + `desc_args` (liczby z danych – UI ich nie liczy).
static func card_desc(c: Dictionary) -> String:
	var id := str(c.get("id", c.get("card", "")))
	var key := str(c.get("desc_key", "CARD_%s_DESC" % id.to_upper()))
	return tr_or(key, "", c.get("desc_args", {}))


## Etykieta górnego paska karty: `RODZAJ · CZAS` (`BOON · NOW`, `PACT · HAND`, `BLESSING · LIFE`). Liczby
## (ładunki, czasy) stoją w opisie karty (`desc_args`) – snapshot nie ma osobnych pól (Q-151).
static func kind_line(c: Dictionary) -> String:
	var kind := str(c.get("kind", ""))
	var k := tr_or("CARD_KIND_%s" % kind.to_upper(), kind.to_upper())
	var right := ""
	match str(c.get("timing", "")):
		"hand":
			right = TranslationServer.translate("UI_TIMING_HAND")
		"life":
			right = TranslationServer.translate("UI_TIMING_LIFE")
		"instant":
			right = TranslationServer.translate("UI_TIMING_NOW")
	return k if right == "" else "%s · %s" % [k, right]


## Id ilustracji karty: `art_id` ze stanu (FateCardDef.art_id), rezerwa `card_art_<id>`.
static func art_id(c: Dictionary) -> StringName:
	var a := str(c.get("art_id", ""))
	return StringName(a) if a != "" else StringName("card_art_%s" % str(c.get("id", c.get("card", ""))))


## Powód blokady akcji (`why_disabled`) słowami – klucze `WHY_*`.
static func why_text(why: String) -> String:
	return tr_or("WHY_%s" % why.to_upper(), why.to_upper()) if why != "" else ""


## Klauzula Popielatej (`CLAUSE · HASTE ×2 · 0:15`) – `CARD_<id>_CLAUSE` (Projektant) z liczbami `args` z sesji
## (desc_args karty-klauzuli, F9); rezerwa – nazwa karty-klauzuli (`key`).
static func clause_text(c: Dictionary) -> String:
	var cl: Variant = c.get("clause", null)
	if not (cl is Dictionary) or (cl as Dictionary).is_empty():
		return ""
	var d := cl as Dictionary
	var args: Dictionary = d.get("args", {})
	var name_key := str(d.get("key", ""))
	var body := tr_or(name_key, str(d.get("id", "")).replace("_", " ").to_upper())
	var id := str(d.get("id", ""))
	if id != "":
		body = tr_or("CARD_%s_CLAUSE" % id.to_upper(), body, args)
	return TranslationServer.translate("UI_CARD_CLAUSE_FMT").format({"text": body})


## Karta zastępcza (FateCardDef.fallback_card – reguła mechaniki/10): `IF NONE: DEMON'S HUNGER`; "" = brak.
## Odczyt definicji z DB (dane statyczne, UI nic nie liczy).
static func fallback_text(c: Dictionary) -> String:
	var id := str(c.get("id", c.get("card", "")))
	if id == "":
		return ""
	var def: Resource = DB.get_def(&"fate_cards", StringName(id))
	if def == null:
		return ""
	var fb := str(def.get(&"fallback_card"))
	if fb == "":
		return ""
	return TranslationServer.translate("UI_CARD_FALLBACK_FMT").format({"name": card_name({"id": fb})})


## Podpis pod kartą w Ręce: zagranie (Ofiara → Zsyp, Pakt → demon).
static func hand_caption(c: Dictionary) -> String:
	match str(c.get("kind", "")):
		"summon":
			return TranslationServer.translate("UI_GOES_TO_CHUTE")
		"pact":
			return TranslationServer.translate("UI_SIGNED_WITH_DEMON")
	return TranslationServer.translate("UI_PLAY_NOW")


## Nazwa Koperty: krótka (`RED` – wiersz sklepu) albo pełna (`THE RED ENVELOPE` – nagłówek stołu).
static func env_name(id: String, full := false) -> String:
	var short := tr_or("ENV_%s_SHORT" % id.to_upper(), id.replace("_", " ").to_upper())
	if not full:
		return short
	if id == "fine_print":
		return tr_or("ENV_FINE_PRINT_NAME", TranslationServer.translate("UI_FINE_PRINT"))
	return tr_or("ENV_%s_NAME" % id.to_upper(), TranslationServer.translate("UI_ENV_TITLE_FMT").format({"name": short}))


## Sposób otwarcia (reguła Koperty, nie zawartość – D106): `3 CARDS · ALL ARE YOURS` / `PICK ONE · …`.
static func mode_line(mode: String, n: int) -> String:
	match mode:
		"one_of":
			return TranslationServer.translate("UI_ENV_MODE_ONE")
		"blind":
			return TranslationServer.translate("UI_ENV_MODE_BLIND")
		"all_or_nothing":
			return TranslationServer.translate("UI_ENV_MODE_SIGN")
	return TranslationServer.translate("UI_ENV_MODE_ALL").format({"n": n})


## Krótki podpis wiersza sklepu (liczba kart i sposób – reguła, bez zawartości/rodzajów/szans – D106).
static func row_line(mode: String, n: int) -> String:
	match mode:
		"one_of":
			return TranslationServer.translate("UI_ENV_ROW_PICK_FMT").format({"n": n})
		"blind":
			return TranslationServer.translate("UI_ENV_ROW_ONE")
	return TranslationServer.translate("UI_ENV_ROW_CARDS_FMT").format({"n": n})


## Nazwa rzadkości 1–7 (`UI_RARITY_<n>` – D179, podpis pod odkrytą kartą i legenda; nazwy ROBOCZE).
static func rarity_name(r: int) -> String:
	return tr_or("UI_RARITY_%d" % clampi(r, 1, 7), str(r))


## Podpis rzadkości odkrytej karty: `3 RARE` (liczba + nazwa).
static func rarity_caption(r: int) -> String:
	return TranslationServer.translate("UI_RARITY_CAPTION_FMT").format({"n": clampi(r, 1, 7), "name": rarity_name(r)})


static func mmss(s: float) -> String:
	return Hourglass.format_seconds(maxi(0, ceili(s)))


## Cena Koperty w ramce `scab` (makieta EnvelopeRow): wiersze Krew / Dusze / piasek, `NO. n` nad ceną, gdy
## kupiona już n razy; `FREE ×n` zamiast ceny (Talia, D89). `poor` → liczby `alarm` (F9).
static func price_box(price: Dictionary, bought := 0, free := 0, poor := false) -> PanelContainer:
	var p := SchemBits.box(Pal.BLOOD if not poor else Pal.VOID_2, 3, Vector4(10, 6, 10, 6), Pal.INK)
	p.custom_minimum_size = Vector2(108, 0)
	var col := UiBits.vbox(4)
	if free > 0:
		col.add_child(UiBits.label(TranslationServer.translate("UI_FREE_FMT").format({"n": free}), &"LabelLabel",
			Pal.BONE))
	else:
		if bought > 0:
			col.add_child(UiBits.label(TranslationServer.translate("UI_ENV_NO_FMT").format({"n": bought + 1}),
				&"LabelLabel", Pal.BONE_SHADE))
		for cur: String in ["blood", "souls"]:
			if int(price.get(cur, 0)) > 0:
				col.add_child(RoomBits.price_row(cur, int(price[cur]), &"LabelLabel", poor))
		if float(price.get("sand_s", 0.0)) > 0.0:
			var row := UiBits.hbox(6)
			row.add_child(UiBits.icon(&"ui_hourglass_small", 2))
			var l := UiBits.label(mmss(float(price["sand_s"])), &"LabelLabel", Pal.ALARM if poor else null)
			row.add_child(l)
			col.add_child(row)
	for ch in col.get_children():
		(ch as Control).size_flags_horizontal = Control.SIZE_SHRINK_END
	p.add_child(col)
	return p


## Prostokąt z kolorem (ramki, tła) – bez AA.
static func rect(color: Color, at: Vector2, sz: Vector2) -> ColorRect:
	var r := ColorRect.new()
	r.color = color
	r.position = at
	r.size = sz
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return r


## Obrys 4 px (zaznaczenie `PICKED` – `bone`) wokół prostokąta 0,0 → sz, na zewnątrz.
static func outline(parent: Control, sz: Vector2, color: Color, w := 4, gap := 4) -> void:
	var o := float(w + gap)
	parent.add_child(rect(color, Vector2(-o, -o), Vector2(sz.x + 2 * o, w)))
	parent.add_child(rect(color, Vector2(-o, sz.y + gap), Vector2(sz.x + 2 * o, w)))
	parent.add_child(rect(color, Vector2(-o, -o), Vector2(w, sz.y + 2 * o)))
	parent.add_child(rect(color, Vector2(sz.x + gap, -o), Vector2(w, sz.y + 2 * o)))


## Wiersze sklepu Kopert ze stanu (`run.envelopes`) + akcje darmowej Koperty z Talii (`buy_envelope {free: true}`):
## [{id, mode, cards, price, bought, free, enabled, why_disabled, current}]. D106: bez zawartości i szans.
static func shop_rows(env: Dictionary, actions: Array, current := "") -> Array:
	var free_ok := {}
	for a: Dictionary in actions:
		if str(a.get("id", "")) == "buy_envelope" and bool((a.get("params", {}) as Dictionary).get("free", false)) \
				and bool(a.get("enabled", false)):
			free_ok[str(a["params"].get("envelope", ""))] = true
	var out: Array = []
	for r: Dictionary in env.get("shop", []):
		var id := str(r.get("envelope", ""))
		var free := int(env.get("free", 0)) if free_ok.has(id) else 0
		out.append({"id": id, "mode": str(r.get("mode", "all")), "cards": int(r.get("cards", 3)),
			"price": r.get("price", {}), "bought": int(r.get("bought", 0)), "free": free,
			"enabled": free > 0 or bool(r.get("enabled", false)), "why_disabled": "" if free > 0 else str(r.get("why", "")),
			"current": id == current})
	return out


## Zakup z wiersza sklepu: darmowa Koperta z Talii, gdy wiersz ją pokazuje (D89 `FREE`), inaczej płatna.
static func buy(row: Dictionary) -> Dictionary:
	var params := {"envelope": str(row.get("id", ""))}
	if int(row.get("free", 0)) > 0:
		params["free"] = true
	return GameAPI.decide({"id": "buy_envelope", "params": params})
