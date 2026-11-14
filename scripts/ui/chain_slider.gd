# ChainSlider – suwak Ustawień jako łańcuch z ciężarkiem (Z17, D211). Działa jak HSlider (przeciąganie, klawiatura,
# `value_changed`), a rysuje się sam: poziomy łańcuch z ogniw (płaskie ogniwo 26×18 z otworem, ogniwo bokiem – belka
# 8 px), napięty i jasny po lewej od ciężarka (`ash-light` / blik `bone-shade`), luźny i ciemny po prawej (`panel`);
# na wartości wisi żelazny ciężarek (trapez schodkami: `panel`, blik `ash-light`, dół `void-2`, krawędź `ink`).
# Najechanie / fokus: krawędź ciężarka `bone`. Wyłączony: wszystko `void-2`/`panel`. Tylko Pal, bez AA.
class_name ChainSlider
extends HSlider

const LINK := 26
const CHAIN_Y := 16
const WEIGHT := Vector2(44, 33)
const HOOK := 10

var _hover := false


func _init() -> void:
	focus_mode = Control.FOCUS_ALL
	custom_minimum_size = Vector2(380, 72)
	var empty := StyleBoxEmpty.new()
	for st: StringName in [&"slider", &"grabber_area", &"grabber_area_highlight", &"focus"]:
		add_theme_stylebox_override(st, empty)
	# niewidoczny uchwyt o szerokości ciężarka – HSlider liczy z niego pozycję wartości
	var img := Image.create(int(WEIGHT.x), int(WEIGHT.y), false, Image.FORMAT_RGBA8)
	var tex := ImageTexture.create_from_image(img)
	for ic: StringName in [&"grabber", &"grabber_highlight", &"grabber_disabled"]:
		add_theme_icon_override(ic, tex)
	mouse_entered.connect(func() -> void:
		_hover = true
		queue_redraw())
	mouse_exited.connect(func() -> void:
		_hover = false
		queue_redraw())
	value_changed.connect(func(_v: float) -> void: queue_redraw())
	focus_entered.connect(queue_redraw)
	focus_exited.connect(queue_redraw)


func _ratio() -> float:
	return 0.0 if max_value <= min_value else clampf((value - min_value) / (max_value - min_value), 0.0, 1.0)


func _draw() -> void:
	var off := not editable
	var gx := roundf(WEIGHT.x * 0.5 + _ratio() * (size.x - WEIGHT.x))
	var x := 0.0
	var i := 0
	while x < size.x:
		var taut := x + LINK * 0.5 < gx
		var col := Pal.PANEL if off or not taut else Pal.ASH_LIGHT
		var hi := Pal.ASH_LIGHT if off or not taut else Pal.BONE_SHADE
		var sag := 0.0 if taut else 2.0  # luźny łańcuch za ciężarkiem lekko opada
		var lw := minf(LINK, size.x - x)
		if i % 2 == 0:
			# ogniwo płasko: obwódka `ink`, metal, otwór `ink`, blik u góry
			var r := Rect2(x, CHAIN_Y - 9 + sag, lw, 18)
			draw_rect(r, Pal.INK)
			draw_rect(r.grow(-2), col)
			draw_rect(Rect2(r.position + Vector2(2, 2), Vector2(maxf(0.0, lw - 4), 2)), hi)
			if lw > 14:
				draw_rect(Rect2(r.position + Vector2(7, 7), Vector2(lw - 14, 4)), Pal.INK)
		else:
			# ogniwo bokiem: belka przez otwory sąsiadów
			var b := Rect2(x - 6, CHAIN_Y - 4 + sag, lw + 12, 8)
			draw_rect(b, Pal.INK)
			draw_rect(Rect2(b.position + Vector2(2, 2), Vector2(b.size.x - 4, 4)), col)
			draw_rect(Rect2(b.position + Vector2(2, 2), Vector2(b.size.x - 4, 2)), hi)
		x += LINK
		i += 1
	# hak i ciężarek
	var lit := (_hover or has_focus()) and not off
	var top := CHAIN_Y + 6
	draw_rect(Rect2(gx - 4, top, 8, HOOK), Pal.INK)
	draw_rect(Rect2(gx - 2, top, 4, HOOK), Pal.PANEL if off else Pal.ASH_LIGHT)
	var wy := top + HOOK
	var edge := Pal.BONE if lit else Pal.INK
	var face := Pal.VOID_2 if off else Pal.PANEL
	# trapez schodkami: górna krawędź węższa o 2 × 6 px
	var steps := 3
	var row_h := WEIGHT.y / steps
	for s in steps:
		var inset := (steps - 1 - s) * 6.0
		var rr := Rect2(gx - WEIGHT.x * 0.5 + inset, wy + s * row_h, WEIGHT.x - inset * 2.0, row_h)
		draw_rect(rr.grow(2), edge)
	for s in steps:
		var inset2 := (steps - 1 - s) * 6.0
		var rf := Rect2(gx - WEIGHT.x * 0.5 + inset2, wy + s * row_h, WEIGHT.x - inset2 * 2.0, row_h)
		draw_rect(rf, face)
	if not off:
		draw_rect(Rect2(gx - WEIGHT.x * 0.5 + 12, wy, WEIGHT.x - 24, 3), Pal.BONE_SHADE if lit else Pal.ASH_LIGHT)
		draw_rect(Rect2(gx - WEIGHT.x * 0.5 + 6, wy + 11, 3, 11), Pal.ASH_LIGHT)
		draw_rect(Rect2(gx - WEIGHT.x * 0.5, wy + WEIGHT.y - 5, WEIGHT.x, 5), Pal.VOID_2)
		draw_rect(Rect2(gx - 6, wy + 15, 12, 3), Pal.VOID_2)  # nacięcie odważnika
