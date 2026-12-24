# AlembicList – mały druk szans Alembiku w prawym górnym rogu pola (autor 22.12.2026: „w rogu, jedno pod drugim”):
# papier o wyrwanych brzegach jak druki poziomów (`form_recipe`, gen: art/v3/gen_alembic_still.py), bordowy pasek
# z firmą i symbolem druku, tytuł, pod nim wyniki jeden pod drugim – ikona, % i nazwa (F9). Pismo i stopnie jak na druku
# poziomu (LevelOrderForm.TYPE). Tabela ze snapshotu (`alembic.tables`), nic nie liczy.
# NIEUŻYWANY od 24.12.2026 – autor nie chce szans w Alembiku.
class_name AlembicList
extends Control

const SIZE := Vector2(376, 384)
const X := 28.0
const W := 318.0  # pasek nagłówka
const LINE_W := 306.0
const BAND_Y := 23.0
const TITLE := Rect2(28, 62, 306, 58)
const TITLE_PX := 50  # = LevelOrderForm.TYPE.title
const LIST := Rect2(28, 130, 306, 200)
const ROW := 40.0  # przy większej liczbie wyników wiersze się zagęszczają
const ICON := 32.0
const PCT_X := 40.0
const PCT_W := 74.0
const NAME_X := 120.0
const PCT_PX := 32
const NAME_PX := 23  # = LevelOrderForm.TYPE.text
const MIN_PX := 16
const SHADOW := Vector2(8, 10)
const SHADOW_A := 0.6

var _cells: Control


func _init() -> void:
	name = "AlembicList"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	size = SIZE
	var paper := UiAssets.texture(&"form_recipe", Vector2i(SIZE))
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
	_put(tr("UI_ALEMBIC_ODDS_TITLE"), TITLE_PX, Pal.INK, TITLE)
	var results := table.keys().filter(func(k: Variant) -> bool: return roundi(float(table[k])) > 0)
	var step := minf(ROW, LIST.size.y / maxf(1.0, results.size()))
	for i in results.size():
		var res := str(results[i])
		var y := roundf(LIST.position.y + step * i)
		_cells.add_child(LevelPaper.rect(Rect2(X, y, LINE_W, 1), Color(Pal.SCAB, 0.45)))
		var ic := UiAssets.boxed(AlembicTabScreen.result_icon(res), Vector2(ICON, ICON))
		ic.position = Vector2(X, y + roundf((step - ICON) * 0.5))
		_cells.add_child(ic)
		_put("%d%%" % roundi(float(table[results[i]])), PCT_PX, Pal.SCAB, Rect2(X + PCT_X, y + 3, PCT_W, step))
		_put(SurvivorBits.result_text(res), NAME_PX, Pal.INK, Rect2(X + NAME_X, y + 2, LINE_W - NAME_X, step))


func _head(text: String, align: HorizontalAlignment) -> void:
	var l := LevelPaper.ink(text, 16, Pal.BONE, Rect2(X, BAND_Y, W, 24), align)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_cells.add_child(l)


## Napis krojem dokumentów, wyśrodkowany w pionie; za długi jest zmniejszany do pola.
func _put(text: String, px: int, col: Color, r: Rect2) -> void:
	var l := LevelPaper.ink(text, px, col, r)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	var f := DocFont.apply(l, px)
	while px > MIN_PX and f.get_string_size(text.to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > r.size.x:
		px -= 1
	l.add_theme_font_size_override(&"font_size", px)
	l.size = r.size
	_cells.add_child(l)
