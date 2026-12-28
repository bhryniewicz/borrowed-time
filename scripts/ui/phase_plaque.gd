# PhasePlaque – pasek fal u góry pola gry (PhaseHud; uwagi autora 24.12.2026: „zwykły bordowy, jeszcze mniejszy,
# sam pasek co jest kiedy i nic więcej”): mały malowany sztandar gry (BannerCloth), a na nim tylko oś planu piętra –
# romb = mała fala, rogata czaszka = horda z bossem; miniona, bieżąca, przyszła. Bez napisów i liczb.
# Tymczasowo (przycisk startu usunięty, autor zdecyduje, gdzie ma być start): gdy falę albo hordę da się zacząć,
# pasek jest klikalny (`pressed`) i rozjaśnia się pod kursorem. Tylko rysuje `snapshot.run.phase`, nic nie liczy.
class_name PhasePlaque
extends Control

signal pressed

const ROUTE_TIP := preload("res://scripts/ui/route/route_tip.gd")
const MARKS := &"phase_marks"
const SC := 1.0  # autor 25.12.2026: większy (było 0,75); px ekranu na px grafiki tkaniny
const MARK_PX := 3.0  # px ekranu na piksel znacznika (całkowite – ostre piksele)
const MARK_STEP := 43.0
const LINK := 17.0  # od środka znacznika do łańcucha
const PLAN_MIN := 5  # krótsze plany nie zwężają paska
const PAD := 8.0  # od strzępów do skrajnych znaczników
const SHADOW := Vector2(0, 3)
const HOVER := 1.25
const BLINK_S := 0.6  # horda czeka – bieżący znacznik mruga
const PAST := 0
const NOW := 1
const NEXT := 2
const HORDE_CELL := 3  # pierwsza klatka hordy
const HEIGHT := BannerCloth.HEIGHT * SC

## Pasek trasy (RouteBar) zastępuje sztandar: zostaje samo niewidoczne pole klikania na bieżącym węźle (px HUD-u).
var over := Rect2()
## Można zacząć falę / hordę.
var ready_to_start := false:
	set(v):
		if v != ready_to_start:
			ready_to_start = v
			mouse_filter = Control.MOUSE_FILTER_STOP if v else Control.MOUSE_FILTER_IGNORE
			mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND if v else Control.CURSOR_ARROW
			_light()

var _d: Dictionary = {}
var _sig := ""
var _axis := Control.new()
var hovered: bool:
	get: return _hover

var _hover := false
var _dim_now := false


func _init() -> void:
	name = "PhasePlaque"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	size = Vector2(width_of(PLAN_MIN), HEIGHT)
	_axis.name = "Axis"
	_axis.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_axis.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_axis.draw.connect(_draw_marks)
	add_child(_axis)
	mouse_entered.connect(_set_hover.bind(true))
	mouse_exited.connect(_set_hover.bind(false))


## Na pasku trasy dymek jest ten sam co na sąsiednich węzłach; przy dawnym sztandarze zwykły.
func _make_custom_tooltip(text: String) -> Object:
	return ROUTE_TIP.new(text) if over.has_area() else null


static func width_of(n: int) -> float:
	return roundf(MARK_STEP * maxi(n, PLAN_MIN) + (PAD + BannerCloth.TAIL * SC) * 2.0)


## `t` – czas HUD-u (mruganie bieżącego znacznika, gdy horda czeka).
func sync(phase: Dictionary, t: float) -> void:
	_d = phase
	_axis.visible = not over.has_area()
	var waits := StringName(str(_d.get("phase", ""))) == PhaseSystem.HORDE_READY
	_dim_now = waits and not Settings.reduce_motion and int(t / BLINK_S) % 2 == 1
	var sig := "%s|%s|%s" % [cells(), _dim_now, over.size]
	if sig != _sig:
		_sig = sig
		size = over.size if over.has_area() else Vector2(width_of(cells().size()), HEIGHT)
		queue_redraw()
		_axis.queue_redraw()


## Klatki `phase_marks` dla kolejnych wpisów planu.
func cells() -> Array[int]:
	var out: Array[int] = []
	var plan: Array = _d.get("plan", [])
	var now := int(_d.get("wave", 1)) - 1
	var done := StringName(str(_d.get("phase", ""))) == PhaseSystem.OFFER
	for i in plan.size():
		var st := PAST if i < now or (i == now and done) else (NOW if i == now else NEXT)
		out.append(st + (HORDE_CELL if str(plan[i]) == PhaseSystem.KIND_HORDE else 0))
	return out


func _gui_input(e: InputEvent) -> void:
	var b := e as InputEventMouseButton
	if b != null and b.pressed and b.button_index == MOUSE_BUTTON_LEFT and ready_to_start:
		accept_event()
		pressed.emit()


func _set_hover(on: bool) -> void:
	_hover = on
	_light()


func _light() -> void:
	var k := HOVER if _hover and ready_to_start else 1.0
	self_modulate = Color(k, k, k)


func _draw() -> void:
	if over.has_area():
		return
	var len_px := size.x / SC
	for shade: bool in [true, false]:
		var off := SHADOW if shade else Vector2.ZERO
		var col := Color(Pal.INK, ScreenBanner.SHADOW_A) if shade else Color.WHITE
		BannerCloth.draw(self, len_px, SC, off, col, BannerCloth.TAIL)
		BannerCloth.draw_left(self, SC, off, col, not shade)


func _draw_marks() -> void:
	var list := cells()
	if list.is_empty():
		return
	var tex := UiAssets.texture(MARKS)
	var cell := Vector2(UiAssets.frame_size(MARKS))
	var to := cell * MARK_PX
	var y := roundf(HEIGHT * 0.5)
	var x0 := roundf((size.x - MARK_STEP * (list.size() - 1)) * 0.5)
	for i in range(1, list.size()):  # łańcuch między znacznikami
		var past := list[i - 1] % HORDE_CELL == PAST
		_axis.draw_rect(Rect2(x0 + MARK_STEP * (i - 1) + LINK, y - 2.0, MARK_STEP - LINK * 2.0, 3),
			Pal.ASH_LIGHT if past else Pal.FLESH)
	for i in list.size():
		var c := list[i]
		if _dim_now and c % HORDE_CELL == NOW:
			c += NEXT - NOW
		var at := Vector2(x0 + MARK_STEP * i, y) - (to * 0.5).round()
		_axis.draw_texture_rect_region(tex, Rect2(at, to), Rect2(Vector2(cell.x * c, 0), cell))
