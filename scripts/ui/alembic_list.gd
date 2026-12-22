# AlembicList – druk szans Alembiku na całą szerokość pola, pod sztandarem (autor 22.12.2026): papier o wyrwanych
# brzegach jak druki poziomów (`form_odds`, gen: art/v3/gen_alembic_still.py), bordowy pasek z firmą i symbolem druku,
# tytuł i w jednym rzędzie wszystkie wyniki – ikona, % i nazwa (F9). Pismo: krój dokumentów (DocFont).
# Tabela ze snapshotu (`alembic.tables`), nic nie liczy.
class_name AlembicList
extends Control

const SIZE := Vector2(1354, 156)
const X := 36.0
const W := 1286.0
const BAND_Y := 23.0
const BODY := Rect2(36, 58, 1290, 78)  # pole pod paskiem
const TITLE_W := 236.0
const TITLE_PX := 28
const ICON := 56.0
const ICON_GAP := 12.0
const PCT_PX := 38
const NAME_PX := 22
const NAME_MIN_PX := 16
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6

var _cells: Control


func _init() -> void:
	name = "AlembicList"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SIZE
	var paper := UiAssets.texture(&"form_odds", Vector2i(SIZE))
	var shadow := LevelPaper.art(paper, Rect2(SHADOW, SIZE))
	shadow.modulate = Color(Pal.VOID, SHADOW_A)
	add_child(shadow)
	add_child(LevelPaper.art(paper, Rect2(Vector2.ZERO, SIZE)))
	_cells = Control.new()
	_cells.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_cells)


## `table` – {wynik: %}; wyniki z 0% pominięte.
func fill(table: Dictionary) -> void:
	for c in _cells.get_children():
		c.queue_free()
	_head(tr("UI_FORM_COMPANY"), HORIZONTAL_ALIGNMENT_LEFT)
	_head(tr("UI_FORM_NO_ALEMBIC"), HORIZONTAL_ALIGNMENT_RIGHT)
	var title := _put(tr("UI_ALEMBIC_ODDS_TITLE"), TITLE_PX, true, Pal.INK, Rect2(BODY.position, Vector2(TITLE_W, BODY.size.y)))
	title.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	title.add_theme_constant_override(&"line_spacing", -2)
	var results := table.keys().filter(func(k: Variant) -> bool: return roundi(float(table[k])) > 0)
	if results.is_empty():
		return
	var step := (BODY.size.x - TITLE_W) / float(results.size())
	for i in results.size():
		_cell(str(results[i]), roundi(float(table[results[i]])), BODY.position.x + TITLE_W + step * i, step)


func _cell(res: String, pct: int, x: float, w: float) -> void:
	x = roundf(x)
	_cells.add_child(LevelPaper.rect(Rect2(x, BODY.position.y + 6, 2, BODY.size.y - 14), Color(Pal.SCAB, 0.45)))
	var ic := UiAssets.boxed(AlembicTabScreen.result_icon(res), Vector2(ICON, ICON))
	ic.position = Vector2(x + 16, BODY.position.y + roundf((BODY.size.y - ICON) * 0.5))
	_cells.add_child(ic)
	var tx := x + 16 + ICON + ICON_GAP
	var tw := w - (tx - x) - 4.0
	_put("%d%%" % pct, PCT_PX, true, Pal.SCAB, Rect2(tx, BODY.position.y + 7, tw, 42))
	_put(SurvivorBits.result_text(res), NAME_PX, false, Pal.INK, Rect2(tx, BODY.position.y + 47, tw, 28))


func _head(text: String, align: HorizontalAlignment) -> void:
	var l := LevelPaper.ink(text, 16, Pal.BONE, Rect2(X, BAND_Y, W, 24), align)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cells.add_child(l)


## Napis krojem dokumentów, wyśrodkowany w pionie; za długi jest zmniejszany do pola.
func _put(text: String, px: int, bold: bool, col: Color, r: Rect2) -> Label:
	var l := LevelPaper.ink(text, px, col, r)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var f := DocFont.apply(l, px, bold)
	if px == NAME_PX:
		while px > NAME_MIN_PX and f.get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r.size.x:
			px -= 1
		l.add_theme_font_size_override(&"font_size", px)
	_cells.add_child(l)
	return l
