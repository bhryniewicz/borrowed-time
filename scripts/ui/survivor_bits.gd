# Klocki UI M6 (Ocaleni, Chór, Alembik, Próg, pomocnicy): jeden punkt odczytu stanu M6 ze snapshotu + akcji
# i wspólne widoki (ofiara z opaską, ikona/sprite klasy, cena piasku `0:15` / `FREE` – D89).
# Kontrakt odczytu: docs/mechaniki/API.md §2.1 i §4.1 (M6): `run.survivors {cards, threshold}` (wpis `surv`),
# `run.choir`, `run.alembic`, `run.helpers {list, slots}`, `machines[].helper*`; akcje `survivor_*` (karta i Próg),
# `choir_*`, `alembic_*`, `helper_*` z available_actions.
# Faza B: tylko prawdziwy stan (`Run.snapshot()`, `GameAPI.available_actions()`) – bez stanu podstawianego.
# UI nic nie liczy: liczby, ceny i powody blokad – z danych.
class_name SurvivorBits
extends RefCounted

const CLASSES: Array[StringName] = [&"executioner", &"confessor"]
const SPRITE := {&"executioner": &"helper_executioner", &"confessor": &"helper_confessor"}
const ICON := {&"executioner": &"icon_executioner_32", &"confessor": &"icon_confessor_32"}
const NAME_KEY := {&"executioner": "HELPER_EXECUTIONER_NAME", &"confessor": "HELPER_CONFESSOR_NAME"}
## Ofiary v4 (14.11): lewy górny róg opaski na ramieniu – px pliku sprite'a 144×216 (sylwetki v4, każda inna).
const BAND_AT := {
	&"victim_light": Vector2i(44, 93), &"victim_medium": Vector2i(26, 90), &"victim_heavy": Vector2i(23, 88),
	&"victim_innocent": Vector2i(40, 93), &"victim_clockmaker": Vector2i(37, 86), &"victim_smith": Vector2i(27, 90),
	&"victim_usurer": Vector2i(38, 88), &"victim_gambler": Vector2i(38, 83), &"victim_priest": Vector2i(38, 89),
	&"victim_heretic": Vector2i(34, 90), &"victim_peddler": Vector2i(52, 92), &"victim_succubus": Vector2i(86, 92),
}
const BAND_AT_DEFAULT := Vector2i(34, 90)
const VICTIM_SCALE := 3

static func state() -> Dictionary:
	return Run.snapshot() if Run.is_alive else {}


## Karty Ocalonych przy Maszynach (`run.survivors.cards`).
static func survivors() -> Array:
	var sv: Variant = state().get("survivors", {})
	return (sv as Dictionary).get("cards", []) if sv is Dictionary else []


## Próg (`run.survivors.threshold`).
static func threshold() -> Array:
	var sv: Variant = state().get("survivors", {})
	return (sv as Dictionary).get("threshold", []) if sv is Dictionary else []


## Ciężar Ocalonego (`surv.weight`; zapasowo `victim.weight`, gdy `victim` jest wpisem ofiary).
static func weight_of(s: Dictionary) -> StringName:
	var v: Variant = s.get("victim", null)
	var w := str(s.get("weight", (v as Dictionary).get("weight", "light") if v is Dictionary else "light"))
	return StringName(w)


## Wycena w Duszach (`surv.souls_value`).
static func souls_of(s: Dictionary) -> int:
	var v: Variant = s.get("victim", null)
	return int(s.get("souls_value", (v as Dictionary).get("souls", 0) if v is Dictionary else 0))


## Klasa pomocnika z wpisu `helper` (`class`).
static func helper_class(h: Dictionary) -> StringName:
	return StringName(str(h.get("class", "executioner")))


static func choir() -> Dictionary:
	return state().get("choir", {})


static func alembic() -> Dictionary:
	return state().get("alembic", {})


static func helpers() -> Dictionary:
	return state().get("helpers", {})


static func helper_list() -> Array:
	return helpers().get("list", [])


static func actions() -> Array:
	return GameAPI.available_actions() if Run.is_alive else []


## Pierwsza akcja `id` (z listy `ids` po kolei), której parametry zawierają `match`; brak → {}.
static func find(acts: Array, ids: Array, match: Dictionary = {}) -> Dictionary:
	for id: Variant in ids:
		for a: Dictionary in acts:
			if a.get("id") != StringName(str(id)):
				continue
			var ok := true
			var params: Dictionary = a.get("params", {})
			for k: String in match:
				if str(params.get(k, "")) != str(match[k]):
					ok = false
					break
			if ok:
				return a
	return {}


