# BossFigure – boss stojący na posadzce przez całą walkę (uwagi autora 24.12.2026: „chcę zobaczyć walkę”). Logika
# trzyma bossa jako ofiarę: stoi przy pierścieniu, wchodzi do Maszyny, wraca. Na ekranie zamiast tego jedna duża figura
# za plecami hordy, która nie znika na czas cyklu; cios (`boss_hit`) = błysk, drgnięcie i „−N”, śmierć
# (`boss_killed`) = rozpad w kilku krokach. Gdy ofiara-boss stoi przy pierścieniu, figurę można kliknąć i przeciągnąć
# jak Potępionego (WallView przekazuje sygnały).
# Wygląd z manifestu: `boss_<id>` (gdy logika poda własne id bossa), zapasowo `boss_mini` / `boss_main` – ZASTĘPCZE
# wycięte stwory (art/v3/gen_boss_figures.py). Figura wchodzi po zapowiedzi (BossIntro), najpóźniej z pierwszym
# ciosem. „Ogranicz ruch”: bez drgania, błysku i rozpadu.
class_name BossFigure
extends Control

signal pressed(victim_id: int)
signal released(victim_id: int, global_pos: Vector2)

const GROUP := &"boss_figure"
const ART_FMT := "boss_%s"
const FEET := Vector2(700, 560)  # układ świata Piwnicy
const FLASH := preload("res://shaders/sprite_flash.gdshader")
const FLASH_S := 0.1
const SHAKE: Array[float] = [6.0, -5.0, 4.0, -2.0, 1.0]
const SHAKE_STEP_S := 0.035
const POP_S := 0.8
const POP_RISE := 36.0
const RISE_A: Array[float] = [0.25, 0.5, 0.75, 1.0]  # wejście: krycie kolejnych kroków
const RISE_STEP_S := 0.09
const DIE_S := 0.6
const LUNGE_S := 1.2  # zamach bossa
## Klatki zamachu: do kiedy (część LUNGE_S), przechył (°).
const LUNGE: Array[Vector2] = [Vector2(0.6, 0), Vector2(0.74, -3), Vector2(0.82, 7), Vector2(0.92, 4), Vector2(1.0, 0)]
const HIT_BOX := 0.45  # klikalna środkowa część szerokości (skrzydła przepuszczają myszy)

var hold: PhaseSpellHold  # ciosy zaklęcia czekają na bębny (ustawia BossIntro)
var victim_id := -1  # ofiara-boss stojąca przy pierścieniu; -1 – jest w Maszynie
var last_id := -1  # ofiara-boss tej walki, także gdy jest w Maszynie
var attack_to := 0.0  # bije Maszynę: −1 w lewo, 1 w prawo (WallView)
var data: Dictionary = {}
var selected := false:
	set(v):
		selected = v
		_arrow.visible = v

var _art := &""
var _px := Vector2.ZERO
var _body := Control.new()
var _sprite := TextureRect.new()
var _hit := Control.new()
var _arrow: TextureRect
var _mat := ShaderMaterial.new()
var _wait := 0.0  # do wejścia figury
var _in_t := 0.0
var _hit_t := INF
var _die_t := -1.0


func _init() -> void:
	name = "BossFigure"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	position = FEET
	visible = false
	add_to_group(GROUP)
	draw.connect(_draw_shadow)
	_body.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_body)
	_mat.shader = FLASH
	_mat.set_shader_parameter(&"flash_color", Pal.BONE)
	_sprite.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_sprite.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_sprite.material = _mat
	_body.add_child(_sprite)
	_hit.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_hit.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_hit.gui_input.connect(_on_input)
	_body.add_child(_hit)
	_arrow = UiAssets.sprite(&"icon_select_arrow", Damned.SCALE)
	_arrow.visible = false
	_body.add_child(_arrow)


func _ready() -> void:
	EventBus.boss_spawned.connect(func(p: Dictionary) -> void: enter(p, BossIntro.total_s()))
	EventBus.boss_hit.connect(func(p: Dictionary) -> void: _when_seen(strike.bind(int(p.get("damage", 0)))))
	EventBus.boss_killed.connect(func(_p: Dictionary) -> void: _when_seen(die))
	EventBus.wave_cleared.connect(func(_p: Dictionary) -> void: _gone_if_alive())
	for s: Signal in [EventBus.life_started, EventBus.life_ended, EventBus.run_loaded]:
		s.connect(func(_p: Dictionary) -> void: clear())


## Id grafiki bossa: własna z manifestu albo zapasowa po rodzaju.
static func art_of(boss: Dictionary) -> StringName:
	var own := StringName(ART_FMT % str(boss.get("id", "")))
	return own if UiAssets.has(own) else StringName(ART_FMT % str(boss.get("kind", "mini")))


## Obrys figury w układzie rodzica (kotwica efektów pułapek).
func box() -> Rect2:
	return Rect2(position + _hit.position, _hit.size)


