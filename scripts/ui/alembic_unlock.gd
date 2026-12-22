# AlembicUnlock – animacja otwarcia komory Alembiku (~1,6 s). Oś czasu (s):
# 0,00–0,38 napięcie – kłódka i połowy łańcucha drżą coraz mocniej, plakietka ceny znika;
# 0,38 PĘKNIĘCIE – połowy łańcucha opadają na zaczepach (sprężyna z dobiciem), kłódka spada (grawitacja, obrót), odbija
#   się od posadzki i znika, ogniwa lecą w górę i na boki, kłąb pyłu; wstrząs 6 px (`setup(shake)` – ekran przesuwa scenę);
# 0,62–0,95 kolba bucha zielonym żarem (AlembicSlot.flare), do 1,55 przygasa do pustej, łańcuch znika.
# „Ogranicz ruch”: kłódka, łańcuch i plakietka znikają od razu, bez cząstek i wstrząsu.
class_name AlembicUnlock
extends Control

signal finished

const T_SNAP := 0.38
const T_BURST := 0.62
const T_PEAK := 0.95
const T_END := 1.55
const GRAV := 2600.0

var plaque: Control
var _shake: Callable
var _slot: AlembicSlot
var _floor := 0.0
var _t := 0.0
var _chains: Array[TextureRect] = []
var _chain_at: Array[Vector2] = []
var _lock: TextureRect
var _lock_at := Vector2.ZERO
var _fx: Control
var _lock_v := Vector2.ZERO
var _lock_off := Vector2.ZERO
var _bounced := false
var _links: Array = []  # [pos, vel, rot, vr]
var _dust: Array = []  # [pos, vel, r, life, max]
var _snapped := false
var _done := false


## Przejmuje plakietkę, kłódkę i łańcuch zamkniętej komory `slot` (kopie rysowane tutaj, w układzie sceny).
func setup(shake: Callable, slot: AlembicSlot, floor_y: float) -> void:
	_shake = shake
	_slot = slot
	_floor = floor_y
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	for c in slot.chains:
		var copy := _adopt(c)
		_chains.append(copy)
		_chain_at.append(copy.position)
	_lock = _adopt(slot.lock)
	_lock_at = _lock.position
	plaque = slot.take_price()
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	for c: Control in [_lock, _chains[0], _chains[1]]:
		c.visible = not Settings.reduce_motion


func _adopt(src: TextureRect) -> TextureRect:
	var c := src.duplicate() as TextureRect
	c.self_modulate = Color.WHITE
	c.position = src.position + _slot.position
	c.visible = true
	add_child(c)
	return c


## Deterministyczny „los” bez Rng (sam wygląd): ułamek z sinusa.
func _h(i: int, salt: float) -> float:
	var v := sin(float(i) * 12.9898 + salt * 78.233) * 43758.5453
	return v - floorf(v)


func _process(d: float) -> void:
	if _done:
		return
	_t += d
	if Settings.reduce_motion:
		if plaque != null:
			plaque.visible = false
		_finish()
		return
	if plaque != null:  # krótkie skurczenie i zniknięcie
		var pa := clampf(_t / 0.22, 0.0, 1.0)
		plaque.modulate.a = 1.0 - pa
		plaque.scale = Vector2.ONE * (1.0 - 0.15 * pa)
		plaque.pivot_offset = plaque.size * 0.5
	if _t < T_SNAP:
		var amp := 0.5 + 3.0 * (_t / T_SNAP)
		var j := int(_t * 40.0)
		var by := Vector2(roundf((_h(j, 1.0) - 0.5) * 2.0 * amp), roundf((_h(j, 2.0) - 0.5) * 2.0 * amp))
		_chains[0].position = _chain_at[0] + Vector2(0, by.y)
		_chains[1].position = _chain_at[1] + Vector2(0, -by.y)
		_lock.position = _lock_at + by
	else:
		if not _snapped:
			_snap()
		var ts := _t - T_SNAP
		var spring := 1.0 - exp(-5.5 * ts) * cos(11.0 * ts)
		for i in 2:
			_chains[i].position = _chain_at[i]
			_chains[i].rotation = deg_to_rad(74.0 if i == 0 else -74.0) * spring
			_chains[i].modulate.a = clampf((T_END - _t) / 0.3, 0.0, 1.0)
		_lock_fall(d)
	if _t >= T_BURST:
		var up := clampf((_t - T_BURST) / (T_PEAK - T_BURST), 0.0, 1.0)
		var down := clampf((_t - T_PEAK) / (T_END - T_PEAK), 0.0, 1.0)
		_slot.flare(up * up * (1.0 - down))
	_step_particles(d)
	_fx.queue_redraw()
	if _t >= T_END + 0.05:
		_finish()


