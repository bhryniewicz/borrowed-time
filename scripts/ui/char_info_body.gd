# CharInfoBody – karta postaci na wyborze postaci i planszy odblokowania, w stylu druku firmy:
# papier `form_worker_card` (art/v3/gen_char_forms.py) z oderwaną górą i dołem, bordowy pasek z oznaczeniem
# `P-001` (litera i trzy cyfry kolejności), pismo maszynowe (DocFont). Układ wybrany przez autora 24.12.2026:
# nazwa mocy, a w tym samym wierszu po prawej liczba ładunków i zakapturzona postać z automatu
# (`icon_charge_hood` – zawsze czarny kaptur, bez barw klas);
# opis mocy; pod linią cecha postaci (np. Gorąca seria) albo pochylona notka. Etykiet „moc klasy” i „ładunki” nie ma
# (słowo w dymku ikony), zalet i wad karta nie pokazuje – ich efekty działają dalej.
# Na samym dole, pod drugą linią, TYLKO zdobyte oznaki: ukończone zlecenie i głębia (CharDoneBadge, poziom z Meta),
# potem znaki klasy (char_class_marks.gd: bez umów, NIMB, Siarka). Bez żadnej nie ma rzędu ani linii (autor 29.12.2026).
# Karta = kartka (`page`: papier i treść) w stałym węźle – CharEnterPanel przekłada kartki jak w aktach. Liczba z PUNCH
# dobija się po położeniu kartki. Tylko formatowanie snapshotu – nic nie liczy.
class_name CharInfoBody
extends RefCounted

const W := 600.0
const H := 640.0
const PAPER := &"form_worker_card"
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const X := 36.0  # tekst: od – do (px druku)
const X_END := 570.0
const HEAD := Rect2(X, 23, X_END - X, 24)
const NAME := Rect2(X, 72, X_END - X, 64)  # wiersz: nazwa mocy, liczba ładunków i kaptur
const DESC := Rect2(X, 140, X_END - X, 138)
const NOTE := Rect2(X, 282, X_END - X, 218)  # pod linią druku (y 276); notka na środku pola
const TRAIT_HEAD := Rect2(X, 286, X_END - X, 36)
const TRAIT := Rect2(X, 326, X_END - X, 174)
const NOTE_FREE := 324.0  # wysokość pola notki bez oznak
const RULE := &"form_worker_card_rule"
const RULE_AT := Vector2(28, 508)  # druga linia druku
const MARKS_Y := 539.0  # rząd oznak na środku druku (X – X_END), w połowie między linią a oderwanym brzegiem
const NAME_PX := 48
const DESC_PX := 27
const NOTE_PX := 30
const TRAIT_HEAD_PX := 28
const TRAIT_PX := 27
const LEAD := 9  # interlinia
const MIN_PX := 18
const ICON := &"icon_charge_hood"
const ICON_SIZE := Vector2(40, 44)  # 1:1
const ICON_GAP := 9.0  # od atramentu cyfry do ikony
const NAME_GAP := 24.0  # nazwa – liczba
const SLANT := 0.2  # pochylenie notki

const LIFT := &"lift"  # meta papieru: 0 leży, 1 w powietrzu (cień odjeżdża)
const LIFT_SHADOW := Vector2(26, 34)
const PUNCH := &"punch"  # meta etykiety liczby

const ClassMarks := preload("res://scripts/ui/char_class_marks.gd")

static var _slanted: FontVariation


static func paper_size() -> Vector2:
	return Vector2(W, H)


## Papier z cieniem (cień wg meta LIFT, stoi pod treścią).
static func paper() -> Control:
	var n := Control.new()
	n.name = "Paper"
	n.size = paper_size() + SHADOW
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var px := paper_size()
	var tex := UiAssets.texture(PAPER, Vector2i(px))
	n.draw.connect(func() -> void:
		var lift := float(n.get_meta(LIFT, 0.0))
		n.draw_texture_rect(tex, Rect2(SHADOW + LIFT_SHADOW * lift, px), false,
			Color(Pal.VOID, SHADOW_A * (1.0 - 0.35 * lift)))
		n.draw_texture_rect(tex, Rect2(Vector2.ZERO, px), false))
	return n


## Cała karta (wybór postaci, plansza odblokowania) z jedną pustą kartką; treść (`body_of`) wypełnia `fill`.
static func card() -> Control:
	var info := Control.new()
	info.name = "Info"
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.size = paper_size() + SHADOW
	info.add_child(page())
	return info


## Jedna kartka akt: papier, treść `Body`. Obraca się wokół środka.
static func page() -> Control:
	var p := Control.new()
	p.name = "Page"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = paper_size()
	p.pivot_offset = paper_size() * 0.5
	p.add_child(paper())
	var body := Control.new()
	body.name = "Body"
	body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.size = paper_size()
	p.add_child(body)
	return p


