# PhaseBossBar – pasek życia bossa pod licznikiem fal (PhaseHud; makieta boss_walka): żelazna belka na siatce 3 px,
# segmenty (jeden punkt życia, przy długim życiu najwyżej MAX_SEG) i rogata czaszka; pod belką dwie płytki: rodzaj
# i liczby (z lewej – żaden napis nie leży na życiu ani na smudze) oraz limit zegara hordy (z prawej, tylko gdy
# `boss.limit_s` > 0; mruga po `boss_clock_set`). Cios (`boss_hit`): utracona część zostaje na chwilę jasna, potem
# znika skokami; ciosy zaklęcia czekają na zatrzymanie bębnów (PhaseSpellHold). „Ogranicz ruch”: smuga znika od razu
# po chwili, limit nie mruga.
class_name PhaseBossBar
extends Control

const U := 3.0  # piksel belki
const SIZE := Vector2(432, 39)  # sama belka
const TAB_H := 27.0
const TAB_X := 27.0  # płytki od końców belki
const TAB_PAD := 12.0
const FULL := Vector2(432, 63)  # belka z płytkami (płytka zachodzi na belkę o U)
const IN := Rect2(12, 9, 408, 21)  # wnętrze na życie
const SKULL := &"phase_boss_skull"
const SKULL_SCALE := 3.0
const SKULL_AT := Vector2(-24, -3)
const SKULL_UP := 5.0  # tyle miejsca nad belką na rogi czaszki
const MAX_SEG := 12
const HOLD_S := 0.45
const DRAIN_S := 0.05
const DRAIN_PX := 15.0
const RIVETS: Array[Vector2] = [Vector2(6, 6), Vector2(6, 30), Vector2(423, 6), Vector2(423, 30)]
const CHIPS: Array[int] = [33, 96, 141, 222, 303, 351]  # wyszczerbienia brzegu
const WATCH := &"reel_sym_hourglass"  # stoper z bębna: 28 komórek × 1 px
const WATCH_CROP := 6.0  # pusty margines pliku (2 komórki)
const WATCH_PX := 24.0
const WATCH_GAP := 6.0
const BLINK_S := 0.25
const BLINKS := 6
const NAMES := {&"mini": "UI_PHASE_BOSS_MINI", &"main": "UI_PHASE_BOSS_MAIN"}

var hold: PhaseSpellHold

var _hp := 0
var _max := 0
var _kind := &""
var _lag_px := 0.0  # szerokość życia razem z jasną smugą
var _t := 0.0
var _debt := 0  # ciosy zaklęcia, których jeszcze nie widać
var _limit := ""
var _limit_t := BLINK_S * BLINKS  # od przycięcia zegara


func _init() -> void:
	name = "PhaseBossBar"
	size = FULL
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST


func _ready() -> void:
	EventBus.boss_hit.connect(_on_hit)
	EventBus.boss_clock_set.connect(func(_p: Dictionary) -> void: _limit_t = 0.0)
	if hold != null:
		hold.released.connect(_on_released)


func sync(boss: Dictionary) -> void:
	if hold == null or not hold.active():
		_debt = 0
	var hp := int(boss.get("hp", 0)) + _debt
	var top := int(boss.get("hp_max", 0))
	var kind := StringName(str(boss.get("kind", "")))
	visible = top > 0
	var s := float(boss.get("limit_s", 0.0))
	var limit := tr("UI_PHASE_LIMIT_FMT").format({"t": Hourglass.format_seconds(ceili(s))}) if s > 0.0 else ""
	if hp == _hp and top == _max and kind == _kind and limit == _limit:
		return
	if top != _max:
		_lag_px = 0.0
	_hp = hp
	_max = top
	_kind = kind
	_limit = limit
	queue_redraw()


## Część życia, którą zabrał ostatni cios (px smugi).
func streak() -> float:
	return maxf(0.0, _lag_px - _px(_hp))


## Napisy płytek (testy).
func name_text() -> String:
	return ("%s  %d / %d" % [tr(NAMES.get(_kind, NAMES[&"mini"])), _hp, _max]).to_upper()


func limit_text() -> String:
	return _limit.to_upper()


func _on_hit(p: Dictionary) -> void:
	var damage := int(p.get("damage", 0))
	if hold != null and hold.casting():
		_debt += damage
		return
	_max = int(p.get("hp_max", _max))
	_strike(int(p.get("hp", _hp)) + _debt, damage)


func _on_released() -> void:
	if _debt > 0:
		var damage := _debt
		_debt = 0
		_strike(_hp - damage, damage)


func _strike(hp: int, damage: int) -> void:
	_hp = maxi(0, hp)
	_lag_px = maxf(_lag_px, _px(_hp + damage))
	_t = 0.0
	queue_redraw()


func _process(delta: float) -> void:
	if _limit_t < BLINK_S * BLINKS and is_visible_in_tree():  # pod zapowiedzią bossa czeka
		_limit_t += delta
		queue_redraw()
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
	_draw_text()  # płytki wiszą spod belki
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
	draw_texture_rect(skull, Rect2(SKULL_AT, skull.get_size() * SKULL_SCALE), false)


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
	var f := get_theme_font(&"font", &"LabelLabel")
	var px := get_theme_font_size(&"font_size", &"LabelLabel")
	var s := name_text()
	var y := SIZE.y - U
	var w := _tab_w(f, px, s)
	plate(self, Rect2(TAB_X, y, w, TAB_H))
	say(self, f, px, s, Vector2(TAB_X + w * 0.5, y + TAB_H * 0.5), Pal.BONE)
	if _limit == "":
		return
	s = limit_text()
	var extra := WATCH_PX + WATCH_GAP
	w = _tab_w(f, px, s) + extra
	var x := SIZE.x - TAB_X - w
	plate(self, Rect2(x, y, w, TAB_H))
	var watch := UiAssets.texture(WATCH)
	draw_texture_rect_region(watch, Rect2(x + TAB_PAD - U, y + floorf((TAB_H - WATCH_PX) * 0.5), WATCH_PX, WATCH_PX),
		Rect2(Vector2.ZERO, watch.get_size()).grow(-WATCH_CROP))
	var lit := _limit_t < BLINK_S * BLINKS and (Settings.reduce_motion or int(_limit_t / BLINK_S) % 2 == 0)
	say(self, f, px, s, Vector2(x + extra + (w - extra) * 0.5, y + TAB_H * 0.5), Pal.ALARM if lit else Pal.BONE)


func _tab_w(f: Font, px: int, s: String) -> float:
	return snappedf(f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x + TAB_PAD * 2.0, U)


## Żelazna płytka HUD-u bitwy (także PhaseSpellRow): twardy cień, obrys, lico `void-2`, jasna górna krawędź.
static func plate(c: CanvasItem, r: Rect2) -> void:
	c.draw_rect(Rect2(r.position + Vector2(U, U), r.size), Pal.INK)
	c.draw_rect(r, Pal.VOID)
	c.draw_rect(r.grow(-U), Pal.PANEL)
	c.draw_rect(r.grow(-U * 2.0), Pal.VOID_2)


## Napis wyśrodkowany w punkcie.
static func say(c: CanvasItem, f: Font, px: int, s: String, center: Vector2, col: Color) -> void:
	var w := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x
	var at := (center + Vector2(-w * 0.5, (f.get_ascent(px) - f.get_descent(px)) * 0.5)).round()
	c.draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, col)
