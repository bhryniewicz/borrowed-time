# DocFont – krój dokumentów UNDEVIL INC.: stara maszyna do pisania (Special Elite, wybór autora 23.12.2026). Jedno
# miejsce dla wszystkich druków – `DocFont.apply(label, px)`, gruby odcisk: `apply(label, px, true)`.
class_name DocFont
extends RefCounted

const REGULAR := preload("res://assets/fonts/typewriter.tres")
const BOLD := preload("res://assets/fonts/typewriter_bold.tres")


## Ustawia krój i rozmiar etykiety; zwraca użyty krój (pomiar szerokości).
static func apply(l: Label, px: int, bold := false) -> Font:
	var f: Font = BOLD if bold else REGULAR
	l.add_theme_font_override(&"font", f)
	l.add_theme_font_size_override(&"font_size", px)
	return f
