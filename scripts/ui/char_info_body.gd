# CharInfoBody – karta postaci na wyborze postaci i planszy odblokowania, w stylu druku firmy:
# papier `form_worker_card` (art/v3/gen_char_forms.py) z oderwaną górą i dołem, bordowy pasek z oznaczeniem
# `P-001` (litera i trzy cyfry kolejności), pismo maszynowe (DocFont). Karta stoi u góry ekranu (CARD_POS).
# Układ autora z 30.12.2026, od góry: duża nazwa klasy krojem tytułów (BannerCloth.font), pod nią opis klasy
# kursywą (CHAR_<ID>_DESC) i linia; gruba nazwa mocy, a w tym samym wierszu po prawej liczba ładunków
# i zakapturzona postać z automatu
# (`icon_charge_hood` – zawsze czarny kaptur, bez barw klas); drobny opis mocy;
# pod linią plusy i minusy postaci z neonowym znakiem (NeonSign), potem umiejętność pasywna z nagłówkiem;
# pod drugą linią TYLKO zdobyte oznaki: ukończone zlecenie i głębia (CharDoneBadge, poziom z Meta),
# potem znaki klasy (char_class_marks.gd: bez umów, NIMB, Siarka). Część bez treści nie ma też linii.
# Wiersze to klucze CHAR_<ID>_PLUS_<n>, CHAR_<ID>_MINUS_<n>, CHAR_<ID>_PASSIVE – nowy klucz = nowy wiersz.
# Papier ma wysokość treści (`fill`). Karta = kartka (`page`: papier i treść) w stałym węźle – CharEnterPanel
# przekłada kartki jak w aktach.
# Liczba z PUNCH dobija się po położeniu kartki. Tylko formatowanie snapshotu.
class_name CharInfoBody
extends RefCounted

const CARD_POS := Vector2(32, 56)  # miejsce karty na ekranie wyboru i odblokowania postaci

const W := 600.0
const H := 640.0  # cały papier z pliku = największa wysokość karty
const PAPER := &"form_worker_card"
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const X := 36.0  # tekst: od – do (px druku)
const X_END := 570.0
const HEAD := Rect2(X, 23, X_END - X, 24)
const TOP := 68.0  # pierwszy wiersz pod bordowym paskiem
const TITLE_H := 74.0  # nazwa klasy
const TITLE_PX := 72
const ABOUT_PX := 22  # opis klasy
const SLANT := 0.2  # pochylenie opisu klasy
const NAME := Rect2(X, 0, X_END - X, 44)  # wiersz: nazwa mocy, liczba ładunków i kaptur (y od góry wiersza)
const DESC_Y := 56.0  # opis mocy od góry wiersza nazwy
const MIN_H := 300.0  # najkrótsza karta
const RULE := &"form_worker_card_rule"
const RULE_X := 28.0
const RULE_GAP := 16.0  # od treści do linii i od linii do treści
const ROW_GAP := 10.0  # między wierszami plusów i minusów
const PASSIVE_GAP := 20.0  # nad nagłówkiem umiejętności pasywnej
const PASSIVE_HEAD_H := 30.0
const BOTTOM := 44.0  # od treści do dołu papieru (oderwany brzeg)
const SIGN_W := 34.0  # wcięcie tekstu za znakiem plus / minus
const SIGN_OUT := 10.0  # poświata znaku wychodzi w lewo – rurka równo z tekstem
const NAME_PX := 34
const TEXT_PX := 20  # opis mocy, plusy, minusy, umiejętność pasywna
const PASSIVE_HEAD_PX := 18
const LEAD := 6  # interlinia
const MIN_PX := 16
const ICON := &"icon_charge_hood"
const ICON_SIZE := Vector2i(30, 33)
const ICON_GAP := 7.0  # od atramentu cyfry do ikony
const NAME_GAP := 24.0  # nazwa – liczba
const TAIL := 60.0  # dół papieru z oderwanym brzegiem; wyżej papier skraca się do treści
const TAIL_BLEND := 40.0  # przejście środka papieru w dół

