# SurvivorOptions – opcje losu Ocalonego do pokazania na drukach (SurvivorForm), zbudowane WYŁĄCZNIE z akcji
# `GameAPI.available_actions()`: dla Ocalonego z automatu `reels_survivor_pick` (cel = `params.target`), dla Ocalonego
# przy Maszynie / na Progu wszystkie `survivor_*` z jego id (cel = `params.class` albo końcówka id akcji). Ile akcji,
# tyle druków – lista celów nie jest tu wpisana; ORDER to tylko kolejność (Alembik, Kat, Spowiednik – autor
# 21.12.2026), nieznane na końcu. Liczby w `line`: `cost` i `preview` akcji, snapshot Alembiku, utrzymanie (HelperDef).
# Opcja: {key, no, name, desc, photo, line, cost, enabled, why, why_text, action}.
class_name SurvivorOptions
extends RefCounted

const REEL_ACTION := "reels_survivor_pick"
const CARD_PREFIX := "survivor_"
const ORDER: Array[String] = ["alembic", "executioner", "confessor"]


## Druki dla Ocalonego z automatu (`survivor_pending` > 0).
static func for_reels(acts: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for a: Dictionary in acts:
		if str(a.get("id", "")) == REEL_ACTION:
			out.append(_option(str((a.get("params", {}) as Dictionary).get("target", "")), a))
	return _sorted(out)


## Druki dla Ocalonego `survivor_id` z karty / Progu.
static func for_survivor(acts: Array, survivor_id: int) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for a: Dictionary in acts:
		var id := str(a.get("id", ""))
		var p: Dictionary = a.get("params", {})
		if id.begins_with(CARD_PREFIX) and int(p.get("survivor", -1)) == survivor_id:
			out.append(_option(str(p.get("class", id.trim_prefix(CARD_PREFIX))), a))
	return _sorted(out)


static func any_enabled(options: Array[Dictionary]) -> bool:
	return options.any(func(o: Dictionary) -> bool: return bool(o["enabled"]))


static func _sorted(list: Array[Dictionary]) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for key in ORDER:
		out.append_array(list.filter(func(o: Dictionary) -> bool: return o["key"] == key))
	out.append_array(list.filter(func(o: Dictionary) -> bool: return not ORDER.has(o["key"])))
	for i in out.size():
		out[i]["no"] = i + 1
	return out


static func _option(key: String, a: Dictionary) -> Dictionary:
	var why := str(a.get("why_disabled", "")) if not bool(a.get("enabled", false)) else ""
	var o := {"key": key, "no": 1, "cost": a.get("cost", {}), "enabled": bool(a.get("enabled", false)), "why": why,
		"why_text": SurvivorBits.why(a) if why != "" else "", "action": a, "line": "", "photo": "blank"}
	o["name"] = _tr_or("UI_FATE_%s" % key.to_upper(), _tr_or(str(a.get("label_key", "")), key.replace("_", " ")))
	o["desc"] = _tr_or("UI_FATE_%s_DESC" % key.to_upper(), "")
	if UiAssets.has(StringName("form_photo_%s" % key)):
		o["photo"] = key
	if key == "alembic":
		o["line"] = _alembic_line(a.get("preview", {}))
	elif DB.helper(StringName(key)) is HelperDef:
		o["line"] = _helper_line(DB.helper(StringName(key)) as HelperDef)
	var sand := float((o["cost"] as Dictionary).get("sand_s", 0.0))
	if sand > 0.0:  # cena decyzji zawsze widoczna liczbą; darmowa – bez wzmianki
		var fee := _t("UI_FATE_COST_FMT").format({"t": SurvivorBits.mmss(sand)})
		o["line"] = fee if o["line"] == "" else "%s · %s" % [fee, o["line"]]
	return o


## Mały tytuł: czas warzenia Alembiku – z podglądu akcji, a dla automatu ze snapshotu.
static func _alembic_line(pv: Dictionary) -> String:
	var t := float(pv.get("time_s", SurvivorBits.alembic().get("time_s", 0.0)))
	return _t("UI_FATE_READY_IN_FMT").format({"t": SurvivorBits.mmss(t)})


## Mały tytuł: utrzymanie pomocnika (ten sam format co lista pomocników).
static func _helper_line(def: HelperDef) -> String:
	return SurvivorBits.upkeep_text({"upkeep": {"currency": String(def.upkeep_currency),
		"amount": Run.helpers.upkeep_amount(def) if Run.helpers != null else 0.0,
		"every_s": def.num(&"upkeep_every_s")}})


static func _t(key: String) -> String:
	return TranslationServer.translate(key)


static func _tr_or(key: String, fallback: String) -> String:
	var t := _t(key) if key != "" else ""
	return fallback if t == key or t == "" else t