## Akcja decyzji o Ocalonym (`choir` / `alembic` / `recruit`) – ta sama przy Maszynie i na Progu (`survivor_*`,
## API §2.1); `cls` – klasa przy rekrutacji.
static func survivor_action(acts: Array, survivor_id: int, what: String, cls := &"") -> Dictionary:
	var m := {"survivor": survivor_id}
	if cls != &"":
		m["class"] = String(cls)
	return find(acts, ["survivor_%s" % what], m)


## Woła GameAPI.decide z pełnej akcji (tylko włączonej).
static func decide(a: Dictionary) -> Dictionary:
	if a.is_empty() or not bool(a.get("enabled", false)):
		return {"ok": false}
	return GameAPI.decide({"id": a["id"], "params": a.get("params", {})})


## Tekst powodu blokady: `WHY_<WHY>` (np. `WHY_CHOIR_FULL`); brak klucza → powód wielkimi literami bez `_`.
static func why(a: Dictionary) -> String:
	var w := str(a.get("why_disabled", "unknown")).to_upper()
	var key := "WHY_%s" % w
	var t := TranslationServer.translate(key)
	return w.replace("_", " ") if t == key else t


## Cena w piasku z `cost.sand_s`: `m:ss`; 0 → `FREE` (`UI_PRICE_FREE`, D89).
static func sand_text(a: Dictionary) -> String:
	var s := float((a.get("cost", {}) as Dictionary).get("sand_s", 0.0))
	if s <= 0.0:
		return TranslationServer.translate("UI_PRICE_FREE")
	return RoomBits.mmss(s)


static func class_name_text(cls: StringName) -> String:
	return TranslationServer.translate(NAME_KEY.get(cls, "UI_EXECUTIONER"))


## Nazwa rodzaju Ocalonego: zwykły → Ciężar ofiary (`LIGHT`), Niewinny, Szczególny (id).
static func kind_text(s: Dictionary) -> String:
	match str(s.get("kind", "common")):
		"innocent":
			return TranslationServer.translate("WEIGHT_INNOCENT")
		"special":
			var sp := str(s.get("special", ""))
			var key := "SPECIAL_%s" % sp.to_upper()  # nazwy Szczególnych – M7 (Projektant); brak → `SPECIAL`
			var t := TranslationServer.translate(key)
			return t if sp != "" and t != key else TranslationServer.translate("UI_KIND_SPECIAL")
	return TranslationServer.translate("WEIGHT_%s" % String(weight_of(s)).to_upper())


## Odliczanie karty: rzadki `DECIDE · 0:27`, zwykły – trasa po czasie (`surv.route`): `TO THE ALEMBIC IN 0:12`.
static func route_text(s: Dictionary) -> String:
	var key := "UI_DECIDE_IN"
	if not is_rare(s):
		var by_route := "UI_TO_%s_IN" % str(s.get("route", "threshold")).to_upper()
		if TranslationServer.translate(by_route) != by_route:
			key = by_route
	return TranslationServer.translate(key).format({"t": mmss(float(s.get("left_s", 0.0)))})


static func is_rare(s: Dictionary) -> bool:
	return bool(s.get("rare", str(s.get("kind", "common")) != "common"))


## Ofiara (sprite v4, kadr dawnego 24×36 ×`scale`) z opaską Ocalonego (`survivor_band`); węzeł o rozmiarze
## sprite'a, (0,0) = lewy górny róg. Ocalony = ten sam sprite ofiary + opaska (bez osobnych `surv.*`).
static func victim_view(s: Dictionary, scale := VICTIM_SCALE, band := true) -> Control:
	var weight := weight_of(s)
	var def := DB.victim(weight) as VictimDef
	var art: StringName = def.art_id if def != null and def.art_id != &"" else StringName("victim_%s" % weight)
	art = UiAssets.base_of(art)  # v3 (G5): alias → plik wpisu bazowego
	var holder := Control.new()
	holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	# v3 (G5): kadr na ekranie = dawny 24×36 × scale (CellarArt: `_old_size` × skala), ilustracja liniowo
	var spr := UiAssets.sprite(art, scale)
	holder.add_child(spr)
	holder.custom_minimum_size = spr.size
	holder.size = spr.size
	if band:
		var b := UiAssets.sprite(&"survivor_band", scale)
		var at: Vector2i = BAND_AT.get(art, BAND_AT_DEFAULT)
		var k := spr.size.x / maxf(1.0, float(spr.texture.get_width()))
		b.position = (Vector2(at) * k).round()
		holder.add_child(b)
	return holder


## Ikona klasy pomocnika ×`scale` (16×16).
static func class_icon(cls: StringName, scale := 2) -> TextureRect:
	return UiAssets.sprite(ICON.get(cls, &"icon_executioner_32"), scale)


