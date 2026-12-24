# PhaseBossBar – pasek życia bossa pod licznikiem fal (PhaseHud; makieta boss_walka): żelazna belka na siatce 3 px,
# segmenty (jeden punkt życia, przy długim życiu najwyżej MAX_SEG), rogata czaszka, rodzaj i liczby. Cios
# (`boss_hit`): utracona część zostaje na chwilę jasna, potem znika skokami. „Ogranicz ruch”: znika od razu po chwili.
class_name PhaseBossBar
extends Control

const U := 3.0  # piksel belki
const SIZE := Vector2(642, 57)
const IN := Rect2(15, 12, 612, 33)  # wnętrze na życie
const SKULL := &"phase_boss_skull"
const SKULL_AT := Vector2(-34, -4)
const MAX_SEG := 12
const HOLD_S := 0.45
const DRAIN_S := 0.05
const DRAIN_PX := 15.0
const RIVETS: Array[Vector2] = [Vector2(6, 9), Vector2(6, 45), Vector2(633, 9), Vector2(633, 45)]
const CHIPS: Array[int] = [33, 96, 141, 222, 303, 351, 444, 501, 579]  # wyszczerbienia brzegu
const OUTLINE := 6
const NAMES := {&"mini": "UI_PHASE_BOSS_MINI", &"main": "UI_PHASE_BOSS_MAIN"}

var _hp := 0
var _max := 0
var _kind := &""
var _lag_px := 0.0  # szerokość życia razem z jasną smugą
var _t := 0.0


func _init() -> void:
	name = "PhaseBossBar"
	size = SIZE
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	EventBus.boss_hit.connect(_on_hit)


func sync(boss: Dictionary) -> void:
	var hp := int(boss.get("hp", 0))
	var top := int(boss.get("hp_max", 0))
	var kind := StringName(str(boss.get("kind", "")))
	visible = top > 0
	if hp == _hp and top == _max and kind == _kind:
		return
	if top != _max:
		_lag_px = 0.0
	_hp = hp
	_max = top
	_kind = kind
	queue_redraw()


## Część życia, którą zabrał ostatni cios (px smugi).
func streak() -> float:
	return maxf(0.0, _lag_px - _px(_hp))


func _on_hit(p: Dictionary) -> void:
	_max = int(p.get("hp_max", _max))
	_hp = int(p.get("hp", _hp))
	_lag_px = maxf(_lag_px, _px(_hp + int(p.get("damage", 0))))
	_t = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if streak() <= 0.0:
		return
	_t += delta
	if _t < HOLD_S:
		return
	if Settings.reduce_motion:
		_lag_px = 0.0
	elif _t >= HOLD_S + DRAIN_S:
		_t = HOLD_S
		_lag_px -= DRAIN_PX
	queue_redraw()


func _px(hp: int) -> float:
	return snappedf(IN.size.x * clampf(float(hp) / maxf(1.0, _max), 0.0, 1.0), U)


func _draw() -> void:
	draw_rect(Rect2(Vector2(0, 6), SIZE), Color(Pal.INK, 0.55))
	draw_rect(Rect2(0, U, SIZE.x, SIZE.y - U * 2.0), Pal.VOID)
	draw_rect(Rect2(U, 0, SIZE.x - U * 2.0, SIZE.y), Pal.VOID)
	draw_rect(Rect2(U, U, SIZE.x - U * 2.0, SIZE.y - U * 2.0), Pal.PANEL)
	draw_rect(Rect2(U, U, SIZE.x - U * 2.0, U), Pal.ASH_LIGHT)
	draw_rect(Rect2(U, SIZE.y - U * 2.0, SIZE.x - U * 2.0, U), Pal.WALL_SEAM)
	for i in CHIPS.size():
		draw_rect(Rect2(CHIPS[i], U if i % 2 == 0 else SIZE.y - U * 2.0, U * (1 + i % 3), U), Pal.IRON_SHADOW)
	for r in RIVETS:
		draw_rect(Rect2(r, Vector2(U, U)), Pal.FLESH)
	draw_rect(IN.grow(U), Pal.VOID)
	draw_rect(IN, Pal.VOID_2)
	_draw_life()
	var skull := UiAssets.texture(SKULL)
	draw_texture_rect(skull, Rect2(SKULL_AT, skull.get_size() * UiAssets.scale_of(SKULL)), false)
	_draw_text()


func _draw_life() -> void:
	var w := _px(_hp)
	if streak() > 0.0:
		draw_rect(Rect2(IN.position + Vector2(w, 0), Vector2(_lag_px - w, IN.size.y)), Pal.BONE)
	if w > 0.0:
		draw_rect(Rect2(IN.position, Vector2(w, IN.size.y)), Pal.BLOOD)
		draw_rect(Rect2(IN.position, Vector2(w, U)), Pal.ALARM)
		draw_rect(Rect2(IN.position + Vector2(0, IN.size.y - U * 2.0), Vector2(w, U * 2.0)), Pal.SCAB)
	var n := clampi(_max, 1, MAX_SEG)
	for i in range(1, n):
		draw_rect(Rect2(IN.position + Vector2(snappedf(IN.size.x * i / n, U), 0), Vector2(U, IN.size.y)), Pal.VOID)


func _draw_text() -> void:
	var f := get_theme_font(&"font", &"LabelTitle")
	var px := get_theme_font_size(&"font_size", &"LabelTitle")
	var s := "%s  %d / %d" % [tr(NAMES.get(_kind, NAMES[&"mini"])), _hp, _max]
	s = s.to_upper()
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := (IN.get_center() + Vector2(-w * 0.5, (f.get_ascent(px) - f.get_descent(px)) * 0.5)).round()
	draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, OUTLINE, Pal.INK)
	draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Pal.BONE)
