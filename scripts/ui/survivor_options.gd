# SurvivorOptions – opcje losu Ocalonego do pokazania na drukach (SurvivorForm), zbudowane WYŁĄCZNIE z akcji
# `GameAPI.available_actions()`: `reels_survivor_pick` (cel = `params.target`). Ile akcji, tyle druków – lista celów
# nie jest tu wpisana; ORDER to tylko kolejność (Alembik, Kat, Spowiednik – autor 21.12.2026), nieznane na końcu.
# Bez ceny i czasu (autor 22.12.2026: „to jest nieważne”).
# Opcja: {key, no, name, desc, photo, gain, currency, enabled, why, action}; `gain` – co gracz dostaje („+75”,
# „KRYSZTAŁ”), `currency` – waluta wypłaty z `preview` akcji (pusta: bez wypłaty).
class_name SurvivorOptions
extends RefCounted

const REEL_ACTION := "reels_survivor_pick"
const ORDER: Array[String] = ["alembic", "coins", "souls", "executioner", "confessor"]


## Druki dla Ocalonego z automatu (`survivor_pending` > 0).
static func for_reels(acts: Array) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for a: Dictionary in acts:
		if str(a.get("id", "")) == REEL_ACTION:
			out.append(_option(str((a.get("params", {}) as Dictionary).get("target", "")), a))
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
	var o := {"key": key, "no": 1, "enabled": bool(a.get("enabled", false)), "why": why,
		"action": a, "photo": "blank"}
	o["name"] = _tr_or("UI_FATE_%s" % key.to_upper(), _tr_or(str(a.get("label_key", "")), key.replace("_", " ")))
	var pre: Dictionary = a.get("preview", {})
	var n := int(pre.get("amount", 0))
	o["desc"] = _tr_or("UI_FATE_%s_DESC" % key.to_upper(), "").format({"n": n})
	o["currency"] = str(pre.get("currency", ""))
	o["gain"] = _t("HUD_REEL_PRIZE_AMOUNT_FMT").format({"n": n}) if n > 0 \
		else _tr_or("UI_FATE_%s_GAIN" % key.to_upper(), "")
	if UiAssets.has(StringName("form_photo_%s" % key)):
		o["photo"] = key
	return o


static func _t(key: String) -> String:
	return TranslationServer.translate(key)


static func _tr_or(key: String, fallback: String) -> String:
	var t := _t(key) if key != "" else ""
	return fallback if t == key or t == "" else t