## Sprite pomocnika (v5 144×216; `scale` względem `_old_scale` 3 z manifestu).
static func class_sprite(cls: StringName, scale := 2) -> TextureRect:
	return UiAssets.sprite(SPRITE.get(cls, &"helper_executioner"), scale)  # v5: 144×216, ×3 (ClassChoice) = ×1 pliku


static func mmss(s: float) -> String:
	return RoomBits.mmss(s)


## Nazwa Maszyny po id instancji (snapshot `machines[]`); -1 / brak → `NO MACHINE`.
static func machine_name(machine_id: int) -> String:
	if machine_id >= 0:
		for m: Variant in state().get("machines", []):
			if m is Dictionary and int((m as Dictionary).get("id", -1)) == machine_id:
				var def := DB.machine(StringName(str((m as Dictionary).get("def", "")))) as MachineDef
				return TranslationServer.translate(def.name_key) if def != null else str(m["def"])
	return TranslationServer.translate("UI_NO_MACHINE")


## Linia utrzymania: `−5 BLOOD / 30S` (Kat) albo `−0:03 SAND / 30S` (Spowiednik) z `upkeep {currency, amount,
## every_s}`.
static func upkeep_text(h: Dictionary) -> String:
	var u: Dictionary = h.get("upkeep", {})
	var every := int(float(u.get("every_s", 0.0)))
	var amount := float(u.get("amount", 0.0))
	if amount <= 0.0:
		return ""
	if str(u.get("currency", "")) == "blood":
		return TranslationServer.translate("UI_UPKEEP_BLOOD_FMT").format({"n": int(amount), "s": every})
	return TranslationServer.translate("UI_UPKEEP_SAND_FMT").format({"t": mmss(amount), "s": every})


## Premie pomocnika z wpisu (`trial_pts`, `blood_bonus_pct`): `TRIAL +10` · `BLOOD +15%`.
static func bonus_text(h: Dictionary) -> String:
	var parts: Array[String] = []
	var pts := int(h.get("trial_pts", 0))
	if pts != 0:
		parts.append(TranslationServer.translate("UI_HELPER_TRIAL_FMT").format({"pts": "%+d" % pts}))
	var pct := roundi(float(h.get("blood_bonus_pct", 0.0)) * 100.0)  # snapshot: ułamek (0.15) → `+15%`
	if pct != 0:
		parts.append(TranslationServer.translate("UI_HELPER_BLOOD_FMT").format({"pct": "%+d" % pct}))
	return " · ".join(parts)


## Stan pomocnika słownie: `WORKING` / `FETCHING` / `WAITING` / `UNPAID` / `IDLE` (bez Maszyny: `NO MACHINE`).
static func state_text(h: Dictionary) -> String:
	if str(h.get("reason", "")) == "unpaid" or bool(h.get("unpaid", false)):
		return TranslationServer.translate("UI_UNPAID")
	if int(h.get("machine", -1)) < 0 or str(h.get("state", "")) == "unassigned":
		return TranslationServer.translate("UI_NO_MACHINE")
	match str(h.get("state", "idle")):
		"fetching", "placing":
			return TranslationServer.translate("UI_FETCHING")
		"waiting":
			return TranslationServer.translate("UI_WAITING")
		"working":
			return TranslationServer.translate("UI_HELPER_WORKING")
	return TranslationServer.translate("UI_HELPER_IDLE")


## Tabela losowań Alembiku liczbami (Q-126): `SOULS ×3 45% · QUARTZ 30% · …` – kolejność z danych, wagi 0 pominięte;
## Dusze przez `ALEMBIC_RESULT_SOULS_FMT {mult}` (`run.alembic.souls_mult`).
static func table_text(table: Dictionary) -> String:
	var parts: Array[String] = []
	for k: Variant in table:
		var pct := roundi(float(table[k]))
		if pct <= 0:
			continue
		parts.append(TranslationServer.translate("ALEMBIC_TABLE_ROW_FMT").format(
			{"result": result_text(str(k)), "pct": pct}))
	return TranslationServer.translate("ALEMBIC_TABLE_SEP").join(parts)


## Nazwa wyniku Alembiku: kryształ `ALEMBIC_RESULT_<ID>`, Dusze `SOULS ×{mult}`.
static func result_text(res: String) -> String:
	if res == "souls_x3":
		var mult: Variant = alembic().get("souls_mult", null)
		if mult != null:
			var m := TextFmt.fmt(float(mult), "num")
			return TranslationServer.translate("ALEMBIC_RESULT_SOULS_FMT").format({"mult": m})
	return TranslationServer.translate("ALEMBIC_RESULT_%s" % res.to_upper())
