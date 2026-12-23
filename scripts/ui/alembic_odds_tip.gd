# AlembicOddsTip – „szanse na życzenie”: mały dymek nad wskazanym naczyniem Alembiku (symbol i % w jednym rzędzie).
# Magazyn zastąpił druk szans w rogu, a zasada „szanse decyzji zawsze widoczne liczbami” wciąż obowiązuje – liczby są
# o jedno wskazanie dalej. Wyłącznik: AlembicTabScreen.ODDS_ON_HOVER. Tabela ze snapshotu, nic nie liczy.
class_name AlembicOddsTip
extends Control

const COL := 78.0
const H := 84.0
const PAD := 12.0
const ICON := 36.0
const G := 3.0


func _init() -> void:
	name = "OddsTip"
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## `table` – {wynik: %}; wyniki z 0% pominięte.
func fill(table: Dictionary) -> void:
	UiBits.clear(self)
	var x := PAD
	for k: Variant in table:
		var pct := roundi(float(table[k]))
		if pct <= 0:
			continue
		var ic := UiAssets.boxed(AlembicTabScreen.result_icon(str(k)), Vector2(ICON, ICON))
		ic.position = Vector2(x + (COL - ICON) * 0.5, PAD)
		add_child(ic)
		var l := UiBits.label("%d%%" % pct, &"LabelTitle", Pal.BONE)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(x, PAD + ICON + 2.0)
		l.size = Vector2(COL, 28)
		add_child(l)
		x += COL
	size = Vector2(x + PAD, H)
	queue_redraw()


func _draw() -> void:
	var r := Rect2(Vector2.ZERO, size)
	draw_rect(r, Pal.VOID)
	draw_rect(r.grow(-G), Pal.PANEL)
	draw_rect(r.grow(-G * 2.0), Pal.VOID_DEEP)
	for i in 3:  # ogonek schodkami w stronę naczynia
		var w := G * float(9 - i * 4)
		draw_rect(Rect2(roundf((size.x - w) * 0.5), size.y - G + G * i, w, G), Pal.PANEL if i < 2 else Pal.VOID)
