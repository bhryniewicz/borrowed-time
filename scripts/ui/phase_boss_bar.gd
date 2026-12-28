# PhaseBossBar – pasek życia bossa u góry pola (PhaseHud, 27.12.2026): na czas walki z bossem zastępuje pasek trasy.
# Kamienna belka w żelaznych okuciach (`boss_bar_*`, art/v3/three/boss_bar/), z lewej medalion z samą głową bossa
# (losowy ma własną, po id: medals.py) – bez nazwy i rodzaju (autor 27.12.2026). Rynna: życie co 1 px, podziałka z
# `phase.boss.bar_ticks_hp` ([drobna, gruba] w punktach życia) i liczba „4871 / 5500”. Wąska rynienka pod spodem to
# bieżący gruby odcinek – widać na niej każdy cios.
# Cios (`boss_hit`): krew szybko spływa, utracona część zostaje na chwilę jasna i znika płynnie z opóźnieniem; ciosy
# zaklęcia czekają na zatrzymanie bębnów (PhaseSpellHold). „Ogranicz ruch”: krew od razu na miejscu, smuga znika naraz.
class_name PhaseBossBar
extends Control

const FULL := Vector2(760, 84)
const IN := Rect2(84, 26, 644, 29)  # rynna na życie (jak IN w pack.py)
const BELT := Rect2(89, 63, 636, 7)  # rynienka bieżącego odcinka
const SC := 0.5  # px ekranu na px pliku
const FRAME := &"boss_bar_frame"
const LIFE := &"boss_bar_life"
const LAG := &"boss_bar_lag"
const MEDAL_FMT := "boss_bar_medal_%s"  # <id bossa>, a bez grafiki rodzaj (mini, main)
const MEDAL_AT := Vector2(-4, -8)  # medalion ma margines na rogi
const DEAD := Color(0.5, 0.5, 0.55)  # boss padł, horda jeszcze trwa
const U := 3.0  # piksel płytek HUD-u bitwy (`plate`)
const FINE_H := 8.0
const FINE_W := 1.0
const THICK_W := 2.0
const EDGE_W := 2.0  # jasny brzeg krwi
const MIN_STEP := 5.0  # gęstszej podziałki nie rysuje (px)
const OUTLINE := 10
const FALL_K := 16.0  # krew dogania stan (1/s)
const HOLD_S := 0.45
const LAG_K := 3.5  # smuga: im dłuższa, tym szybciej (1/s)
const LAG_MIN := 46.0  # px/s
const BIG_PX := 14.0  # duży cios wstrzymuje smugę od nowa, drobne jej nie zatrzymują

var hold: PhaseSpellHold

var _hp := 0
var _max := 0
var _medal := &""  # id grafiki głowy
var _ticks: Array = []
var _shown := 0.0  # punkty życia na ekranie (dogania _hp)
var _lag_px := 0.0  # szerokość życia razem z jasną smugą
var _t := 0.0
var _debt := 0  # ciosy zaklęcia, których jeszcze nie widać
var _over := Control.new()  # podziałka i liczby: ostre piksele nad malowaną krwią


func _init() -> void:
	name = "PhaseBossBar"
	size = FULL
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	UiAssets.linear(self)
	_over.name = "Scale"
	_over.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_over.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_over.draw.connect(_draw_scale)
	add_child(_over)


func _ready() -> void:
	EventBus.boss_hit.connect(_on_hit)
	if hold != null:
		hold.released.connect(_on_released)


func sync(boss: Dictionary) -> void:
	if hold == null or not hold.active():
		_debt = 0
	var hp := int(boss.get("hp", 0)) + _debt
	var top := int(boss.get("hp_max", 0))
	var medal := medal_of(boss)
	visible = top > 0
	_ticks = boss.get("bar_ticks_hp", [])
	if hp == _hp and top == _max and medal == _medal:
		return
	var other := top != _max or medal != _medal
	_hp = hp
	_max = top
	_medal = medal
	if other:
		_lag_px = 0.0
		_shown = hp
	_redraw()


## Głowa na medalionie: własna bossa, a bez niej zapasowa po rodzaju.
static func medal_of(boss: Dictionary) -> StringName:
	var own := StringName(MEDAL_FMT % str(boss.get("id", "")))
	return own if UiAssets.has_file(own) else StringName(MEDAL_FMT % str(boss.get("kind", "")))


## Część życia, którą zabrał ostatni cios (px smugi).
func streak() -> float:
	return maxf(0.0, _lag_px - _px(_hp))


## Liczby na pasku (testy).
func hp_text() -> String:
	return "%d / %d" % [_hp, _max]


