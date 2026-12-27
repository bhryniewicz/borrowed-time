# Wyrwa w posadzce przy wejściu o wyglądzie `breach` (27.12.2026): przed falą znak na ziemi (warn), w walce otwiera się,
# dymi, póki ktoś ma nią wyjść, potem pokrywa ją zamyka i znika. Fala z bossem w tym wejściu – większa wyrwa bossa.
# Taśmy: data/assets.json `fx_wave_entry_*` (opis: art/v3/three/roj_25_12/fx_wave_entry*/README.md). Pozycja węzła =
# środek krateru = stopy pierwszego stwora. „Ogranicz ruch”: stoją klatki spoczynkowe.
extends Control

const WARN := &"warn"
const OPEN := &"open"
const LOOP := &"loop"
const CLOSE := &"close"
const NONE := &""
const TAPES := {WARN: &"fx_wave_entry_warn", OPEN: &"fx_wave_entry_open", LOOP: &"fx_wave_entry_loop",
	CLOSE: &"fx_wave_entry_close"}
const BOSS_TAPES := {WARN: &"fx_wave_entry_warn", OPEN: &"fx_wave_entry_boss", LOOP: &"fx_wave_entry_boss2_loop",
	CLOSE: &"fx_wave_entry_boss2_close"}
const BOSS_WARN_K := 1.4
const REST_S := 0.4  # zamknięta pokrywa, zanim zniknie
const GONE_S := 0.4

var _state := NONE
var _boss := false
var _frame := 0
var _t := 0.0
var _rest := 0.0


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR


## `next` – fala dopiero przyjdzie tym wejściem, `coming` – ktoś tu jeszcze wychodzi.
func sync(next: bool, coming: bool, boss: bool, delta: float) -> void:
	match _state:
		NONE, WARN:
			_go(OPEN if coming else (WARN if next else NONE), boss)
		LOOP:
			if not coming:
				_go(CLOSE, _boss)
	_tick(delta)


func clear() -> void:
	_go(NONE, false)


func _go(state: StringName, boss: bool) -> void:
	if state == _state and boss == _boss:
		return
	_state = state
	_boss = boss
	_frame = 0
	_t = 0.0
	_rest = 0.0
	modulate.a = 1.0
	if Settings.reduce_motion:
		if state == OPEN:
			_state = LOOP
		elif state == CLOSE:
			_frame = _frames() - 1
	queue_redraw()


func _tick(delta: float) -> void:
	if _state == NONE:
		return
	var last := _frame >= _frames() - 1
	if _state == CLOSE and last:
		_rest += delta
		modulate.a = clampf(1.0 - (_rest - REST_S) / GONE_S, 0.0, 1.0)
		if _rest >= REST_S + GONE_S or (Settings.reduce_motion and _rest >= REST_S):
			clear()
		return
	if Settings.reduce_motion:
		return
	_t += delta
	var step := 1.0 / maxf(1.0, float(UiAssets.entry(_tape()).get("fps", 1)))
	if _t < step:
		return
	_t = 0.0
	if last and _state == OPEN:
		_state = LOOP
	_frame = 0 if last else _frame + 1
	queue_redraw()


func _tape() -> StringName:
	return (BOSS_TAPES if _boss else TAPES)[_state]


func _frames() -> int:
	return int(UiAssets.entry(_tape()).get("frames", 1))


func _draw() -> void:
	if _state == NONE:
		return
	var id := _tape()
	var e := UiAssets.entry(id)
	var cell := Vector2(UiAssets.frame_size(id))
	var foot := Vector2(float(e["anchor"][0]), float(e["anchor"][1]))
	var k := UiAssets.display_scale(id) * (BOSS_WARN_K if _boss and _state == WARN else 1.0)
	draw_texture_rect_region(UiAssets.texture(id), Rect2(-foot * k, cell * k), Rect2(Vector2(_frame * cell.x, 0.0), cell))