func _snap() -> void:
	_snapped = true
	_shake.call(6.0)
	var at := _lock_at + Vector2(_lock.size.x * 0.5, 6.0)
	for i in 9:
		var ang := deg_to_rad(-160.0 + 140.0 * _h(i, 5.0))
		var sp := 380.0 + 420.0 * _h(i, 6.0)
		_links.append([at + Vector2((_h(i, 7.0) - 0.5) * 30.0, 0), Vector2(cos(ang), sin(ang)) * sp,
			_h(i, 8.0) * TAU, (_h(i, 9.0) - 0.5) * 30.0])
	_emit_dust(at, 8, 0.8)
	_lock_v = Vector2(50.0, -160.0)


func _lock_fall(d: float) -> void:
	_lock_v.y += GRAV * d
	_lock_off += _lock_v * d
	var bottom := _lock_at.y + _lock.size.y + _lock_off.y
	if bottom >= _floor and _lock_v.y > 0.0:
		_lock_off.y -= bottom - _floor
		if not _bounced:
			_bounced = true
			_lock_v = Vector2(_lock_v.x * 0.6, -_lock_v.y * 0.28)
			_emit_dust(Vector2(_lock_at.x + _lock.size.x * 0.5 + _lock_off.x, _floor - 4.0), 8, 1.0)
			_shake.call(3.0)
		else:
			_lock_v = Vector2(_lock_v.x * 0.9, 0)
	_lock.position = (_lock_at + _lock_off).round()
	_lock.rotation = _lock_off.x * 0.012
	if _bounced:
		_lock.modulate.a = clampf(_lock.modulate.a - d * 1.6, 0.0, 1.0)


func _emit_dust(at: Vector2, n: int, power: float) -> void:
	for i in n:
		var s := _dust.size() + i
		var ang := deg_to_rad(-180.0 * _h(s, 11.0))
		var sp := (40.0 + 120.0 * _h(s, 12.0)) * power
		var life := 0.5 + 0.5 * _h(s, 13.0)
		_dust.append([at, Vector2(cos(ang), sin(ang) * 0.6) * sp, 9.0 + 14.0 * _h(s, 14.0) * power, life, life])


func _step_particles(d: float) -> void:
	for l: Array in _links:
		l[1] = (l[1] as Vector2) + Vector2(0, GRAV * 0.9 * d)
		l[0] = (l[0] as Vector2) + (l[1] as Vector2) * d
		l[2] = float(l[2]) + float(l[3]) * d
	var keep: Array = []
	for p: Array in _dust:
		p[3] = float(p[3]) - d
		if float(p[3]) <= 0.0:
			continue
		p[1] = (p[1] as Vector2) * (1.0 - 2.5 * d) + Vector2(0, -12.0 * d)
		p[0] = (p[0] as Vector2) + (p[1] as Vector2) * d
		keep.append(p)
	_dust = keep


func _draw_fx() -> void:
	for p: Array in _dust:
		var life := float(p[3]) / float(p[4])
		var r := float(p[2]) * (1.6 - 0.6 * life)
		_fx.draw_circle(p[0], r, Color(Pal.ASH_LIGHT, 0.18 * life))
		_fx.draw_circle(p[0], r * 0.7, Color(Pal.ASH_LIGHT, 0.14 * life))
		_fx.draw_circle(p[0], r * 0.4, Color(Pal.FLESH_DARK, 0.16 * life))
	for l: Array in _links:
		var at := (l[0] as Vector2).round()
		if at.y > _floor + 40.0:
			continue
		# ogniwo: wydłużone oczko z żelaza (obrys void, metal panel, blik ash-light z lewej-góry)
		_fx.draw_set_transform(at, float(l[2]), Vector2(1.6, 1.0))
		_fx.draw_arc(Vector2.ZERO, 6.0, 0.0, TAU, 14, Pal.VOID, 6.0)
		_fx.draw_arc(Vector2.ZERO, 6.0, 0.0, TAU, 14, Pal.PANEL, 3.0)
		_fx.draw_arc(Vector2.ZERO, 6.0, PI, PI * 1.5, 6, Pal.ASH_LIGHT, 1.5)
		_fx.draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)


func _finish() -> void:
	_done = true
	_slot.flare(0.0)
	finished.emit()
