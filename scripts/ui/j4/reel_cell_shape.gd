# ReelCellShape – kształt kamiennego pola automatu (decyzja autora 23.12.2026: podświetlenia „dokładnie do kamienia,
# a nie prostokątne”). Maski czytane z grafiki ramy (art/v3/gen_reel_cell_masks.py): lico, światło na licu, żar
# w szczelinie wokół kamienia, sama krawędź – ze ściętymi rogami i wyszczerbieniami, co do piksela, 1:1.
# Tylko rysowanie w układzie panelu (jak ReelGrid.cell_rect); barwę i siłę podaje wołający (Pal.*).
class_name ReelCellShape
extends RefCounted

enum Part { FILL, GLOW, HALO, EDGE }  # wiersze arkusza

const CELLS: StringName = &"reel_cells"  # 9 pól zwykłej ramy
const BONUS: StringName = &"reel_cells_bonus"  # 3 wysokie bębny ramy bonusowej


## Jedna część maski pola `i` w barwie `col`.
static func draw(ci: CanvasItem, i: int, part: Part, col: Color, sheet := CELLS) -> void:
	var e := UiAssets.entry(sheet)
	var origins: Array = e.get("origins", [])
	if col.a <= 0.0 or i < 0 or i >= origins.size():
		return
	var cs: Array = e["cell_size"]
	var sz := Vector2(float(cs[0]), float(cs[1]))
	var at: Array = origins[i]
	ci.draw_texture_rect_region(UiAssets.texture(sheet), Rect2(Vector2(float(at[0]), float(at[1])), sz),
		Rect2(Vector2(i, part) * sz, sz), col)


## Światło po krawędzi kamienia (warstwa addytywna): żar w szczelinie i na brzegu lica.
static func light(ci: CanvasItem, i: int, col: Color, sheet := CELLS) -> void:
	draw(ci, i, Part.HALO, col, sheet)
	draw(ci, i, Part.GLOW, col, sheet)


## Światło po krawędziach pól kolumny `c`.
static func light_column(ci: CanvasItem, c: int, col: Color) -> void:
	for row in ReelGrid.ROWS:
		light(ci, row * ReelGrid.COLS + c, col)


## Obwódka pola (UI): krawędź kamienia; `double` – dodatkowo cień barwy na licu.
static func frame(ci: CanvasItem, i: int, col: Color, double := false, sheet := CELLS) -> void:
	if double:
		draw(ci, i, Part.GLOW, Pal.SCAB, sheet)
	draw(ci, i, Part.EDGE, col, sheet)