const LIFT := &"lift"  # meta papieru: 0 leży, 1 w powietrzu (cień odjeżdża)
const LIFT_SHADOW := Vector2(26, 34)
const PUNCH := &"punch"  # meta etykiety liczby

const ClassMarks := preload("res://scripts/ui/char_class_marks.gd")
const NeonSign := preload("res://scripts/ui/char_neon_sign.gd")

static var _slanted: FontVariation


static func paper_size() -> Vector2:
	return Vector2(W, H)


## Papier z cieniem (cień wg meta LIFT, stoi pod treścią); wysokość = `size.y` bez cienia.
static func paper() -> Control:
	var n := Control.new()
	n.name = "Paper"
	n.size = paper_size() + SHADOW
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var tex := UiAssets.texture(PAPER, Vector2i(paper_size()))
	n.draw.connect(func() -> void:
		var lift := float(n.get_meta(LIFT, 0.0))
		var h := n.size.y - SHADOW.y
		_sheet(n, tex, SHADOW + LIFT_SHADOW * lift, h, Color(Pal.VOID, SHADOW_A * (1.0 - 0.35 * lift)), 0.0)
		_sheet(n, tex, Vector2.ZERO, h, Color.WHITE, TAIL_BLEND))
	return n


## Papier skrócony do `h`: góra pliku i jego oderwany dół; `blend` – miękkie przejście nad dołem (cień bez niego).
static func _sheet(n: Control, tex: Texture2D, at: Vector2, h: float, col: Color, blend: float) -> void:
	var cut := h - TAIL
	n.draw_texture_rect_region(tex, Rect2(at, Vector2(W, cut)), Rect2(0, 0, W, cut), col)
	n.draw_texture_rect_region(tex, Rect2(at + Vector2(0, cut), Vector2(W, TAIL)), Rect2(0, H - TAIL, W, TAIL), col)
	if blend <= 0.0 or h >= H:
		return
	var pts := PackedVector2Array([Vector2(0, -blend), Vector2(W, -blend), Vector2(W, 0), Vector2(0, 0)])
	var pos := PackedVector2Array()
	var uvs := PackedVector2Array()
	for p in pts:
		pos.append(at + Vector2(0, cut) + p)
		uvs.append((Vector2(0, H - TAIL) + p) / paper_size())
	var none := Color(col, 0.0)
	n.draw_polygon(pos, PackedColorArray([none, none, col, col]), uvs, tex)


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


## Wypełnia pustą kartkę i dopasowuje papier do treści.
static func fill(body: Control, c: Dictionary) -> void:
	var head := _row(body)
	_band(head, body.tr("UI_FORM_COMPANY"), HORIZONTAL_ALIGNMENT_LEFT)
	_band(head, body.tr("UI_CHAR_WORKER_FMT") % int(c.get("order", 0)), HORIZONTAL_ALIGNMENT_RIGHT)
	var y := _about(body, c)
	var power := _row(body)
	power.name = "Power"
	power.position.y = y
	_power(power, c)
	y += _para(power, _power_desc(c), Vector2(X, DESC_Y))
	y = _traits(body, c, y)
	y = _marks(body, c, y)
	_fit(body, y + BOTTOM)


## Góra druku: nazwa klasy, opis klasy kursywą i linia; zwraca górę wiersza mocy.
static func _about(body: Control, c: Dictionary) -> float:
	var n := _row(body)
	n.name = "About"
	_title(n, CharBits.tr_key(str(c.get("name_key", ""))), TOP)
	var y := TOP + TITLE_H
	var key := "CHAR_%s_DESC" % str(c.get("id", "")).to_upper()
	if _has(key):
		y = _para(n, CharBits.tr_key(key), Vector2(X, y), ABOUT_PX, Pal.SCAB_DEEP, _slant())
	return _rule(body, "AboutRule", y)


