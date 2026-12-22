# CharInfoBody – karta pracownika na wyborze postaci: druk UNDEVIL INC. (papier i bordowy pasek jak raport i druki
# Ocalonego), numer `002-<kolejność postaci>`. Treść: moc klasy z liczbą ładunków, zalety i wady liczbami, notka.
# Układ rubryk (`layout`, warianty do wyboru autora 22.12.2026; papier `form_worker_<n>`, art/v3/gen_char_forms.py):
#   1 – MOC KLASY i ŁADUNKI w jednej linii, nazwa i opis mocy, dwie kolumny zalety | wady, notka;
#   2 – karta personalna: wiersze z etykietą po lewej (stanowisko, moc, ładunki, zalety, wady, uwagi);
#   3 – ładunki dużą liczbą w ramce przy pasku, moc jako wyróżniony akapit, cechy listą ze znakiem ✓ / ✗.
# Każdy wiersz to osobny Control od x = 0 (CharEnterPanel wsuwa wiersze po kolei). Tylko formatowanie snapshotu –
# nic nie liczy.
class_name CharInfoBody
extends RefCounted

const W := 600.0
const HEIGHTS := {1: 582.0, 2: 692.0, 3: 574.0}  # wysokości plików papieru
const PAPER_PREFIX := "form_worker_"
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.55
const X := 60.0  # tekst: od – do (px druku)
const X_END := 570.0
const LINE := 28.0  # Pixelify 22 / 28
const HEAD := Rect2(X, 22, X_END - X, 26)

static var layout := 1


static func paper_size() -> Vector2:
	return Vector2(W, HEIGHTS[layout])


## Papier z cieniem (rysuje się raz, stoi pod treścią).
static func paper() -> Control:
	var n := Control.new()
	n.name = "Paper"
	n.size = paper_size() + SHADOW
	n.mouse_filter = Control.MOUSE_FILTER_IGNORE
	n.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var px := paper_size()
	var tex := UiAssets.texture(StringName(PAPER_PREFIX + str(layout)), Vector2i(px))
	n.draw.connect(func() -> void:
		n.draw_texture_rect(tex, Rect2(SHADOW, px), false, Color(Pal.INK, SHADOW_A))
		n.draw_texture_rect(tex, Rect2(Vector2.ZERO, px), false))
	return n


static func fill(body: Control, c: Dictionary) -> void:
	var head := _row(body)
	_ink(head, body.tr("UI_FORM_COMPANY"), 16, Pal.BONE, HEAD)
	_ink(head, body.tr("UI_CHAR_WORKER_FMT").format({"n": int(c.get("order", 0))}), 16, Pal.BONE_SHADE, HEAD,
		HORIZONTAL_ALIGNMENT_RIGHT)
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


