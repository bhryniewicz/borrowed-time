# SurvivorOptions – opcje losu Ocalonego do pokazania na drukach (SurvivorForm), zbudowane WYŁĄCZNIE z akcji
# `GameAPI.available_actions()`: dla Ocalonego z automatu `reels_survivor_pick` (cel = `params.target`), dla Ocalonego
# przy Maszynie / na Progu wszystkie `survivor_*` z jego id (cel = `params.class` albo końcówka id akcji). Ile akcji,
# tyle druków – lista celów nie jest tu wpisana; ORDER to tylko kolejność (Alembik, Kat, Spowiednik – autor
# 21.12.2026), nieznane na końcu. Liczby: `cost` i `preview` akcji, snapshot Alembiku, dane pomocnika (HelperDef).
# Opcja: {key, no, name, desc, photo, line, facts[], cost, enabled, why, why_text, action}.
class_name SurvivorOptions
extends RefCounted

const REEL_ACTION := "reels_survivor_pick"
const CARD_PREFIX := "survivor_"
const ORDER: Array[String] = ["alembic", "executioner", "confessor"]
const FACTS_PER_LINE := 2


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
		"why_text": SurvivorBits.why(a) if why != "" else "", "action": a, "line": "", "facts": [], "photo": "blank"}
	o["name"] = _tr_or("UI_FATE_%s" % key.to_upper(), _tr_or(str(a.get("label_key", "")), key.replace("_", " ")))
	o["desc"] = _tr_or("UI_FATE_%s_DESC" % key.to_upper(), "")
	if UiAssets.has(StringName("form_photo_%s" % key)):
		o["photo"] = key
	if key == "alembic":
		_alembic(o, a.get("preview", {}))
	elif DB.helper(StringName(key)) is HelperDef:
		_helper(o, DB.helper(StringName(key)) as HelperDef)
	elif key == "choir":
		var pv: Dictionary = a.get("preview", {})
		o["line"] = _t("UI_CHOIR_PLUS_FMT").format({"n": int(pv.get("income", 0)), "s": int(pv.get("every_s", 0))})
	return o


## Alembik: czas warzenia i szanse liczbami (F9) – z podglądu akcji, a dla automatu ze snapshotu (zwykły Ocalony).
static func _alembic(o: Dictionary, pv: Dictionary) -> void:
	var al := SurvivorBits.alembic()
	var table: Dictionary = pv.get("table", (al.get("tables", {}) as Dictionary).get("common", {}))
	o["line"] = _t("UI_FATE_READY_IN_FMT").format({"t": SurvivorBits.mmss(float(pv.get("time_s", al.get("time_s", 0.0))))})
	var parts: Array[String] = []
	for k: Variant in table:
		if roundi(float(table[k])) > 0:
			parts.append(_t("ALEMBIC_TABLE_ROW_FMT").format({"result": SurvivorBits.result_text(str(k)),
				"pct": roundi(float(table[k]))}))
	var facts: Array[String] = []
	for i in range(0, parts.size(), FACTS_PER_LINE):
		facts.append(_t("ALEMBIC_TABLE_SEP").join(parts.slice(i, i + FACTS_PER_LINE)))
	o["facts"] = facts


## Pomocnik: utrzymanie, rodziny Maszyn i premie (te same formaty co lista pomocników).
static func _helper(o: Dictionary, def: HelperDef) -> void:
	o["line"] = SurvivorBits.upkeep_text({"upkeep": {"currency": String(def.upkeep_currency),
		"amount": Run.helpers.upkeep_amount(def) if Run.helpers != null else 0.0,
		"every_s": def.num(&"upkeep_every_s")}})
	var fams: Array[String] = []
	for f in def.families:
		fams.append(_t("UI_FAMILY_%s" % String(f).to_upper()))
	var facts: Array[String] = [_t("UI_FATE_WORKS_FMT").format({"list": ", ".join(fams)})]
	var bonus := SurvivorBits.bonus_text({"trial_pts": def.trial_pts(),
		"blood_bonus_pct": maxf(0.0, def.num(&"loot_mult_blood", 1.0) - 1.0)})
	if bonus != "":
		facts.append(bonus)
	o["facts"] = facts


static func _t(key: String) -> String:
	return TranslationServer.translate(key)


static func _tr_or(key: String, fallback: String) -> String:
	var t := _t(key) if key != "" else ""
	return fallback if t == key or t == "" else t