## Nazwa klasy krojem tytułów, tuszem; za długa – mniejszy stopień.
static func _title(n: Control, t: String, y: float) -> void:
	var f := BannerCloth.font()
	var l := UiBits.label(ScreenBanner.title_case(t), &"LabelPlaque", Pal.INK)
	l.name = "Title"
	l.uppercase = false
	var px := TITLE_PX
	while px > MIN_PX and f.get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > X_END - X:
		px -= 2
	l.add_theme_font_override(&"font", f)
	l.add_theme_font_size_override(&"font_size", px)
	var box := ink_box(f, px, "H")  # wersaliki od góry pola
	var at := Vector2(X, y - f.get_ascent(px) - box.position.y)
	_place(n, l, Rect2(at, Vector2(X_END - X, f.get_height(px))), HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP)


## Pismo maszynowe pochylone w prawo.
static func _slant() -> Font:
	if _slanted == null:
		_slanted = FontVariation.new()
		_slanted.base_font = DocFont.REGULAR
		_slanted.variation_transform = Transform2D(Vector2(1, SLANT), Vector2(0, 1), Vector2.ZERO)
	return _slanted


## Kartka i papier na wysokość `h`.
static func _fit(body: Control, h: float) -> void:
	var px := Vector2(W, clampf(ceilf(h), MIN_H, H))
	body.size = px
	var p := body.get_parent() as Control
	var sheet := p.get_node_or_null(^"Paper") as Control if p != null else null
	if sheet == null:
		return
	p.size = px
	p.pivot_offset = px * 0.5
	sheet.size = px + SHADOW
	sheet.queue_redraw()


## Linia druku pod treścią kończącą się na `y`; zwraca górę następnej części.
static func _rule(body: Control, what: String, y: float) -> float:
	var tex := UiAssets.texture(RULE)
	var rule := LevelPaper.art(tex, Rect2(Vector2(RULE_X, roundf(y + RULE_GAP)), tex.get_size()))
	rule.name = what
	body.add_child(rule)
	return rule.position.y + rule.size.y + RULE_GAP


## Plusy, minusy i umiejętność pasywna; bez nich – nic. Zwraca dół treści.
static func _traits(body: Control, c: Dictionary, y: float) -> float:
	var id := str(c.get("id", "")).to_upper()
	var rows: Array[Array] = []
	for t in _lines("CHAR_%s_PLUS_" % id, c.get("boon_args", {})):
		rows.append([true, t])
	for t in _lines("CHAR_%s_MINUS_" % id, c.get("bane_args", {})):
		rows.append([false, t])
	var passive := "CHAR_%s_PASSIVE" % id
	var has_passive := _has(passive)
	if rows.is_empty() and not has_passive:
		return y
	y = _rule(body, "TraitsRule", y)
	var n := _row(body)
	n.name = "Traits"
	var cap := ink_box(DocFont.REGULAR, TEXT_PX, "H")
	var axis := DocFont.REGULAR.get_ascent(TEXT_PX) + cap.get_center().y  # środek wersalików pierwszej linijki
	for i in rows.size():
		if i > 0:
			y += ROW_GAP
		var mark := NeonSign.new(rows[i][0])
		mark.position = Vector2(X - SIGN_OUT, y + axis - mark.size.y * 0.5)
		n.add_child(mark)
		y = _para(n, rows[i][1], Vector2(X + SIGN_W, y))
	if not has_passive:
		return y
	if not rows.is_empty():
		y += PASSIVE_GAP
	var title := CharBits.tr_key("CHAR_PASSIVE_LABEL")
	var its_name := CharBits.tr_key(str(c.get("trait_name_key", "")))
	if its_name != "":
		title += " · " + its_name
	_ink(n, title, PASSIVE_HEAD_PX, Pal.SCAB, Rect2(X, y, X_END - X, PASSIVE_HEAD_H), true)
	return _para(n, CharBits.tr_key(passive, c.get("trait_args", {})), Vector2(X, y + PASSIVE_HEAD_H))


## Teksty kolejnych kluczy `prefix`1, `prefix`2…
static func _lines(prefix: String, args: Dictionary) -> PackedStringArray:
	var out := PackedStringArray()
	while _has(prefix + str(out.size() + 1)):
		out.append(CharBits.tr_key(prefix + str(out.size() + 1), args))
	return out


static func _has(key: String) -> bool:
	return TranslationServer.translate(key) != key