## Napis Silkscreen tuszem w polu `r` (środek w pionie); za długi – najbliższy mniejszy krok 40 / 32 / 24 / 16.
static func _ink(n: Control, t: String, size: int, col: Color, r: Rect2, align := HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := silk(t, size, col)
	var f := l.get_theme_font(&"font", &"LabelPlaque")
	for s: int in [64, 48, 40, 32, 24, 16]:
		if s <= size:
			l.add_theme_font_size_override(&"font_size", s)
			if f.get_string_size(t.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, s).x <= r.size.x:
				break
	return _place(n, l, r, align, VERTICAL_ALIGNMENT_CENTER)


static func _body_text(n: Control, t: String, col: Color, r: Rect2) -> Label:
	return _place(n, text(t, col, r.size.x), r, HORIZONTAL_ALIGNMENT_LEFT, VERTICAL_ALIGNMENT_TOP)


static func _place(n: Control, l: Label, r: Rect2, align: HorizontalAlignment, v_align: VerticalAlignment) -> Label:
	CharBits.text_shadow(l, Color(Pal.INK, 0.0), 0)
	l.horizontal_alignment = align
	l.vertical_alignment = v_align
	n.add_child(l)
	l.position = r.position
	l.size = r.size
	return l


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
	return Pal.VOID if kind == "boon" else Pal.SCAB


## Nazwa cechy (16, zawijana) i dopisek (22) od `at` w dół; `mid_h` > 0 – razem wyśrodkowane w tej wysokości.
static func _mod_text(n: Control, m: Dictionary, at: Vector2, w: float, mid_h := 0.0) -> void:
	var col := UiBits.vbox(2)
	col.alignment = BoxContainer.ALIGNMENT_CENTER if mid_h > 0.0 else BoxContainer.ALIGNMENT_BEGIN
	var lbl := silk(str(m["lbl"]), 16, Pal.VOID)
	lbl.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	lbl.custom_minimum_size = Vector2(w, 0)
	CharBits.text_shadow(lbl, Color(Pal.INK, 0.0), 0)
	col.add_child(lbl)
	if str(m["sub"]) != "":
		var sub := text(str(m["sub"]), Pal.ASH_LIGHT, w)
		CharBits.text_shadow(sub, Color(Pal.INK, 0.0), 0)
		col.add_child(sub)
	n.add_child(col)
	col.position = at
	col.size = Vector2(w, mid_h)


# --- układ 1: moc i ładunki w linii, dwie kolumny ---

static func _columns(body: Control, c: Dictionary) -> void:
	var w := X_END - X
	var top := _row(body)
	_ink(top, body.tr("UI_CS_CLASS_POWER"), 24, Pal.SCAB, Rect2(X, 60, 260, 36))
	var num := _ink(top, _charges(c), 40, Pal.VOID, Rect2(X_END - 90, 58, 90, 40), HORIZONTAL_ALIGNMENT_RIGHT)
	var num_w := num.get_theme_font(&"font").get_string_size(num.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
	_ink(top, body.tr("UI_CS_CHARGES"), 24, Pal.SCAB, Rect2(X + 260, 60, w - 260 - num_w - 14, 36),
		HORIZONTAL_ALIGNMENT_RIGHT)
	var power := _row(body)
	_ink(power, _power_name(c), 40, Pal.VOID, Rect2(X, 114, w, 48))
	_body_text(power, _power_desc(c), Pal.VOID, Rect2(X, 168, w, LINE * 3))
	var mods := _row(body)
	var x := X
	for kind: String in ["boon", "bane"]:
		var cw := 240.0
		_ink(mods, body.tr("UI_CS_%sS" % kind.to_upper()), 16, Pal.BONE, Rect2(x, 264, cw, 26))
		var m := _mod(c, kind)
		if m.is_empty():
			_ink(mods, body.tr("UI_CS_NONE"), 24, Pal.ASH_LIGHT, Rect2(x, 304, cw, 48))
		elif str(m["val"]) == "":
			_body_text(mods, str(m["lbl"]), Pal.VOID, Rect2(x, 304, cw, LINE * 3))
		else:
			_ink(mods, str(m["val"]), 48, _mod_color(kind), Rect2(x, 300, cw, 52))
			_mod_text(mods, m, Vector2(x, 358), cw)
		x = 324.0
	_body_text(_row(body), _note(c), Pal.ASH_LIGHT, Rect2(X, 436, w, LINE * 4))


# --- układ 2: karta personalna ---

static func _personal(body: Control, c: Dictionary) -> void:
	const VX := 206.0
	var w := X_END - VX
	_rubric(body, "UI_CS_POSITION", 53, 53, func(n: Control) -> void:
		_ink(n, CharBits.tr_key(str(c.get("name_key", ""))), 24, Pal.VOID, Rect2(VX, 53, w, 53)))
	_rubric(body, "UI_CS_CLASS_POWER", 108, 48, func(n: Control) -> void:
		_ink(n, _power_name(c), 32, Pal.VOID, Rect2(VX, 110, w, 44))
		_body_text(n, _power_desc(c), Pal.VOID, Rect2(VX, 152, w, LINE * 4)))
	_rubric(body, "UI_CS_CHARGES", 268, 52, func(n: Control) -> void:
		_ink(n, _charges(c), 40, Pal.VOID, Rect2(VX, 268, w, 52)))
	var y := 322.0
	for kind: String in ["boon", "bane"]:
		_rubric(body, "UI_CS_%sS" % kind.to_upper(), y, 84, func(n: Control) -> void:
			_mod_line(n, _mod(c, kind), kind, Vector2(VX, y), Vector2(w, 84), 112))
		y += 86.0
	_rubric(body, "UI_CS_NOTES", 494, 48, func(n: Control) -> void:
		_body_text(n, _note(c), Pal.ASH_LIGHT, Rect2(VX, 500, w, LINE * 6)))


static func _rubric(body: Control, key: String, y: float, h: float, build: Callable) -> void:
	var n := _row(body)
	_ink(n, body.tr(key), 16, Pal.SCAB, Rect2(X, y, 126, h))
	build.call(n)


## Cecha w jednym wierszu: liczba 32 w polu `val_w`, obok nazwa z dopiskiem.
static func _mod_line(n: Control, m: Dictionary, kind: String, at: Vector2, size: Vector2, val_w: float) -> void:
	if m.is_empty():
		_ink(n, n.tr("UI_CS_NONE"), 24, Pal.ASH_LIGHT, Rect2(at, size))
		return
	if str(m["val"]) == "":
		_body_text(n, str(m["lbl"]), Pal.VOID, Rect2(at, size))
		return
	_ink(n, str(m["val"]), 32, _mod_color(kind), Rect2(at, Vector2(val_w, size.y)))
	_mod_text(n, m, at + Vector2(val_w + 12, 0), size.x - val_w - 12, size.y)


# --- układ 3: ładunki w ramce, cechy listą ---

static func _ledger(body: Control, c: Dictionary) -> void:
	var w := X_END - X
	var top := _row(body)
	_ink(top, body.tr("UI_CS_CLASS_POWER"), 16, Pal.SCAB, Rect2(X, 66, 370, 24))
	_ink(top, _power_name(c), 40, Pal.VOID, Rect2(X, 96, 374, 52))
	_ink(top, _charges(c), 64, Pal.VOID, Rect2(446, 58, 132, 70), HORIZONTAL_ALIGNMENT_CENTER)
	_ink(top, body.tr("UI_CS_CHARGES"), 16, Pal.SCAB, Rect2(446, 132, 132, 24), HORIZONTAL_ALIGNMENT_CENTER)
	_body_text(_row(body), _power_desc(c), Pal.VOID, Rect2(X + 12, 178, w - 12, LINE * 3))
	var y := 284.0
	for kind: String in ["boon", "bane"]:
		var n := _row(body)
		var mark := Control.new()
		mark.position = Vector2(X, y + 21)
		mark.mouse_filter = Control.MOUSE_FILTER_IGNORE
		mark.draw.connect(_draw_mark.bind(mark, kind == "boon"))
		n.add_child(mark)
		_mod_line(n, _mod(c, kind), kind, Vector2(X + 44, y), Vector2(w - 44, 68), 150)
		y += 74.0
	_body_text(_row(body), _note(c), Pal.ASH_LIGHT, Rect2(X, 438, w, LINE * 4))


## Znak ✓ / ✗ w kwadracie 28 px (siatka 4 px).
static func _draw_mark(n: Control, good: bool) -> void:
	n.draw_rect(Rect2(0, 0, 28, 28), Pal.VOID if good else Pal.SCAB)
	var dots: Array[Vector2i] = [Vector2i(1, 3), Vector2i(2, 4), Vector2i(3, 3), Vector2i(4, 2), Vector2i(5, 1)]
	if not good:
		dots = [Vector2i(1, 1), Vector2i(2, 2), Vector2i(3, 3), Vector2i(4, 4), Vector2i(5, 5), Vector2i(5, 1),
			Vector2i(4, 2), Vector2i(2, 4), Vector2i(1, 5)]
	for d in dots:
		n.draw_rect(Rect2(d.x * 4, d.y * 4, 4, 4), Pal.BONE)
