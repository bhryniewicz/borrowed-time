# CharInfoBody – karta pracownika na wyborze postaci w stylu druku poziomu (LevelOrderForm): oderwana góra i dół,
# bordowy pasek z oznaczeniem `AKTA OSOBOWE P-0<kolejność postaci>`, pismo maszynowe (DocFont) w stopniach druku
# poziomu. Treść: moc klasy z liczbą ładunków, zalety i wady liczbami, cecha postaci albo notka.
# Układ rubryk (`layout`, warianty do wyboru autora 22.12.2026; papier `form_worker_<n>`, art/v3/gen_char_forms.py):
#   1 – MOC KLASY i ŁADUNKI w jednej linii, nazwa i opis mocy, dwie kolumny zalety | wady, notka;
#   2 – karta personalna: wiersze z etykietą po lewej (stanowisko, moc, ładunki, zalety, wady, uwagi);
#   3 – ładunki dużą liczbą w ramce przy pasku, moc jako wyróżniony akapit, cechy listą ze znakiem ✓ / ✗.
# Karta = kartka (`page`: papier, odcisk UNDEVIL INC. pod tekstem, treść) w stałym węźle – CharEnterPanel przekłada
# kartki jak w aktach. Liczby z PUNCH (ładunki, zalety, wady) dobijają się po położeniu kartki.
# Tylko formatowanie snapshotu – nic nie liczy.
class_name CharInfoBody
extends RefCounted

const W := 600.0
const HEIGHTS := {1: 620.0, 2: 692.0, 3: 610.0}  # wysokości plików papieru
const PAPER_PREFIX := "form_worker_"
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6
const X := 36.0  # tekst: od – do (px druku)
const X_END := 570.0
const HEAD := Rect2(X, 23, X_END - X, 24)
# Pismo jak na druku poziomu (LevelOrderForm.TYPE): tytuł, liczba, etykieta, opis.
const TITLE_PX := 50
const VALUE_PX := 58
const NOTE_PX := 26
const TEXT_PX := 23
const MIN_PX := 18
const LINE := 26.0  # wiersz opisu
const TRAIT_HEAD := Rect2(0, -10, 0, 34)  # nagłówek cechy względem początku notki

const STAMP_ID := &"undevil_stamp"
const STAMP_SIZE := Vector2(190, 190)  # plik kwadratowy, sam odcisk ma połowę wysokości
const STAMP_AT := Vector2(478, 562)  # środek odcisku
const STAMP_ROT := -0.13
const STAMP_A := 0.42  # tusz pod tekstem – tekst zostaje czytelny
const LIFT := &"lift"  # meta papieru: 0 leży, 1 w powietrzu (cień odjeżdża)
const LIFT_SHADOW := Vector2(26, 34)
const PUNCH := &"punch"  # meta etykiety liczby

## Próbki koloru nadruku (sonda `--card=`; autor wybiera 23.12.2026): `mono` – czarny tusz (gra), `color` – nagłówki
## rubryk bordo i ładunki czerwienią tuszu, `accent` – ładunki kolorem postaci.
const PRINTS: Array[StringName] = [&"mono", &"color", &"accent"]

static var layout := 1
static var print_style := &"mono"


static func paper_size() -> Vector2:
	return Vector2(W, HEIGHTS[layout])


## Papier z cieniem (cień wg meta LIFT, stoi pod treścią).
static func paper() -> Control:
	var n := Control.new()
	n.name = "Paper"
	n.size = paper_size() + SHADOW
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var px := paper_size()
	var tex := UiAssets.texture(StringName(PAPER_PREFIX + str(layout)), Vector2i(px))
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


## Jedna kartka akt: papier, odcisk pieczątki, treść `Body`. Obraca się wokół środka.
static func page() -> Control:
	var p := Control.new()
	p.name = "Page"
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.size = paper_size()
	p.pivot_offset = paper_size() * 0.5
	p.add_child(paper())
	var stamp := TextureRect.new()
	stamp.name = "Stamp"
	stamp.texture = UiAssets.texture(STAMP_ID)
	stamp.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	stamp.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	stamp.mouse_filter = Control.MOUSE_FILTER_IGNORE
	stamp.size = STAMP_SIZE
	stamp.pivot_offset = STAMP_SIZE * 0.5
	stamp.position = STAMP_AT - STAMP_SIZE * 0.5
	stamp.rotation = STAMP_ROT
	stamp.modulate.a = STAMP_A
	p.add_child(stamp)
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
	_band(head, body.tr("UI_CHAR_WORKER_FMT").format({"n": int(c.get("order", 0))}), HORIZONTAL_ALIGNMENT_RIGHT)
	match layout:
		2:
			_personal(body, c)
		3:
			_ledger(body, c)
		_:
			_columns(body, c)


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


