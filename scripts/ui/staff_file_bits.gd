# StaffFileBits – wspólne klocki ekranu AKTA PRACOWNIKA (scar_tree_screen.gd): etykiety na papierze, nazwy gałęzi
# i teksty wiersza ze snapshotu `scar_tree` (opis z liczbami, warunek „NAJPIERW: …”). Tylko formatowanie – nic nie
# liczy zasad.
class_name StaffFileBits
extends RefCounted


static func silk(text: String, px: int, col: Color) -> Label:
	var l := UiBits.label(text, &"LabelPlaque", col)
	l.add_theme_font_size_override(&"font_size", px)
	l.uppercase = true
	return l


static func body(text: String, col: Color, w: float) -> Label:
	var l := UiBits.label(text, &"LabelBody", col)
	wrap_to(l, w)
	return l


static func wrap_to(l: Label, w: float) -> void:
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.custom_minimum_size = Vector2(w, 0)


static func branch_name(branch: String) -> String:
	return TranslationServer.translate("UI_BRANCH_" + branch.to_upper())


static func title(n: Dictionary) -> String:
	return TranslationServer.translate(str(n.get("name_key", "")))


## Opis skutku z liczbami; Pakt – razem ze swoją stałą ceną.
static func effect(n: Dictionary) -> String:
	var args: Dictionary = n.get("desc_args", {})
	var t := CharBits.tr_key(str(n.get("desc_key", "")), args)
	if str(n.get("branch", "")) == "pact":
		var key := str(n.get("name_key", "")).trim_suffix("_NAME") + "_PRICE"
		var price := CharBits.tr_key(key, args)
		if price != key:
			t += " %s %s" % [TranslationServer.translate("UI_FILE_PACT_PRICE"), price]
	return t


## Brakujące wymagania (`nodes`: id → węzeł): {count, text `NAJPIERW: …`}; {} gdy nic nie brakuje.
static func requirement(n: Dictionary, nodes: Dictionary) -> Dictionary:
	var miss: PackedStringArray = []
	for r: Dictionary in n.get("requires", []):
		if not bool(r.get("carved", false)):
			miss.append(title(nodes.get(str(r["perk"]), {})))
	if miss.is_empty():
		return {}
	var any := int(n.get("requires_any", 0))
	var text := CharBits.tr_key("UI_FILE_REQ_FMT", {"list": " + ".join(miss)}) if any <= 0 \
		else CharBits.tr_key("UI_FILE_REQ_ANY_FMT", {"n": any, "list": " / ".join(miss)})
	return {"count": miss.size(), "text": text}


## Firmowe słowo zgody w pustym polu pieczątki – zależy od działu (`UI_FILE_ACT_<DZIAŁ>`), domyślnie `APPROVE`.
static func action_word(branch: String) -> String:
	var key := "UI_FILE_ACT_" + branch.to_upper()
	var t := str(TranslationServer.translate(key))
	return t if t != key else str(TranslationServer.translate("UI_FILE_ACT"))


## Opcja kupionego perka (dziś tylko Pakt Trzody: `HELPER · {class}`) z podpowiedzią klikania; "" – bez wyboru.
static func option_text(options: Array) -> String:
	for o: Dictionary in options:
		var cur := str((o.get("preview", {}) as Dictionary).get("current", ""))
		if cur == "":
			continue
		var fmt := "PERK_%s_OPTION_FMT" % str((o["params"] as Dictionary)["perk"]).to_upper()
		var who := str(TranslationServer.translate("HELPER_%s_NAME" % cur.to_upper()))
		return CharBits.tr_key(fmt, {"class": who}) + " · " + TranslationServer.translate("UI_PERK_OPTION_CHANGE")
	return TranslationServer.translate("UI_FILE_OPTION_PICK") if not options.is_empty() else ""
