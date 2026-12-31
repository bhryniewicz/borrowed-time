# Pole jednej kary w Dziale umów: zachowanie i kreski jak w każdym polu na pieczątkę (paper_sign_field.gd), ale zamiast
# nadruku kolorowa ikona kary, a pod nią ilość (Rozporządzenie jest zawsze jedno, więc słowo „Kontrola”).
# Ikona i kreski są wyblakłe, najechanie i fokus dają pełny kolor; ilość czyta się zawsze.
# Gracza nie stać: pole nieaktywne, ilość czerwona. `term` – wiersz `data.terms[]` spotkania.
extends "res://scripts/ui/paper_sign_field.gd"

const Bits := preload("res://scripts/ui/encounter/encounter_bits.gd")
const ICON := 84.0
const ICON_Y := 74.0
const COUNT := Vector2(132, 44)  # y, wysokość
const COUNT_PX := 38
const WORD_PX := 24
const STAMP_ROOM := Rect2(4, 20, 0, 108)
const ICON_A := Vector2(0.6, 0.28)  # wyblakła, zablokowana

var count: Label
var _term: Dictionary


func _init(r: Rect2, term: Dictionary) -> void:
	_term = term
	super(r, &"", term["label_key"])
	name = "Term_%d" % int(term["index"])
	accessibility_name = Bits.text(term["label_key"], term["label_args"])
	enabled = term["affordable"]
	var word := _by_word()
	count = Bits.line(Bits.text("ENCOUNTER_CONTRACTS_DECREE") if word else str(int(term["amount"])),
		WORD_PX if word else COUNT_PX, Pal.INK if enabled else Pal.BLOOD,
		Rect2(0, COUNT.x, r.size.x, COUNT.y), true, HORIZONTAL_ALIGNMENT_CENTER)
	count.name = "Count"
	add_child(count)


func stamp_room() -> Rect2:
	return Rect2(STAMP_ROOM.position, Vector2(size.x - STAMP_ROOM.position.x * 2.0, STAMP_ROOM.size.y))


func _by_word() -> bool:
	return _term["kind"] == Bits.DECREE


## Kara zapłacona: ilość z minusem.
func paid() -> void:
	if not _by_word():
		count.text = "−" + count.text
	count.add_theme_color_override(&"font_color", Pal.BLOOD)


func _make_icon() -> TextureRect:
	return Bits.icon(_term["kind"], _term["crystal"], ICON, Vector2.ZERO)


func _fit_sign() -> void:
	icon.position = (Vector2(size.x * 0.5, ICON_Y) - icon.size * 0.5).round()


func _ink() -> void:
	if icon != null:
		icon.self_modulate.a = 1.0 if lit() else (ICON_A.x if enabled else ICON_A.y)
	queue_redraw()