static func _body_text(n: Control, t: String, col: Color, r: Rect2) -> Label:
	return _place(n, _doc(t, col, r.size.x), r, HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP)


## Zdanie krojem opisu druku poziomu.
static func _doc(t: String, col: Color, w: float) -> Label:
	var l := text(t, col, w)
	DocFont.apply(l, TEXT_PX)
	l.add_theme_constant_override(&"line_spacing", LevelOrderForm.TEXT_LEAD)
	CharBits.text_shadow(l, Color(Pal.INK, 0.0), 0)
	return l


static func _place(n: Control, l: Label, r: Rect2, align: HorizontalAlignment, v_align: VerticalAlignment) -> Label:
	CharBits.text_shadow(l, Color(Pal.INK, 0.0), 0)
	l.horizontal_alignment = align
	l.vertical_alignment = v_align
	n.add_child(l)
	l.position = r.position
	l.size = r.size
	return l


## Kolor nagłówków rubryk.
static func _head_color() -> Color:
	return Pal.VOID if print_style == &"mono" else Pal.SCAB


static func _charges_color(c: Dictionary) -> Color:
	match print_style:
		&"color":
			return Pal.BLOOD
		&"accent":
			var id := StringName(str(c.get("id", "")))
			return CharEnterFx.COL.get(id, CharEnterFx.COL[CharEnterFx.NEUTRAL])["main"]
	return Pal.INK


static func _has_key(key: String) -> bool:
	return TranslationServer.translate(key) != key


# --- treść ze snapshotu ---

static func _note(c: Dictionary) -> String:
	var key := "CHAR_%s_DESC" % str(c.get("id", "")).to_upper()
	return CharBits.tr_key(key if _has_key(key) else str(c.get("motto_key", "")))


static func _power_name(c: Dictionary) -> String:
	return CharBits.tr_key("UI_CREST_%s_NAME" % str(c.get("id", "")).to_upper())


static func _power_desc(c: Dictionary) -> String:
	var cp: Dictionary = c.get("class_power", {})
	return CharBits.tr_key("UI_CREST_%s_DESC" % str(c.get("id", "")).to_upper(),
		{"p": roundi(float(cp.get("chance", 0.0)) * 100.0), "mult": DB.whole_num(float(cp.get("mult", 2.0)))})


static func _charges(c: Dictionary) -> String:
	return str(int((c.get("class_power", {}) as Dictionary).get("max", 0)))


## Zaleta (`boon`) / wada (`bane`): {val, lbl, sub}; brak skrótu – `val` puste, `lbl` = pełne zdanie z danych
## postaci; postać bez tej cechy – {}.
static func _mod(c: Dictionary, kind: String) -> Dictionary:
	if (c.get(kind, []) as Array).is_empty():
		return {}
	var kargs: Dictionary = c.get(kind + "_args", {})
	var pre := "UI_CS_%s_%s" % [str(c.get("id", "")).to_upper(), kind.to_upper()]
	var short := _has_key(pre + "_VAL")
	return {"val": CharBits.tr_key(pre + "_VAL", kargs) if short else "",
		"lbl": CharBits.tr_key(pre + "_LBL" if short else str(c.get(kind + "_key", "")), kargs),
		"sub": CharBits.tr_key(pre + "_SUB", kargs) if short and _has_key(pre + "_SUB") else ""}


static func _mod_color(kind: String) -> Color:
	return Pal.INK if kind == "boon" else Pal.SCAB