## Rząd zdobytych oznak na środku druku; bez żadnej – nic. Zwraca dół treści.
static func _marks(body: Control, c: Dictionary, y: float) -> float:
	var earned := _earned(c)
	if earned.is_empty():
		return y
	y = _rule(body, "MarksRule", y)
	var w := ClassMarks.GAP * (earned.size() - 1)
	for n in earned:
		w += n.size.x
	var x := roundf((X + X_END - w) * 0.5)
	for n in earned:
		n.position = Vector2(x, y)
		x += n.size.x + ClassMarks.GAP
		body.add_child(n)
	return y + ClassMarks.CELL.y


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


static func caps(t: String, size: int, col: Color) -> Label:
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


## Napis na bordowym pasku (BT Elite 16, jak druk poziomu).
static func _band(n: Control, t: String, align: HorizontalAlignment) -> void:
	_place(n, caps(t, 16, Pal.BONE), HEAD, align, VERTICAL_ALIGNMENT_CENTER)


## Wersaliki tuszem w polu `r` (środek w pionie); za długie – mniejszy stopień, aż się zmieszczą.
static func _ink(n: Control, t: String, px: int, col: Color, r: Rect2, bold := false,
		align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := caps(t, px, col)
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


## Drobny akapit od `at` do prawego marginesu; zwraca jego dół.
static func _para(n: Control, t: String, at: Vector2, px := TEXT_PX, col := Pal.INK, font: Font = null) -> float:
	var w := X_END - at.x
	var l := text(t, col, w)
	var f := DocFont.apply(l, px)
	if font != null:
		f = font
		l.add_theme_font_override(&"font", f)
	l.add_theme_constant_override(&"line_spacing", LEAD)
	var line := f.get_height(px)
	var lines := roundf(f.get_multiline_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, w, px).y / line)
	_place(n, l, Rect2(at, Vector2(w, lines * (line + LEAD))), HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP)
	return at.y + lines * (line + LEAD) - LEAD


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
	var cap := ink_box(DocFont.BOLD, NAME_PX, "H")
	var axis := NAME.position.y + (NAME.size.y - DocFont.BOLD.get_height(NAME_PX)) * 0.5 \
		+ DocFont.BOLD.get_ascent(NAME_PX) + cap.get_center().y
	var icon := LevelPaper.art(LevelPaper.scaled(ICON, ICON_SIZE),
		Rect2(Vector2(NAME.end.x - ICON_SIZE.x, axis - ICON_SIZE.y * 0.5).floor(), Vector2(ICON_SIZE)))
	icon.name = "Charges"
	icon.mouse_filter = Control.MOUSE_FILTER_PASS
	icon.tooltip_text = n.tr("UI_CS_CHARGES")
	n.add_child(icon)
	var num := caps(_charges(c), NAME_PX, Pal.INK)
	DocFont.apply(num, NAME_PX, true)
	var ink := ink_box(DocFont.BOLD, NAME_PX, num.text)
	var mid := icon.position.y + ICON_SIZE.y * 0.5
	var at := Vector2(icon.position.x - ICON_GAP - ink.end.x,
		mid - ink.get_center().y - DocFont.BOLD.get_ascent(NAME_PX)).round()
	_place(n, num, Rect2(at, num.get_minimum_size()), HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP)
	_punch(num)
	_ink(n, _power_name(c), NAME_PX, Pal.INK,
		Rect2(NAME.position, Vector2(at.x + ink.position.x - NAME_GAP - X, NAME.size.y)), true)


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


static func _power_name(c: Dictionary) -> String:
	return CharBits.tr_key("UI_CREST_%s_NAME" % str(c.get("id", "")).to_upper())


static func _power_desc(c: Dictionary) -> String:
	var cp: Dictionary = c.get("class_power", {})
	return CharBits.tr_key("UI_CREST_%s_DESC" % str(c.get("id", "")).to_upper(),
		{"p": roundi(float(cp.get("chance", 0.0)) * 100.0), "mult": DB.whole_num(float(cp.get("mult", 2.0)))})


static func _charges(c: Dictionary) -> String:
	return str(int((c.get("class_power", {}) as Dictionary).get("max", 0)))
