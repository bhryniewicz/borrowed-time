# Arkusz statystyk Dziennika: papier firmy z tytułem na pasku i ranking – ikona, nazwa, liczba, pasek względem
# najlepszego (jego pasek jest krwisty). Wiersze ścieśniają się, gdy jest ich dużo. Tylko rysuje podane dane.
extends Control

const SIZE := Vector2(600, 716)  # = gen_journal.py SHEET
const BAND := Rect2(34, 22, 546, 28)
const BAND_PX := 19
const X0 := 40.0
const X1 := 570.0
const TOP := 74.0
const END := 676.0
const ROW_H := 82.0  # najwyższy wiersz
const ICON := 64.0
const GAP := 14.0
const NAME_PX := 22
const NUM_PX := 26
const MIN_PX := 13
const BAR_H := 14.0
const DIM := 0.12  # przygaszenie papieru
const SHADOW := Vector2(6, 8)

var paper := &"journal_sheet_1"
var title_key := ""
var empty_key := ""
## [{name, icon, value, text}] – `value` ustala pasek (0 – bez paska), `text` stoi z prawej
var rows: Array[Dictionary] = []


func _init(p_paper: StringName, p_title: String, p_empty: String) -> void:
	paper = p_paper
	title_key = p_title
	empty_key = p_empty
	size = SIZE
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.apply_filter(self, paper)


func show_rows(p_rows: Array[Dictionary]) -> void:
	if p_rows != rows:
		rows = p_rows
		queue_redraw()


func row_height() -> float:
	return minf(ROW_H, floorf((END - TOP) / maxi(1, rows.size())))


func _draw() -> void:
	var tex := UiAssets.texture(paper)
	draw_texture_rect(tex, Rect2(SHADOW, SIZE), false, Color(Pal.VOID_DEEP, 0.6))
	draw_texture_rect(tex, Rect2(Vector2.ZERO, SIZE), false, LevelPaper.shade(DIM))
	var base := BAND.get_center().y + BAND_PX * 0.35
	draw_string(DocFont.BOLD, Vector2(X0 + 2, base), tr(title_key).to_upper(), HORIZONTAL_ALIGNMENT_LEFT, -1, BAND_PX,
		Pal.BONE)
	draw_string(DocFont.REGULAR, Vector2(X0, base), tr("UI_JOURNAL_DAMAGE").to_upper(), HORIZONTAL_ALIGNMENT_RIGHT,
		X1 - X0, BAND_PX - 2, Pal.BONE)
	if rows.is_empty():
		draw_string(DocFont.REGULAR, Vector2(X0, TOP + 60), tr(empty_key), HORIZONTAL_ALIGNMENT_CENTER, X1 - X0, NAME_PX,
			Pal.SCAB_DARK)
	var best := 0
	for r in rows:
		best = maxi(best, int(r["value"]))
	for i in rows.size():
		_row(rows[i], TOP + i * row_height(), row_height(), float(rows[i]["value"]) / best if best > 0 else 0.0)


func _row(r: Dictionary, y: float, h: float, part: float) -> void:
	var k := h / ROW_H
	var icon := roundf(ICON * k)
	_icon(StringName(str(r["icon"])), Rect2(X0, y + roundf((h - icon) * 0.5), icon, icon))
	var x := X0 + icon + GAP
	var bar_h := maxf(6.0, roundf(BAR_H * k))
	var bar := Rect2(x, y + roundf(h * 0.60), X1 - x, bar_h)
	var num := maxi(MIN_PX + 2, roundi(NUM_PX * k))
	var base := bar.position.y - roundf(8.0 * k)
	draw_string(DocFont.BOLD, Vector2(x, base), str(r["text"]), HORIZONTAL_ALIGNMENT_RIGHT, X1 - x, num,
		Pal.VOID_2)
	var room := X1 - x - DocFont.BOLD.get_string_size(str(r["text"]), HORIZONTAL_ALIGNMENT_LEFT, -1, num).x - GAP
	var px := maxi(MIN_PX, roundi(NAME_PX * k))
	while px > MIN_PX and DocFont.REGULAR.get_string_size(str(r["name"]), HORIZONTAL_ALIGNMENT_LEFT, -1, px).x > room:
		px -= 1
	draw_string(DocFont.REGULAR, Vector2(x, base), str(r["name"]), HORIZONTAL_ALIGNMENT_LEFT, room, px,
		Pal.VOID_2)
	if int(r["value"]) <= 0:
		return
	draw_rect(bar, Pal.INK)
	draw_rect(bar.grow(-2.0), Pal.FLESH_DARK)
	var fill := bar.grow(-2.0)
	fill.size.x = roundf(fill.size.x * part)
	draw_rect(fill, Pal.BLOOD if part >= 1.0 else Pal.SCAB_DARK)


## Ikona wpisana w pole bez rozciągania.
func _icon(id: StringName, box: Rect2) -> void:
	if not UiAssets.has(id):
		return
	var tex := UiAssets.texture(id)
	var s := tex.get_size()
	s *= minf(box.size.x / s.x, box.size.y / s.y)
	draw_texture_rect(tex, Rect2((box.get_center() - s * 0.5).round(), s.round()), false)
