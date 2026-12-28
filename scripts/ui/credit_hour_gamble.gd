# CreditHourGamble – pole WSZYSTKO ALBO NIC obok pola stempla na druku „Przedłużenie terminu”: sam napis, bez szansy
# (świadoma decyzja autora 28.12.2026). Bez zaznaczonej kary i gdy logika nie przyjmie zakładu (`terms[].waiver.ok`),
# pole jest szare; w drugim przypadku pod napisem stoi powód odmowy.
class_name CreditHourGamble
extends PaperChoice

const WORD_PX := 40
const WORD_DY := 6.0  # wielkie litery optycznie na środku pola
const WHY := Rect2(0, 132, 0, 40)  # powód odmowy pod napisem
const WHY_PX := 34


func _init(r: Rect2) -> void:
	super(r, Rect2(0, WORD_DY, r.size.x, r.size.y), WORD_PX, WHY, WHY_PX)
	name = "Gamble"
	word.text = two_lines(String(TranslationServer.translate("UI_ALL_OR_NOTHING")))
	word.add_theme_constant_override(&"line_spacing", 1)
	show_term({})


## Zaznaczona kara (`terms[]`); pusta – jeszcze żadnej.
func show_term(term: Dictionary) -> void:
	var waiver: Dictionary = term.get("waiver", {})
	enabled = bool(waiver.get("ok", false))
	var refused := not enabled and not term.is_empty()
	say(LevelPaper.why(waiver.get("why", {})) if refused else "")
	word.size.y = WHY.position.y if refused else size.y  # napis na środku tego, co nad powodem
