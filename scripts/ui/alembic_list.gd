# AlembicList – druk UNDEVIL INC. (WorkForm `list`, papirus C) w prawym górnym rogu ekranu Alembiku: CO WYJDZIE –
# wyniki z szansą w % (F9) i liczbą posiadanych kryształów, niżej KOGO WŁOŻYĆ – czekający Ocaleni (rodzaj, gdzie
# czeka); klik wiersza = wybór, komu z nich posłużą przyciski WŁÓŻ. Szanse dotyczą wybranego (rzadcy mają inne).
class_name AlembicList
extends WorkForm

signal picked(key: String)

const MAX_CANDS := 4
const COL_HAVE := 74.0  # prawe kolumny (px od prawej krawędzi tekstu)
const NOBODY_ROWS := 2


func _init() -> void:
	super(&"list")
	name = "AlembicList"


## `table` {wynik: %}, `owned` {kryształ: ile}, `cands` – kandydaci ekranu ({key, name, where_text, enabled}).
func fill(table: Dictionary, owned: Dictionary, cands: Array, selected: String, brews: String, busy: String) -> void:
	for c in body().get_children():
		if c != _paper:
			c.queue_free()
	var results := table.keys().filter(func(k: Variant) -> bool: return roundi(float(table[k])) > 0)
	var shown := mini(cands.size(), MAX_CANDS)
	rows = 1 + results.size() + 1 + (shown if shown > 0 else NOBODY_ROWS) + (1 if cands.size() > shown else 0)
	set_head(busy, brews, "", tr("UI_ALEMBIC_TAB_OUT"))
	_right(text(tr("UI_ALEMBIC_TAB_HAVE"), &"LabelLabel", Pal.FLESH_DARK, _cell(0, text_w() - COL_HAVE)))
	_right(text("%", &"LabelLabel", Pal.FLESH_DARK, _cell(0, text_w())))
	var r := 1
	for k: Variant in results:
		_result_row(r, str(k), roundi(float(table[k])), owned)
		r += 1
	var who := text(tr("UI_ALEMBIC_TAB_WHO"), &"LabelLabel", Pal.SCAB, _cell(r, text_w()))
	who.name = "Who"
	_right(text(str(cands.size()), &"LabelLabel", Pal.SCAB, _cell(r, text_w())))
	r += 1
	if cands.is_empty():
		var l := text(tr("UI_ALEMBIC_TAB_NOBODY"), &"LabelBody", Pal.SCAB_DEEP, _cell(r, text_w()))
		l.clip_text = false
		l.vertical_alignment = VERTICAL_ALIGNMENT_TOP
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		return
	for i in shown:
		_cand_row(r + i, i, cands[i], str(cands[i]["key"]) == selected)
	if cands.size() > shown:
		text(tr("UI_ALEMBIC_TAB_MORE_FMT").format({"n": cands.size() - shown}), &"LabelLabel", Pal.FLESH_DARK,
			_cell(r + shown, text_w()))


func _cell(row: int, w: float) -> Rect2:
	return Rect2(TEXT_X, row_y(row), w, ROW)


func _result_row(r: int, res: String, pct: int, owned: Dictionary) -> void:
	var ic := UiAssets.boxed(AlembicTabScreen.result_icon(res), Vector2(24, 24))
	ic.position = Vector2(TEXT_X, row_y(r) + 1)
	body().add_child(ic)
	var c := _cell(r, text_w() - 32)
	c.position.x += 32
	text(SurvivorBits.result_text(res), &"LabelLabel", Pal.VOID, c)
	if owned.has(res) or owned.has(StringName(res)):
		_right(text("×%d" % int(owned.get(res, owned.get(StringName(res), 0))), &"LabelLabel", Pal.SCAB_DARK,
			_cell(r, text_w() - COL_HAVE)))
	_right(text("%d%%" % pct, &"LabelLabel", Pal.SCAB, _cell(r, text_w())))


func _cand_row(r: int, i: int, c: Dictionary, on: bool) -> void:
	var b := Button.new()
	b.name = "Cand_%d" % i
	b.focus_mode = Control.FOCUS_NONE
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	for s: StringName in [&"normal", &"hover", &"pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = Pal.SCAB if on else (Color(Pal.SCAB, 0.0) if s == &"normal" else Color(Pal.SCAB, 0.25))
		sb.anti_aliasing = false
		b.add_theme_stylebox_override(s, sb)
	b.position = Vector2(TEXT_X - 6, row_y(r) + 1)
	b.size = Vector2(text_w() + 12, ROW - 4)
	b.pressed.connect(func() -> void: picked.emit(str(c["key"])))
	body().add_child(b)
	text(str(c["name"]), &"LabelLabel", Pal.BONE if on else Pal.VOID, _cell(r, text_w()))
	_right(text(str(c["where_text"]), &"LabelLabel", Pal.BONE_SHADE if on else Pal.FLESH_DARK, _cell(r, text_w())))
