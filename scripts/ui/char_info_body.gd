# CharInfoBody – treść tabliczki cech na wyborze postaci: kim jest, plus / minus liczbami, MOC KLASY z liczbą ładunków
# (bez kratek i bez Maszyny startowej – decyzja autora 22.12.2026). Hierarchia (`layout`):
#   1 – kolumna: opis → plus i minus (liczba 48 + nazwa 24) → moc (nazwa 32, opis 22, ładunki 24);
#   2 – moc pierwsza (nazwa 40), pod nią plus i minus obok siebie (liczba 48 nad nazwą 16).
# Etykiety sekcji zawsze małe (16, `flesh`), opisy 22. Tylko formatowanie snapshotu – nic nie liczy.
class_name CharInfoBody
extends RefCounted

const VAL_SIZES: Array[int] = [48, 32, 24]
const VAL_W := 176
const COL_GAP := 24

static var layout := 1


static func fill(body: VBoxContainer, c: Dictionary, w: int) -> void:
	var style := str(c.get("style_key", ""))
	if style != "":
		body.add_child(silk(body.tr(style), 16, Pal.FLESH))
		body.add_child(_gap(6))
	var key := "CHAR_%s_DESC" % str(c.get("id", "")).to_upper()
	body.add_child(text(body.tr(key if _has_key(key) else str(c.get("motto_key", ""))), Pal.BONE_SHADE, w))
	_rule(body)
	if layout == 2:
		_power(body, c, w, 40)
		_rule(body)
		_mods_columns(body, c, w)
	else:
		_mods_rows(body, c, w)
		_rule(body)
		_power(body, c, w, 32)


static func silk(t: String, size: int, col: Color, shadow := false) -> Label:
	var l := UiBits.label(t, &"LabelPlaque", col)
	l.add_theme_font_size_override(&"font_size", size)
	l.uppercase = true
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	if shadow:
		CharBits.text_shadow(l, Pal.INK, 3)
	return l


static func text(t: String, col: Color, w: int) -> Label:
	var l := UiBits.label(t, &"LabelBody", col)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
	l.custom_minimum_size = Vector2(w, 0)
	return l


static func _has_key(key: String) -> bool:
	return TranslationServer.translate(key) != key


static func _gap(h: int) -> Control:
	var g := Control.new()
	g.custom_minimum_size = Vector2(0, h)
	g.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return g


## Kreska między sekcjami: 2 px `panel` z odstępem 16.
static func _rule(body: VBoxContainer) -> void:
	body.add_child(_gap(16))
	var r := ColorRect.new()
	r.color = Pal.PANEL
	r.custom_minimum_size = Vector2(0, 2)
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	body.add_child(r)
	body.add_child(_gap(14))


## Plusy i minusy: [{boon, val, lbl, sub}]; brak skrótu – `val` puste, `lbl` = pełne zdanie z danych postaci.
static func _mods(c: Dictionary) -> Array:
	var out: Array = []
	for kind: String in ["boon", "bane"]:
		if (c.get(kind, []) as Array).is_empty():
			continue
		var kargs: Dictionary = c.get(kind + "_args", {})
		var pre := "UI_CS_%s_%s" % [str(c.get("id", "")).to_upper(), kind.to_upper()]
		var short := _has_key(pre + "_VAL")
		out.append({"boon": kind == "boon",
			"val": CharBits.tr_key(pre + "_VAL", kargs) if short else "",
			"lbl": CharBits.tr_key(pre + "_LBL" if short else str(c.get(kind + "_key", "")), kargs),
			"sub": CharBits.tr_key(pre + "_SUB", kargs) if short and _has_key(pre + "_SUB") else ""})
	return out


