# CreditHourGamble – pole WSZYSTKO ALBO NIC obok pola stempla na druku „Przedłużenie terminu”: napis i pod nim szansa
# liczbą (`credit.waiver.chance`, decyzja autora 27.12.2026). Bez zaznaczonej kary i gdy logika nie
# przyjmie zakładu (`terms[].waiver.ok`), pole jest szare; w drugim przypadku zamiast szansy stoi powód odmowy.
class_name CreditHourGamble
extends PaperChoice

const WORD_PX := 40
const WORD_DY := 6.0  # wielkie litery optycznie na środku pola
const WORD_H := 138.0
const WHY := Rect2(0, 132, 0, 40)  # pod napisem: szansa albo powód odmowy
const ODDS_PX := 34

var _odds := ""


## `chance` – szansa wygranej 0–1.
func _init(r: Rect2, chance: float) -> void:
	super(r, Rect2(0, WORD_DY, r.size.x, WORD_H), WORD_PX, WHY, ODDS_PX)
	_odds = "%d%%" % roundi(chance * 100.0)
	name = "Gamble"
	word.text = two_lines(String(TranslationServer.translate("UI_ALL_OR_NOTHING")))
	word.add_theme_constant_override(&"line_spacing", 1)
	show_term({})


## Zaznaczona kara (`terms[]`); pusta – jeszcze żadnej.
func show_term(term: Dictionary) -> void:
	var waiver: Dictionary = term.get("waiver", {})
	enabled = bool(waiver.get("ok", false))
	say(_odds if enabled or term.is_empty() else LevelPaper.why(waiver.get("why", {})))