func enter(boss: Dictionary, wait_s := 0.0) -> void:
	clear()
	_art = art_of(boss)
	var tex := UiAssets.texture(_art)
	_px = tex.get_size() * UiAssets.scale_of(_art)
	_sprite.texture = tex
	_sprite.texture_filter = UiAssets.texture_filter(_art)
	_sprite.size = _px
	_sprite.position = Vector2(-roundf(_px.x * 0.5), -_px.y)
	_hit.size = Vector2(roundf(_px.x * HIT_BOX), _px.y)
	_hit.position = Vector2(-roundf(_hit.size.x * 0.5), -_px.y)
	_arrow.position = Vector2(-roundf(_arrow.size.x * 0.5), -_px.y - _arrow.size.y)
	_wait = wait_s
	_in_t = 0.0
	queue_redraw()
	_apply()


func clear() -> void:
	_art = &""
	_die_t = -1.0
	_hit_t = INF
	attack_to = 0.0
	last_id = -1
	release_ring()
	visible = false


## Boss jest na polu (także zanim wejdzie po zapowiedzi).
func active() -> bool:
	return _art != &""


## Wpis ofiary-bossa stojącej przy pierścieniu (WallView.sync).
func on_ring(v: Dictionary) -> void:
	data = v
	victim_id = int(v.get("id", -1))
	last_id = victim_id
	if not active():  # wczytana gra: zdarzenia `boss_spawned` nie było
		enter({"kind": v["boss"]})
	_hit.mouse_filter = Control.MOUSE_FILTER_STOP if visible else Control.MOUSE_FILTER_IGNORE


func release_ring() -> void:
	victim_id = -1
	data = {}
	selected = false
	_hit.mouse_filter = Control.MOUSE_FILTER_IGNORE


func strike(damage: int) -> void:
	if not active() or _die_t >= 0.0:
		return
	_wait = 0.0  # pierwszy cios nie trafia w pustkę
	_hit_t = 0.0
	_pop(damage)


func die() -> void:
	if not active():
		return
	_wait = 0.0
	release_ring()
	if Settings.reduce_motion:
		clear()
		return
	_die_t = 0.0


func _when_seen(f: Callable) -> void:
	if hold == null or not hold.defer(f):
		f.call()


## Horda skończona bez zabicia bossa (debug): figura znika od razu.
func _gone_if_alive() -> void:
	if _die_t < 0.0 and (hold == null or not hold.active()):
		clear()


func _process(delta: float) -> void:
	if not active():
		return
	if _wait > 0.0:
		_wait -= delta
	else:
		_in_t += delta
	_hit_t += delta
	if _die_t >= 0.0:
		_die_t += delta
		if _die_t >= DIE_S:
			clear()
			return
	_apply()


func _apply() -> void:
	visible = _wait <= 0.0
	var calm := Settings.reduce_motion
	var a := 1.0 if calm else RISE_A[mini(int(_in_t / RISE_STEP_S), RISE_A.size() - 1)]
	if _die_t >= 0.0:
		a = 1.0 - floorf(_die_t / DIE_S * RISE_A.size()) / RISE_A.size()
	modulate.a = a
	_mat.set_shader_parameter(&"amount", 1.0 if not calm and _hit_t < FLASH_S else 0.0)
	var i := int(_hit_t / SHAKE_STEP_S) if _hit_t < 1.0 else SHAKE.size()
	_body.position.x = SHAKE[i] if not calm and i < SHAKE.size() else 0.0
	var tilt := 0.0
	if attack_to != 0.0 and not calm and _die_t < 0.0:
		var u := fposmod(_in_t / LUNGE_S, 1.0)
		var k := 0
		while u >= LUNGE[k].x and k < LUNGE.size() - 1:
			k += 1
		tilt = LUNGE[k].y * attack_to
	_body.rotation_degrees = tilt


## „−N” obok głowy, w górę całymi pikselami.
func _pop(damage: int) -> void:
	if damage <= 0:
		return
	var l := UiBits.label("-%d" % damage, &"LabelTimer", Pal.BONE)
	l.add_theme_color_override(&"font_outline_color", Pal.VOID)
	l.add_theme_constant_override(&"outline_size", 10)
	l.position = Vector2(roundf(_px.x * 0.16) + 40.0, -_px.y * 0.72)
	add_child(l)
	var from := l.position.y
	var tw := l.create_tween()
	if Settings.reduce_motion:
		tw.tween_interval(POP_S)
	else:
		tw.tween_method(func(k: float) -> void: l.position.y = roundf(from - POP_RISE * k), 0.0, 1.0, POP_S)
	tw.tween_callback(l.queue_free)


func _draw_shadow() -> void:
	var pts := PackedVector2Array()
	for i in 24:
		var t := TAU * i / 24.0
		pts.append(Vector2(cos(t) * _px.x * 0.24, sin(t) * _px.x * 0.04))
	draw_colored_polygon(pts, Color(Pal.INK, 0.55))


func _on_input(e: InputEvent) -> void:
	var b := e as InputEventMouseButton
	if b == null or b.button_index != MOUSE_BUTTON_LEFT or victim_id < 0:
		return
	if b.pressed:
		pressed.emit(victim_id)
	else:
		released.emit(victim_id, b.global_position)
	_hit.accept_event()
