# Znaki firm w HUD (27–28.12.2026): po podpisaniu umowy na boku obok paska trasy wisi mała tabliczka z pieczęcią firmy,
# po jednej na firmę (przy dwóch i więcej umowach z liczbą). W dymku każda ważna umowa: co daje, zapłata z góry albo
# haczyk, ryzyko kontroli i czy kontrola ją unieważni. Umowa unieważniona znika. Czyta run.side_deals i druki
# (offer_json), nic nie liczy. Wiesza go PhaseHud.
extends Control

const Bits := preload("res://scripts/ui/side_deal/side_deal_bits.gd")
const SIGN := Vector2(72, 76)
const GAP := 8.0
const SEAL := Rect2(6, 6, 60, 64)
const COUNT_H := 22.0

var _sig := ""


func _init() -> void:
	name = "DealSigns"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## Co klatkę: run.side_deals.
func sync(deals: Dictionary) -> void:
	var by_firm := {}
	for s: Dictionary in deals.get("signed", []):
		(by_firm.get_or_add(str(s["firm"]), []) as Array).append(s)
	var sig := "%s|%s" % [by_firm, TranslationServer.get_locale()]
	if sig == _sig:
		return
	_sig = sig
	for c in get_children():
		remove_child(c)
		c.queue_free()
	for firm: String in by_firm:
		_hang(firm, by_firm[firm])
	size = Vector2(maxf(0.0, get_child_count() * (SIGN.x + GAP) - GAP), SIGN.y)


func _hang(firm: String, list: Array) -> void:
	var s := Control.new()
	s.name = "Sign_%s" % firm
	s.position.x = get_child_count() * (SIGN.x + GAP)
	s.size = SIGN
	s.mouse_filter = Control.MOUSE_FILTER_STOP
	s.tooltip_text = tip(firm, list)
	for layer: Array in [[Rect2(Vector2(4, 4), SIGN), Pal.INK], [Rect2(Vector2.ZERO, SIGN), Pal.VOID],
			[Rect2(Vector2.ZERO, SIGN).grow(-2), Bits.accent(firm)], [Rect2(Vector2.ZERO, SIGN).grow(-5), Pal.VOID_2]]:
		s.add_child(LevelPaper.rect(layer[0], layer[1]))
	var tex := Bits.sign_art(firm, Vector2i(SEAL.size))
	s.add_child(LevelPaper.art(tex, Rect2((SEAL.get_center() - tex.get_size() * 0.5).round(), tex.get_size())))
	if list.size() > 1:
		var n := LevelPaper.ink("×%d" % list.size(), 16, Pal.BONE, Rect2(SIGN.x - 34, SIGN.y - COUNT_H, 34, COUNT_H),
			HORIZONTAL_ALIGNMENT_CENTER)
		s.add_child(LevelPaper.rect(Rect2(n.position, n.size), Pal.VOID))
		s.add_child(n)
	add_child(s)


static func tip(firm: String, list: Array) -> String:
	var out: Array[String] = [Bits.text(str(Run.side_deals.firm_def(firm).get("name_key", "")))]
	for s: Dictionary in list:
		var d: Dictionary = Run.side_deals.offer_json(str(s["id"]))
		var cost_key := "SIDE_UI_CATCH" if (d["cost"] as Dictionary).is_empty() else "SIDE_UI_PAID"
		out.append("\n" + Bits.text(str(d["name_key"])).to_upper())
		out.append("%s: %s" % [Bits.text("SIDE_UI_GET"), Bits.text(str(d["gain_key"]), d["gain_args"])])
		out.append("%s: %s" % [Bits.text(cost_key), Bits.text(str(d["price_key"]), d["price_args"])])
		out.append(Bits.risk(float(s["risk_pct"])))
		out.append(Bits.text("SIDE_UI_VOIDABLE" if bool(s["annullable"]) else "SIDE_UI_NOT_VOIDABLE"))
	return "\n".join(out)
