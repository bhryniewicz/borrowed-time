# CreditHourGamble – pole WSZYSTKO ALBO NIC obok pola stempla na druku „Przedłużenie terminu”: sam napis, bez szansy
# i kary po przegranej (decyzja autora 24.12.2026, jak na raporcie i w Alembiku). Bez zaznaczonej kary i gdy logika nie
# przyjmie zakładu (`terms[].waiver.ok`), pole jest szare; w drugim przypadku pod napisem stoi powód odmowy.
class_name CreditHourGamble
extends PaperChoice

const WORD_PX := 40
const WORD_DY := 6.0  # wielkie litery optycznie na środku pola
const WHY := Rect2(0, 142, 0, 30)


func _init(r: Rect2) -> void:
	super(r, Rect2(Vector2(0, WORD_DY), r.size), WORD_PX, WHY)
	name = "Gamble"
	word.text = two_lines(String(TranslationServer.translate("UI_ALL_OR_NOTHING")))
	word.add_theme_constant_override(&"line_spacing", 1)
	show_term({})


## Zaznaczona kara (`terms[]`); pusta – jeszcze żadnej.
func show_term(term: Dictionary) -> void:
	var waiver: Dictionary = term.get("waiver", {})
	enabled = bool(waiver.get("ok", false))
	say("" if enabled or term.is_empty() else LevelPaper.why(waiver.get("why", {})))
