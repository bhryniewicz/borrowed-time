# CreditHourGamble – opcja obok pola stempla na druku „Przedłużenie terminu” (autor 24.12.2026): WSZYSTKO ALBO NIC i pod
# spodem zasada jednym wierszem – szansa i kara po przegranej, obie ze snapshotu (`credit.waiver`, `terms[].waiver`).
# Bez zaznaczonej kary i bez pokrycia przegranej pole jest szare; w drugim przypadku zamiast zasady stoi powód.
class_name CreditHourGamble
extends PaperChoice

const WORD_PX := 40
const WORD := Rect2(0, 52, 0, 50)
const RULE := Rect2(0, 106, 0, 32)

var _chance := 0.0
var _mult := 1


## `waiver` – run.credit.waiver ze snapshotu.
func _init(r: Rect2, waiver: Dictionary) -> void:
	super(r, WORD, WORD_PX, RULE)
	name = "Gamble"
	_chance = float(waiver.get("chance", 0.0))
	_mult = int(waiver.get("loss_mult", 1))
	word.text = String(TranslationServer.translate("UI_ALL_OR_NOTHING"))
	show_term({})


## Zasada dla zaznaczonej kary (`terms[]`); pusty wiersz – kary jeszcze nie zaznaczono.
func show_term(term: Dictionary) -> void:
	var waiver: Dictionary = term.get("waiver", {})
	enabled = bool(waiver.get("ok", false))
	var text := LevelPaper.why(waiver.get("why", {})) if not term.is_empty() and not enabled else ""
	if text == "":
		text = String(TranslationServer.translate("UI_CREDIT_WAIVER_RULE_FMT")).format({"p": roundi(_chance * 100.0),
			"price": "×%d" % _mult if term.is_empty() else CreditHourTerm.price(waiver)})
	say(text)