## Liczba największym rozmiarem z VAL_SIZES mieszczącym się w `w`.
static func _value(t: String, w: int) -> Label:
	var l := silk(t, VAL_SIZES[0], Pal.BONE, true)
	l.custom_minimum_size = Vector2(w, 0)
	var f := l.get_theme_font(&"font", &"LabelPlaque")
	for s in VAL_SIZES:
		l.add_theme_font_size_override(&"font_size", s)
		if f.get_string_size(t, HORIZONTAL_ALIGNMENT_LEFT, -1, s).x <= w:
			break
	return l


static func _stripe(boon: bool) -> ColorRect:
	var s := ColorRect.new()
	s.color = Pal.BONE_SHADE if boon else Pal.BLOOD
	s.custom_minimum_size = Vector2(5, 0)
	s.size_flags_vertical = Control.SIZE_FILL
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


static func _no_mods(body: VBoxContainer) -> void:
	body.add_child(silk(body.tr("UI_CS_NO_MODS"), 16, Pal.FLESH))


static func _mods_rows(body: VBoxContainer, c: Dictionary, w: int) -> void:
	var mods := _mods(c)
	if mods.is_empty():
		_no_mods(body)
	for i in mods.size():
		var m: Dictionary = mods[i]
		if i > 0:
			body.add_child(_gap(14))
		var row := UiBits.hbox(15)
		row.alignment = BoxContainer.ALIGNMENT_BEGIN
		row.add_child(_stripe(bool(m["boon"])))
		var rest := w - 20
		if str(m["val"]) != "":
			var v := _value(str(m["val"]), VAL_W)
			v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
			row.add_child(v)
			rest -= VAL_W + 15
			row.add_child(_label_col(m, rest, 24))
		else:
			row.add_child(text(str(m["lbl"]), Pal.BONE_SHADE, rest))
		body.add_child(row)


static func _label_col(m: Dictionary, w: int, size: int) -> Control:
	var col := UiBits.vbox(2)
	col.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var l := silk(str(m["lbl"]), size, Pal.BONE_SHADE)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(w, 0)
	col.add_child(l)
	if str(m["sub"]) != "":
		col.add_child(text(str(m["sub"]), Pal.FLESH, w))
	return col


static func _mods_columns(body: VBoxContainer, c: Dictionary, w: int) -> void:
	var mods := _mods(c)
	if mods.is_empty():
		_no_mods(body)
		return
	var row := UiBits.hbox(COL_GAP)
	row.alignment = BoxContainer.ALIGNMENT_BEGIN
	var cw := floori((w - COL_GAP * (mods.size() - 1.0)) / mods.size())
	for m: Dictionary in mods:
		var cell := UiBits.hbox(13)
		cell.alignment = BoxContainer.ALIGNMENT_BEGIN
		cell.add_child(_stripe(bool(m["boon"])))
		var col := UiBits.vbox(4)
		if str(m["val"]) != "":
			col.add_child(_value(str(m["val"]), cw - 18))
			col.add_child(_label_col(m, cw - 18, 16))
		else:
			col.add_child(text(str(m["lbl"]), Pal.BONE_SHADE, cw - 18))
		cell.add_child(col)
		row.add_child(cell)
	body.add_child(row)


static func _power(body: VBoxContainer, c: Dictionary, w: int, name_size: int) -> void:
	var cp: Dictionary = c.get("class_power", {})
	if cp.is_empty():
		return
	var k := "UI_CREST_%s" % str(c.get("id", "")).to_upper()
	body.add_child(silk(body.tr("UI_CS_CLASS_POWER"), 16, Pal.FLESH))
	body.add_child(_gap(10))
	body.add_child(silk(body.tr(k + "_NAME"), name_size, Pal.BONE, true))
	body.add_child(_gap(6))
	body.add_child(text(body.tr(k + "_DESC").format({"p": roundi(float(cp.get("chance", 0.0)) * 100.0),
		"mult": DB.whole_num(float(cp.get("mult", 2.0)))}), Pal.BONE_SHADE, w))
	body.add_child(_gap(10))
	body.add_child(silk(body.tr("UI_CS_CHARGES_FMT").format({"n": int(cp.get("max", 0))}), 24, Pal.BONE))