## Miejsca podziałki w rynnie (px od jej lewej): `i` 0 – drobna, 1 – gruba; za gęsta – pusto.
func ticks(i: int) -> Array[float]:
	var out: Array[float] = []
	var every := _tick(i)
	if every <= 0 or IN.size.x * every / maxf(1.0, _max) < MIN_STEP:
		return out
	for hp in range(every, _max, every):
		out.append(_px(hp))
	return out


## Bieżący gruby odcinek: [punkty w odcinku, pełny odcinek]; po równym progu znów pełny.
func segment(hp: float) -> Array[float]:
	var every := float(_tick(1))
	if every <= 0.0 or every >= _max:
		return [hp, float(_max)]
	var left := fmod(hp, every)
	return [every if left <= 0.0 and hp > 0.0 else left, every]


func _tick(i: int) -> int:
	return int(_ticks[i]) if i < _ticks.size() else 0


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
	var fresh := streak() <= 0.0
	_hp = maxi(0, hp)
	_lag_px = maxf(_lag_px, _px(_hp + damage))
	if fresh or _px(damage) >= BIG_PX:
		_t = 0.0
	_redraw()


func _process(delta: float) -> void:
	var falls := not is_equal_approx(_shown, _hp)
	if falls:
		var k := 1.0 if Settings.reduce_motion else 1.0 - exp(-FALL_K * delta)
		_shown = lerpf(_shown, _hp, k)
		if absf(_shown - _hp) < 0.5:
			_shown = _hp
	if streak() > 0.0:
		_t += delta
		if _t >= HOLD_S:
			_lag_px -= INF if Settings.reduce_motion else maxf(LAG_MIN, streak() * LAG_K) * delta
			_lag_px = maxf(_lag_px, _px(_hp))
	elif not falls:
		return
	_redraw()


func _redraw() -> void:
	queue_redraw()
	_over.queue_redraw()


func _px(hp: float) -> float:
	return roundf(IN.size.x * clampf(hp / maxf(1.0, _max), 0.0, 1.0))


func _draw() -> void:
	_sprite(FRAME, Vector2.ZERO)
	var w := _px(_shown)
	_fill(LAG, w, maxf(w, _lag_px))
	_fill(LIFE, 0.0, w)
	_draw_belt()
	_sprite(_medal, MEDAL_AT, Color.WHITE if _hp > 0 else DEAD)


## Wycinek wypełnienia rynny od `a` do `b` (px).
func _fill(id: StringName, a: float, b: float) -> void:
	if b > a:
		var h := IN.size.y
		draw_texture_rect_region(UiAssets.texture(id), Rect2(IN.position + Vector2(a, 0), Vector2(b - a, h)),
			Rect2(a / SC, 0, (b - a) / SC, h / SC))


func _sprite(id: StringName, at: Vector2, col := Color.WHITE) -> void:
	var tex := UiAssets.texture(id)
	draw_texture_rect(tex, Rect2(at, tex.get_size() * SC), false, col)


func _draw_belt() -> void:
	var s := segment(_shown)
	var w := roundf(BELT.size.x * clampf(s[0] / maxf(1.0, s[1]), 0.0, 1.0))
	if w <= 0.0:
		return
	draw_rect(Rect2(BELT.position, Vector2(w, BELT.size.y)), Pal.FLESH_DARK)
	draw_rect(Rect2(BELT.position, Vector2(w, FINE_W)), Pal.FLESH)
	draw_rect(Rect2(BELT.position + Vector2(0, BELT.size.y - THICK_W), Vector2(w, THICK_W)), Pal.SCAB)


func _draw_scale() -> void:
	var w := _px(_shown)
	for x in ticks(0):
		var col := Pal.SCAB_DEEP if x < w else Pal.ASH_LIGHT
		_over.draw_rect(Rect2(IN.position + Vector2(x, IN.size.y - FINE_H), Vector2(FINE_W, FINE_H)), col)
	for x in ticks(1):
		var col := Pal.VOID if x < w else Pal.ASH_LIGHT
		_over.draw_rect(Rect2(IN.position + Vector2(x - THICK_W * 0.5, 0), Vector2(THICK_W, IN.size.y)), col)
	if w > EDGE_W and w < IN.size.x:
		_over.draw_rect(Rect2(IN.position + Vector2(w - EDGE_W, 0), Vector2(EDGE_W, IN.size.y)), Pal.BONE)
	var f := get_theme_font(&"font", &"LabelTitle")
	var px := get_theme_font_size(&"font_size", &"LabelTitle")
	var s := hp_text()
	var half := f.get_string_size(s, HORIZONTAL_ALIGNMENT_LEFT, -1, px).x * 0.5
	var at := (IN.get_center() + Vector2(-half, (f.get_ascent(px) - f.get_descent(px)) * 0.5)).round()
	_over.draw_string_outline(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, OUTLINE, Pal.VOID)
	_over.draw_string(f, at, s, HORIZONTAL_ALIGNMENT_LEFT, -1, px, Pal.BONE)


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