## Treść karty `info` (jej jedynej kartki).
static func body_of(info: Control) -> Control:
	return info.get_node(^"Page/Body") as Control


static func fill(body: Control, c: Dictionary) -> void:
	var head := _row(body)
	_band(head, body.tr("UI_FORM_COMPANY"), HORIZONTAL_ALIGNMENT_LEFT)
	_band(head, body.tr("UI_CHAR_WORKER_FMT") % int(c.get("order", 0)), HORIZONTAL_ALIGNMENT_RIGHT)
	var power := _row(body)
	_power(power, c)
	_para(power, _power_desc(c), DESC_PX, Pal.INK, DESC)
	var earned := _earned(c)
	_tail(_row(body), c, earned.is_empty())
	if earned.is_empty():
		return
	var line := UiAssets.texture(RULE)
	var rule := LevelPaper.art(line, Rect2(RULE_AT, line.get_size()))
	rule.name = "MarksRule"
	body.add_child(rule)
	var w := ClassMarks.GAP * (earned.size() - 1)
	for n in earned:
		w += n.size.x
	var x := roundf((X + X_END - w) * 0.5)
	for n in earned:
		n.position = Vector2(x, MARKS_Y)
		x += n.size.x + ClassMarks.GAP
		body.add_child(n)


## Zdobyte oznaki od lewej: ukończenie, znaki klasy.
static func _earned(c: Dictionary) -> Array[Control]:
	var out: Array[Control] = []
	var who := StringName(str(c.get("id", "")))
	if CharDoneBadge.level_of(who) > 0:
		var done := CharDoneBadge.new()
		done.show_for(who)
		out.append(done)
	else:
		CharDoneBadge.mark_seen(who, 0)  # nowe konto – następne zdobycie znów się przybije
	var marks: Array = c.get("marks", [])
	if not marks.is_empty():
		out.append(ClassMarks.new(marks))
	return out


static func silk(t: String, size: int, col: Color) -> Label:
	var l := UiBits.label(t, &"LabelPlaque", col)
	l.add_theme_font_size_override(&"font_size", size)
	l.uppercase = true
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	return l