## Nazwa cechy (wersaliki, zawijana) i dopisek od `at` w dół; `mid_h` > 0 – razem wyśrodkowane w tej wysokości.
static func _mod_text(n: Control, m: Dictionary, at: Vector2, w: float, mid_h := 0.0) -> void:
	var col := UiBits.vbox(0)
	col.alignment = BoxContainer.ALIGNMENT_CENTER if mid_h > 0.0 else BoxContainer.ALIGNMENT_BEGIN
	var lbl := _doc(str(m["lbl"]), Pal.INK, w)
	lbl.uppercase = true
	col.add_child(lbl)
	if str(m["sub"]) != "":
		col.add_child(_doc(str(m["sub"]), Pal.SCAB_DEEP, w))
	n.add_child(col)
	col.position = at
	col.size = Vector2(w, mid_h)


## Dół karty: cecha postaci (`trait_name_key` / `trait_key` – np. Gorąca seria Hazardzisty), a bez cechy – notka.
static func _tail(body: Control, c: Dictionary, r: Rect2) -> void:
	var n := _row(body)
	if str(c.get("trait_key", "")) == "":
		_body_text(n, _note(c), Pal.SCAB_DEEP, r)
		return
	n.name = "Trait"
	_ink(n, CharBits.tr_key(str(c["trait_name_key"])), NOTE_PX, _head_color(), Rect2(r.position + TRAIT_HEAD.position,
		Vector2(r.size.x, TRAIT_HEAD.size.y)), true)
	_body_text(n, CharBits.tr_key(str(c["trait_key"]), c.get("trait_args", {})), Pal.SCAB_DEEP,
		Rect2(r.position + Vector2(0, TRAIT_HEAD.end.y), r.size))


# --- układ 1: moc i ładunki w linii, dwie kolumny ---

static func _columns(body: Control, c: Dictionary) -> void:
	var w := X_END - X
	var top := _row(body)
	_ink(top, body.tr("UI_CS_CLASS_POWER"), NOTE_PX, _head_color(), Rect2(X, 64, 250, 40), true)
	var num := _ink(top, _charges(c), VALUE_PX, _charges_color(c), Rect2(X_END - 90, 62, 90, 52), true,
		HORIZONTAL_ALIGNMENT_RIGHT)
	_punch(num)
	var num_w := DocFont.BOLD.get_string_size(num.text, HORIZONTAL_ALIGNMENT_LEFT, -1, VALUE_PX).x
	_ink(top, body.tr("UI_CS_CHARGES"), NOTE_PX, _head_color(), Rect2(X + 250, 64, w - 250 - num_w - 14, 40), true,
		HORIZONTAL_ALIGNMENT_RIGHT)
	var power := _row(body)
	_ink(power, _power_name(c), TITLE_PX, Pal.INK, Rect2(X, 114, w, 58))
	_body_text(power, _power_desc(c), Pal.SCAB_DEEP, Rect2(X, 174, w, LINE * 3))
	var mods := _row(body)
	var x := X
	for kind: String in ["boon", "bane"]:
		var cw := 250.0
		_ink(mods, body.tr("UI_CS_%sS" % kind.to_upper()), NOTE_PX, _head_color(), Rect2(x, 269, cw, 34), true)
		var m := _mod(c, kind)
		if m.is_empty():
			_ink(mods, body.tr("UI_CS_NONE"), NOTE_PX, Pal.SCAB_DEEP, Rect2(x, 312, cw, 48))
		elif str(m["val"]) == "":
			_body_text(mods, str(m["lbl"]), Pal.INK, Rect2(x, 316, cw, LINE * 4))
		else:
			_punch(_ink(mods, str(m["val"]), VALUE_PX, _mod_color(kind), Rect2(x, 313, cw, 52), true))
			_mod_text(mods, m, Vector2(x, 370), cw)
		x = 320.0
	_tail(body, c, Rect2(X, 454, w, LINE * 5))


# --- układ 2: karta personalna ---

