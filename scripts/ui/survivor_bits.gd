# Klocki UI M6 (Alembik, pomocnicy): jeden punkt odczytu stanu ze snapshotu + akcji i wspólne teksty / ikony klas.
# Odczyt: `run.alembic`, `run.helpers {list, slots}`, `machines[].helper*`; akcje `alembic_*`, `helper_*`
# z available_actions. Ocalony pochodzi tylko z automatu (ReelSurvivorChoice).
# UI nic nie liczy: liczby, ceny i powody blokad – z danych.
class_name SurvivorBits
extends RefCounted

const ICON := {&"executioner": &"icon_executioner_32", &"confessor": &"icon_confessor_32"}
const NAME_KEY := {&"executioner": "HELPER_EXECUTIONER_NAME", &"confessor": "HELPER_CONFESSOR_NAME"}


static func state() -> Dictionary:
	return Run.snapshot() if Run.is_alive else {}


## Klasa pomocnika z wpisu `helper` (`class`).
static func helper_class(h: Dictionary) -> StringName:
	return StringName(str(h.get("class", "executioner")))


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


## Woła GameAPI.decide z pełnej akcji (tylko włączonej).
static func decide(a: Dictionary) -> Dictionary:
	if a.is_empty() or not bool(a.get("enabled", false)):
		return {"ok": false}
	return GameAPI.decide({"id": a["id"], "params": a.get("params", {})})


## Tekst powodu blokady: `WHY_<WHY>` (np. `WHY_NO_SAND`); brak klucza → powód wielkimi literami bez `_`.
static func why(a: Dictionary) -> String:
	var w := str(a.get("why_disabled", "unknown")).to_upper()
	var key := "WHY_%s" % w
	var t := TranslationServer.translate(key)
	return w.replace("_", " ") if t == key else t


static func class_name_text(cls: StringName) -> String:
	return TranslationServer.translate(NAME_KEY.get(cls, "UI_EXECUTIONER"))


## Ikona klasy pomocnika ×`scale` (16×16).
static func class_icon(cls: StringName, scale := 2) -> TextureRect:
	return UiAssets.sprite(ICON.get(cls, &"icon_executioner_32"), scale)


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
