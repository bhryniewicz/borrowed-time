# StaffFileVeil – utajniona pozycja w AKTACH PRACOWNIKA (wybór autora 22.12.2026): „?” w miejscu ikony, a zamiast nazwy
# i opisu pusta rama pieczęci z gwiazdkami i wpisem BRAK UPRAWNIEŃ w środku (DocFont, bordowy). Gdy pod spodem stoi
# lista wymagań (`noted`) – niższa rama u góry wiersza. Odsłonięcie: rama ściera się od lewej, a potem wiersz
# wpisuje się na maszynie (StaffFileRow). Tylko wygląd: cenę i warunek wiersz pokazuje zawsze.
# `gone` 0 – zasłonięte, 1 – odsłonięte.
class_name StaffFileVeil
extends Control

const FEATHER := 160.0  # szerokość ścieranej krawędzi
const STRIP := 8.0  # krok ścierania
const TOP_LOW := 4.0  # niższa rama od góry wiersza
const PX := 32
const PX_LOW := 28
const ASK_PX := 72
const SIT := 0.1  # litery kroju siedzą wysoko nad środkiem pola – część rozmiaru

var gone := 0.0:
	set(v):
		gone = v
		visible = v < 1.0
		queue_redraw()
var noted := false  # pod spodem stoi uwaga z listą wymagań – mniej miejsca
var _text_x := 0.0
var _text_w := 0.0
var _tw: Tween


func _init(text_x: float, text_w: float) -> void:
	name = "Veil"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_text_x = text_x
	_text_w = text_w


func cover() -> void:
	_kill()
	gone = 0.0


func open(delay: float, time: float) -> void:
	_kill()
	_tw = create_tween()
	_tw.tween_interval(maxf(delay, 0.001))
	_tw.tween_property(self, "gone", 1.0, time)


func clear() -> void:
	_kill()
	gone = 1.0


func moving() -> bool:
	return _tw != null and _tw.is_running()


func _kill() -> void:
	if _tw != null and _tw.is_valid():
		_tw.kill()


func _draw() -> void:
	var id := &"staff_file_veil_low" if noted else &"staff_file_veil"
	var h := UiAssets.frame_size(id, Vector2i(1476, 184)).y * UiAssets.display_scale(id)
	var r := Rect2(_text_x, TOP_LOW if noted else roundf((size.y - h) * 0.5), _text_w, h)
	_frame(UiAssets.texture(id), r)
	var ink := Color(Pal.SCAB, clampf(1.0 - gone * 2.0, 0.0, 1.0))
	_put(tr("UI_FILE_VEIL").to_upper(), PX_LOW if noted else PX, r, ink)
	_put("?", ASK_PX, Rect2(StaffFileRow.ICON_X, 0, StaffFileRow.ICON, size.y), ink)


func _frame(tex: Texture2D, r: Rect2) -> void:
	if gone <= 0.0:
		draw_texture_rect(tex, r, false)
		return
	var k := tex.get_size() / r.size
	var x := 0.0
	while x < r.size.x:
		var w := minf(STRIP, r.size.x - x)
		draw_texture_rect_region(tex, Rect2(r.position + Vector2(x, 0), Vector2(w, r.size.y)),
			Rect2(Vector2(x, 0) * k, Vector2(w, r.size.y) * k), Color(1, 1, 1, _keep(x)))
		x += w


## Ile ramy zostało w `x`, gdy ściera się od lewej.
func _keep(x: float) -> float:
	return clampf((x - (_text_w + FEATHER) * gone + FEATHER) / FEATHER, 0.0, 1.0)


func _put(text: String, px: int, r: Rect2, col: Color) -> void:
	var f := DocFont.BOLD
	var y := r.position.y + (r.size.y + f.get_ascent(px) - f.get_descent(px)) * 0.5 + px * SIT
	draw_string(f, Vector2(r.position.x, y).round(), text, HORIZONTAL_ALIGNMENT_CENTER, r.size.x, px, col)