static func _personal(body: Control, c: Dictionary) -> void:
	const VX := 202.0
	var w := X_END - VX
	_rubric(body, "UI_CS_POSITION", 53, 53, func(n: Control) -> void:
		_ink(n, CharBits.tr_key(str(c.get("name_key", ""))), NOTE_PX, Pal.INK, Rect2(VX, 56, w, 50)))
	_rubric(body, "UI_CS_CLASS_POWER", 108, 48, func(n: Control) -> void:
		_ink(n, _power_name(c), 34, Pal.INK, Rect2(VX, 112, w, 44))
		_body_text(n, _power_desc(c), Pal.SCAB_DEEP, Rect2(VX, 154, w, LINE * 4)))
	_rubric(body, "UI_CS_CHARGES", 268, 52, func(n: Control) -> void:
		_punch(_ink(n, _charges(c), 42, _charges_color(c), Rect2(VX, 272, w, 48), true)))
	var y := 322.0
	for kind: String in ["boon", "bane"]:
		_rubric(body, "UI_CS_%sS" % kind.to_upper(), y, 84, func(n: Control) -> void:
			_mod_line(n, _mod(c, kind), kind, Vector2(VX, y), Vector2(w, 84), 112))
		y += 86.0
	_rubric(body, "UI_CS_NOTES", 494, 48, func(n: Control) -> void:
		_body_text(n, _note(c), Pal.SCAB_DEEP, Rect2(VX, 500, w, LINE * 6)))


static func _rubric(body: Control, key: String, y: float, h: float, build: Callable) -> void:
	var n := _row(body)
	_ink(n, body.tr(key), TEXT_PX, _head_color(), Rect2(X, y, 144, h), true)
	build.call(n)


## Cecha w jednym wierszu: liczba w polu `val_w`, obok nazwa z dopiskiem.
static func _mod_line(n: Control, m: Dictionary, kind: String, at: Vector2, size: Vector2, val_w: float) -> void:
	if m.is_empty():
		_ink(n, n.tr("UI_CS_NONE"), NOTE_PX, Pal.SCAB_DEEP, Rect2(at, size))
		return
	if str(m["val"]) == "":
		_body_text(n, str(m["lbl"]), Pal.INK, Rect2(at, size))
		return
	_punch(_ink(n, str(m["val"]), 42, _mod_color(kind), Rect2(at, Vector2(val_w, size.y)), true))
	_mod_text(n, m, at + Vector2(val_w + 12, 0), size.x - val_w - 12, size.y)


# --- układ 3: ładunki w ramce, cechy listą ---

static func _ledger(body: Control, c: Dictionary) -> void:
	var w := X_END - X
	var top := _row(body)
	_ink(top, body.tr("UI_CS_CLASS_POWER"), NOTE_PX, _head_color(), Rect2(X, 66, 390, 34), true)
	_ink(top, _power_name(c), TITLE_PX, Pal.INK, Rect2(X, 108, 390, 58))
	_punch(_ink(top, _charges(c), VALUE_PX, _charges_color(c), Rect2(442, 74, 126, 58), true, HORIZONTAL_ALIGNMENT_CENTER))
	_ink(top, body.tr("UI_CS_CHARGES"), 20, _head_color(), Rect2(442, 136, 126, 26), true, HORIZONTAL_ALIGNMENT_CENTER)
	_body_text(_row(body), _power_desc(c), Pal.SCAB_DEEP, Rect2(X + 8, 190, w - 8, LINE * 3))
	var y := 288.0
	for kind: String in ["boon", "bane"]:
		var n := _row(body)
		var mark := Control.new()
		mark.position = Vector2(X, y + 21)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.draw.connect(_draw_mark.bind(mark, kind == "boon"))
		n.add_child(mark)
		_mod_line(n, _mod(c, kind), kind, Vector2(X + 44, y), Vector2(w - 44, 70), 150)
		y += 76.0
	_tail(body, c, Rect2(X, 446, w, LINE * 5))


## Znak ✓ / ✗ w kwadracie 28 px (siatka 4 px).
static func _draw_mark(n: Control, good: bool) -> void:
	n.draw_rect(Rect2(0, 0, 28, 28), Pal.VOID if good else Pal.SCAB)
	var dots: Array[Vector2i] = [Vector2i(1, 3), Vector2i(2, 4), Vector2i(3, 3), Vector2i(4, 2), Vector2i(5, 1)]
	if not good:
		dots = [Vector2i(1, 1), Vector2i(2, 2), Vector2i(3, 3), Vector2i(4, 4), Vector2i(5, 5), Vector2i(5, 1),
			Vector2i(4, 2), Vector2i(2, 4), Vector2i(1, 5)]
	for d in dots:
		n.draw_rect(Rect2(d.x * 4, d.y * 4, 4, 4), Pal.BONE)
