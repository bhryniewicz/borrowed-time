# CharInfoDrafts – MAKIETY typografii karty pracownika (24.12.2026; gra: CharInfoBody.layout 1). Bez zalet i wad
# (autor 24.12.2026, na razie). Teksty i liczby bez zmian (te same funkcje CharInfoBody), inna skala pisma i
# rozmieszczenie na papierze 600×620 (`form_worker_4` / `form_worker_5`, art/v3/gen_char_forms.py – te same y):
#   `tidy` – „porządek”: trzy działy na jednej siatce – moc, ładunki (kratki do odhaczenia i liczba), notka pochylona;
#   `rebuilt` – „przebudowa”: nazwa mocy gotykiem jak sztandar z imieniem, ładunki w rubryce po prawej, dół jako druga
#       rubryka z paskiem: UWAGI z notką albo cecha postaci.
class_name CharInfoDrafts
extends RefCounted

const X := CharInfoBody.X
const W := CharInfoBody.X_END - CharInfoBody.X
const LEAD_GAP := 7  # interlinia opisu
const TEXT_GAP := 5
const LEAD_PX := 28  # opis mocy
const TEXT_PX := 25  # notka, cecha
const CAP_PX := 24  # etykieta rubryki
# „porządek”
const VALUE_PX := 58
const CHARGES := Rect2(36, 328, 534, 74)
const PIP := 24.0  # kratka ładunku
const PIP_GAP := 8.0
# „przebudowa”
const GOTHIC_PX := 60
const COUNT_PX := 72
const CELL_PX := 20
const BOX := Rect2(438, 72, 132, 112)  # rubryka ładunków
const BOX_HEAD := 30.0
const NOTES := Rect2(28, 358, 550, 220)  # rubryka uwag
const NOTES_HEAD := 32.0
const NOTES_PAD := 14.0
const SLANT := 0.2  # pochylenie notki

static var _slanted: FontVariation


# --- wariant 1: porządek ---

static func tidy(body: Control, c: Dictionary) -> void:
	var top := CharInfoBody._row(body)
	_cap(top, body.tr("UI_CS_CLASS_POWER"), Rect2(X, 72, W, 30))
	CharInfoBody._ink(top, CharInfoBody._power_name(c), VALUE_PX, Pal.INK, Rect2(X, 102, W, 68))
	_para(top, CharInfoBody._power_desc(c), LEAD_PX, Pal.INK, Rect2(X, 180, W, 140))
	var mid := CharInfoBody._row(body)
	_cap(mid, body.tr("UI_CS_CHARGES"), Rect2(CHARGES.position, Vector2(160, CHARGES.size.y)))
	var num := CharInfoBody._ink(mid, CharInfoBody._charges(c), VALUE_PX, CharInfoBody._charges_color(c),
		Rect2(CHARGES.end.x - 60, CHARGES.position.y + 3, 60, CHARGES.size.y), true, HORIZONTAL_ALIGNMENT_RIGHT)
	CharInfoBody._punch(num)
	_pips(mid, int(num.text))
	var tail := CharInfoBody._row(body)
	if _trait_key(c) == "":
		_para(tail, CharInfoBody._note(c), TEXT_PX, Pal.SCAB_DEEP, Rect2(X, 426, W, 150), true)
		return
	tail.name = "Trait"
	_cap(tail, _trait_name(c), Rect2(X, 412, W, 30))
	_para(tail, _trait_text(c), TEXT_PX, Pal.SCAB_DEEP, Rect2(X, 445, W, 135))


## Puste kratki druku – po jednej na ładunek, do lewej od liczby.
static func _pips(n: Control, count: int) -> void:
	var p := Control.new()
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.position = Vector2(CHARGES.end.x - 60 - count * (PIP + PIP_GAP), CHARGES.get_center().y - PIP * 0.5)
	p.draw.connect(func() -> void:
		for i in count:
			p.draw_rect(Rect2(i * (PIP + PIP_GAP) + 1, 1, PIP - 2, PIP - 2), Pal.SCAB, false, 2.0))
	n.add_child(p)


