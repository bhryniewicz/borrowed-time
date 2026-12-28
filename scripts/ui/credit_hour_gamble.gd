# CreditHourGamble – WSZYSTKO ALBO NIC na druku „Przedłużenie terminu”: pole na pieczątkę ze znakiem, bez szansy
# (świadoma decyzja autora 28.12.2026). Tu wbija się wynik rzutu. Bez zaznaczonej kary i gdy logika nie przyjmie
# zakładu (`terms[].waiver.ok`), pole jest całkiem blade; w drugim przypadku pod znakiem stoi powód odmowy.
class_name CreditHourGamble
extends "res://scripts/ui/paper_sign_field.gd"

const WHY := Rect2(0, 132, 0, 40)  # powód odmowy pod znakiem
const WHY_PX := 34


func _init(r: Rect2) -> void:
	super(r, COIN, "UI_ALL_OR_NOTHING", WHY, WHY_PX)
	name = "Gamble"
	show_term({})


## Zaznaczona kara (`terms[]`); pusta – jeszcze żadnej.
func show_term(term: Dictionary) -> void:
	var waiver: Dictionary = term.get("waiver", {})
	enabled = bool(waiver.get("ok", false))
	var refused := not enabled and not term.is_empty()
	say(LevelPaper.why(waiver.get("why", {})) if refused else "")