static func text(t: String, col: Color, w: float) -> Label:
	var l := UiBits.label(t, &"LabelBody", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.custom_minimum_size = Vector2(w, 0)
	return l


# --- klocki druku ---

static func _row(body: Control) -> Control:
	var n := Control.new()
	n.size = paper_size()
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(n)
	return n


## Napis na bordowym pasku (Silkscreen 16, jak druk poziomu).
static func _band(n: Control, t: String, align: HorizontalAlignment) -> void:
	_place(n, silk(t, 16, Pal.BONE), HEAD, align, VERTICAL_ALIGNMENT_CENTER)


## Wersaliki tuszem w polu `r` (środek w pionie); za długie – mniejszy stopień, aż się zmieszczą.
static func _ink(n: Control, t: String, px: int, col: Color, r: Rect2, bold := false,
		align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := silk(t, px, col)
	var f := DocFont.apply(l, px, bold)
	while px > MIN_PX and f.get_string_size(t.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r.size.x:
		px -= 2
	l.add_theme_font_size_override(&"font_size", px)
	return _place(n, l, r, align, VERTICAL_ALIGNMENT_CENTER)


## Oznacza liczbę, która dobija się po położeniu kartki (skala od środka napisu).
static func _punch(l: Label) -> void:
	var w := l.get_theme_font(&"font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1,
		l.get_theme_font_size(&"font_size")).x
	var x := l.size.x * 0.5
	if l.horizontal_alignment != HORIZONTAL_ALIGNMENT_CENTER:
		x = w * 0.5 if l.horizontal_alignment == HORIZONTAL_ALIGNMENT_LEFT else l.size.x - w * 0.5
	l.pivot_offset = Vector2(x, l.size.y * 0.5)
	l.set_meta(PUNCH, true)


## Akapit w polu `r`.
static func _para(n: Control, t: String, px: int, col: Color, r: Rect2) -> Label:
	var l := text(t, col, r.size.x)
	DocFont.apply(l, px)
	l.add_theme_constant_override(&"line_spacing", LEAD)
	return _place(n, l, r, HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP)


static func _slant() -> Font:
	if _slanted == null:
		_slanted = FontVariation.new()
		_slanted.base_font = DocFont.REGULAR
		_slanted.variation_transform = Transform2D(Vector2(1, SLANT), Vector2(0, 1), Vector2.ZERO)
	return _slanted


static func _place(n: Control, l: Label, r: Rect2, align: HorizontalAlignment, v_align: VerticalAlignment) -> Label:
	CharBits.text_shadow(l, Color(Pal.INK, 0.0), 0)
	l.horizontal_alignment = align
	l.vertical_alignment = v_align
	n.add_child(l)
	l.position = r.position
	l.size = r.size
	return l


# --- treść ze snapshotu ---

## Nazwa mocy po lewej; liczba ładunków i kaptur przy prawej krawędzi. Środek ikony i środek
## cyfr (sam atrament, nie wiersz pisma) leżą na osi wersalików nazwy.
static func _power(n: Control, c: Dictionary) -> void:
	var cap := ink_box(DocFont.REGULAR, NAME_PX, "H")
	var axis := NAME.position.y + (NAME.size.y - DocFont.REGULAR.get_height(NAME_PX)) * 0.5 \
		+ DocFont.REGULAR.get_ascent(NAME_PX) + cap.get_center().y
	var icon := LevelPaper.art(UiAssets.texture(ICON),
		Rect2(Vector2(NAME.end.x - ICON_SIZE.x, axis - ICON_SIZE.y * 0.5).floor(), ICON_SIZE))
	icon.name = "Charges"
	icon.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST  # pikselowa
	icon.mouse_filter = Control.MOUSE_FILTER_PASS
	icon.tooltip_text = n.tr("UI_CS_CHARGES")
	n.add_child(icon)
	var num := silk(_charges(c), NAME_PX, Pal.INK)
	DocFont.apply(num, NAME_PX, true)
	var ink := ink_box(DocFont.BOLD, NAME_PX, num.text)
	var mid := icon.position.y + ICON_SIZE.y * 0.5
	var at := Vector2(icon.position.x - ICON_GAP - ink.end.x,
		mid - ink.get_center().y - DocFont.BOLD.get_ascent(NAME_PX)).round()
	_place(n, num, Rect2(at, num.get_minimum_size()), HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP)
	_punch(num)
	_ink(n, _power_name(c), NAME_PX, Pal.INK,
		Rect2(NAME.position, Vector2(at.x + ink.position.x - NAME_GAP - X, NAME.size.y)))


## Prostokąt samego atramentu napisu względem początku linii bazowej (y w górę ujemne).
static func ink_box(font: Font, px: int, t: String) -> Rect2:
	var ts := TextServerManager.get_primary_interface()
	var line := TextLine.new()
	line.add_string(t, font, px)
	var box := Rect2()
	var x := 0.0
	for g: Dictionary in ts.shaped_text_get_glyphs(line.get_rid()):
		var at := Vector2i(px, 0)
		var r := Rect2(ts.font_get_glyph_offset(g["font_rid"], at, g["index"]) + Vector2(x, 0) + g["offset"],
			ts.font_get_glyph_size(g["font_rid"], at, g["index"]))
		box = r if box.size == Vector2.ZERO else box.merge(r)
		x += float(g["advance"])
	return box


## Dół karty: cecha postaci (`trait_name_key` / `trait_key` – np. Gorąca seria Hazardzisty), a bez cechy – notka.
static func _tail(n: Control, c: Dictionary, free: bool) -> void:
	if str(c.get("trait_key", "")) == "":
		var l := _para(n, _note(c), NOTE_PX, Pal.SCAB_DEEP,
			Rect2(NOTE.position, Vector2(NOTE.size.x, NOTE_FREE if free else NOTE.size.y)))
		l.add_theme_font_override(&"font", _slant())
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		return
	n.name = "Trait"
	_ink(n, CharBits.tr_key(str(c["trait_name_key"])), TRAIT_HEAD_PX, Pal.SCAB, TRAIT_HEAD, true)
	_para(n, CharBits.tr_key(str(c["trait_key"]), c.get("trait_args", {})), TRAIT_PX, Pal.SCAB_DEEP, TRAIT)


static func _note(c: Dictionary) -> String:
	var key := "CHAR_%s_DESC" % str(c.get("id", "")).to_upper()
	return CharBits.tr_key(key if TranslationServer.translate(key) != key else str(c.get("motto_key", "")))


static func _power_name(c: Dictionary) -> String:
	return CharBits.tr_key("UI_CREST_%s_NAME" % str(c.get("id", "")).to_upper())


static func _power_desc(c: Dictionary) -> String:
	var cp: Dictionary = c.get("class_power", {})
	return CharBits.tr_key("UI_CREST_%s_DESC" % str(c.get("id", "")).to_upper(),
		{"p": roundi(float(cp.get("chance", 0.0)) * 100.0), "mult": DB.whole_num(float(cp.get("mult", 2.0)))})


static func _charges(c: Dictionary) -> String:
	return str(int((c.get("class_power", {}) as Dictionary).get("max", 0)))