# --- wariant 2: przebudowa ---

static func rebuilt(body: Control, c: Dictionary) -> void:
	var top := CharInfoBody._row(body)
	var name_w := BOX.position.x - X - 14
	_cap(top, body.tr("UI_CS_CLASS_POWER"), Rect2(X, 72, name_w, 30))
	_gothic(top, CharInfoBody._power_name(c), Rect2(X, 98, name_w, 78))
	_cell(top, body.tr("UI_CS_CHARGES"), Rect2(BOX.position, Vector2(BOX.size.x, BOX_HEAD)))
	CharInfoBody._punch(CharInfoBody._ink(top, CharInfoBody._charges(c), COUNT_PX, CharInfoBody._charges_color(c),
		Rect2(BOX.position + Vector2(0, BOX_HEAD + 7), BOX.size - Vector2(0, BOX_HEAD)), true,
		HORIZONTAL_ALIGNMENT_CENTER))
	_para(top, CharInfoBody._power_desc(c), LEAD_PX, Pal.INK, Rect2(X, 206, W, 140))
	var tail := CharInfoBody._row(body)
	var note := _trait_key(c) == ""
	if not note:
		tail.name = "Trait"
	_cell(tail, body.tr("UI_CS_NOTES") if note else _trait_name(c),
		Rect2(X - 3, NOTES.position.y, W, NOTES_HEAD), HORIZONTAL_ALIGNMENT_LEFT)
	_para(tail, CharInfoBody._note(c) if note else _trait_text(c), TEXT_PX, Pal.SCAB_DEEP,
		Rect2(X, NOTES.position.y + NOTES_HEAD + NOTES_PAD, W, NOTES.size.y - NOTES_HEAD - NOTES_PAD * 2), note)


## Nazwa mocy krojem i zapisem sztandaru („Jak w Tytule”); jeden stopień u wszystkich postaci.
static func _gothic(n: Control, t: String, r: Rect2) -> void:
	var l := CharInfoBody.silk(ScreenBanner.title_case(t.to_upper()), GOTHIC_PX, Pal.INK)
	l.uppercase = false
	l.add_theme_font_override(&"font", ScreenBanner.title_font())
	CharInfoBody._place(n, l, r, HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_CENTER)


## Jasna etykieta na ciemnym polu druku.
static func _cell(n: Control, t: String, r: Rect2, align := HORIZONTAL_ALIGNMENT_CENTER) -> void:
	CharInfoBody._ink(n, t, CELL_PX, Pal.BONE, r.grow_individual(-3, 0, -3, 0), true, align)


# --- wspólne ---

## Etykieta rubryki.
static func _cap(n: Control, t: String, r: Rect2, align := HORIZONTAL_ALIGNMENT_LEFT) -> void:
	CharInfoBody._ink(n, t, CAP_PX, CharInfoBody._head_color(), r, true, align)


## Akapit w polu `r`; `slanted` – pochylony (notka fabularna).
static func _para(n: Control, t: String, px: int, col: Color, r: Rect2, slanted := false) -> Label:
	var l := CharInfoBody.text(t, col, r.size.x)
	DocFont.apply(l, px)
	if slanted:
		l.add_theme_font_override(&"font", _slant())
	l.add_theme_constant_override(&"line_spacing", LEAD_GAP if px == LEAD_PX else TEXT_GAP)
	return CharInfoBody._place(n, l, r, HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP)


static func _slant() -> Font:
	if _slanted == null:
		_slanted = FontVariation.new()
		_slanted.base_font = DocFont.REGULAR
		_slanted.variation_transform = Transform2D(Vector2(1, SLANT), Vector2(0, 1), Vector2.ZERO)
	return _slanted


static func _trait_key(c: Dictionary) -> String:
	return str(c.get("trait_key", ""))


static func _trait_name(c: Dictionary) -> String:
	return CharBits.tr_key(str(c["trait_name_key"]))


static func _trait_text(c: Dictionary) -> String:
	return CharBits.tr_key(_trait_key(c), c.get("trait_args", {}))
