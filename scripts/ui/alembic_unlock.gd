# AlembicUnlock – animacja odblokowania przegrody Alembiku (~1,8 s; z sondy alembic_bg_probe, 20.12.2026).
# Oś czasu (s):
# 0,00–0,38 napięcie – połowy łańcucha i kołatka drżą coraz mocniej, plakietka znika;
# 0,38 PĘKNIĘCIE – połowy łańcucha opadają na zaczepach (sprężyna z dobiciem), kołatka spada (grawitacja, obrót)
#   i odbija się od posadzki, 7 ogniw leci w górę i na boki, kłąb pyłu; wstrząs 6 px
#   (`setup(shake)` – ekran przesuwa scenę);
# 0,55 drzwiczki podskakują o 4 px, 0,64–1,08 zjeżdżają w dół w ladę (przyspieszając), pył spod krawędzi; wstrząs 3 px
#   przy dojechaniu;
# 0,95–1,30 z otwartego wnętrza bucha zielony żar (warstwa „działa” + jej kopia ADD), 1,30–1,80 przygasa do pustej.
# „Ogranicz ruch”: drzwiczki i plakietka przenikają (0,4 s) do pustej przegrody, bez cząstek i wstrząsu.
class_name AlembicUnlock
extends Control

signal finished

const T_SNAP := 0.38
const T_JOLT := 0.55
const T_SLIDE := 0.64
const T_DOWN := 1.08
const T_BURST := 0.95
const T_PEAK := 1.22
const T_END := 1.8
const RM_S := 0.4
const GRAV := 2600.0

var plaque: Control
var _shake: Callable
var _k := 1.0
var _floor := 0.0
var _pos := Vector2.ZERO
var _sz := Vector2.ZERO
var _t := 0.0
var _clip: Control
var _door: Control
var _plain: TextureRect
var _ca: TextureRect
var _cb: TextureRect
var _ring: TextureRect
var _work: TextureRect
var _flash: TextureRect
var _fx: Control
var _ring_v := Vector2.ZERO
var _ring_off := Vector2.ZERO
var _ring_rot := 0.0
var _ring_bounced := false
var _links: Array = []  # [pos, vel, rot, vr]
var _dust: Array = []  # [pos, vel, r, life, max]
var _snapped := false
var _landed := false
var _anchor_a := Vector2.ZERO
var _anchor_b := Vector2.ZERO
var _ang_a := 0.0
var _ang_b := 0.0
var _break := Vector2.ZERO
var _done := false
var _burst := false


func setup(shake: Callable, g: Dictionary, k: float, floor_y: float) -> void:
	_shake = shake
	_k = k
	_floor = floor_y
	_pos = Vector2(g["pos"][0], g["pos"][1]).round()
	_sz = Vector2(g["size"][0], g["size"][1]).round()
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var side := String(g["key"])
	_work = _art(&"alembic_slot_work_side", _pos)
	_work.modulate.a = 0.0
	add_child(_work)
	_flash = _art(&"alembic_slot_work_side", _pos)
	var m := CanvasItemMaterial.new()
	m.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	_flash.material = m
	_flash.modulate.a = 0.0
	add_child(_flash)
	_clip = Control.new()
	_clip.clip_contents = true
	_clip.position = _pos
	_clip.size = _sz
	_clip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_clip)
	_door = Control.new()
	_door.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_clip.add_child(_door)
	_plain = _art(StringName("alembic_slot_door_plain_%s" % side), Vector2.ZERO)
	_door.add_child(_plain)
	_anchor_a = Vector2(g["chain_anchor_a"][0], g["chain_anchor_a"][1]) * k
	_anchor_b = Vector2(g["chain_anchor_b"][0], g["chain_anchor_b"][1]) * k
	_ca = _art(StringName("alembic_slot_chain_a_%s" % side), Vector2.ZERO)
	_ca.pivot_offset = _anchor_a
	_door.add_child(_ca)
	_cb = _art(StringName("alembic_slot_chain_b_%s" % side), Vector2.ZERO)
	_cb.pivot_offset = _anchor_b
	_door.add_child(_cb)
	_ring = _art(StringName("alembic_slot_ring_%s" % side), _pos)
	_ring.pivot_offset = Vector2(g["ring_center"][0], g["ring_center"][1]) * k
	_break = _pos + Vector2(g["ring_top"][0], g["ring_top"][1]) * k
	add_child(_ring)
	_fx = Control.new()
	_fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_fx.draw.connect(_draw_fx)
	add_child(_fx)
	if Settings.reduce_motion:
		var full := UiAssets.sprite(StringName("alembic_slot_door_%s" % side))
		full.position = Vector2.ZERO
		_door.add_child(full)
		_ca.visible = false
		_cb.visible = false
		_ring.visible = false


func _art(id: StringName, at: Vector2) -> TextureRect:
	var r := UiAssets.sprite(id)
	r.position = at
	return r


## Deterministyczny „los” bez Rng (sam wygląd): ułamek z sinusa.
func _h(i: int, salt: float) -> float:
	var v := sin(float(i) * 12.9898 + salt * 78.233) * 43758.5453
	return v - floorf(v)


func _process(d: float) -> void:
	if _done:
		return
	_t += d
	if Settings.reduce_motion:
		var a := clampf(_t / RM_S, 0.0, 1.0)
		_door.modulate.a = 1.0 - a
		if plaque != null:
			plaque.modulate.a = 1.0 - a
		if _t >= RM_S:
			_finish()
		return
	# plakietka: krótkie skurczenie i zniknięcie
	if plaque != null:
		var pa := clampf(_t / 0.22, 0.0, 1.0)
		plaque.modulate.a = 1.0 - pa
		plaque.scale = Vector2.ONE * (1.0 - 0.15 * pa)
		plaque.pivot_offset = plaque.size * 0.5
	if _t < T_SNAP:
		var amp := 0.5 + 2.5 * (_t / T_SNAP)
		var j := int(_t * 40.0)
		var jx := roundf((_h(j, 1.0) - 0.5) * 2.0 * amp)
		var jy := roundf((_h(j, 2.0) - 0.5) * 2.0 * amp)
		_ca.position = Vector2(jx, jy) * 0.6
		_cb.position = Vector2(-jx, jy) * 0.6
		_ring.position = _pos + Vector2(jy, jx) * 0.8
		_door.position = Vector2(roundf(jx * 0.25), 0)
	elif not _snapped:
		_snap()
	if _snapped:
		var ts := _t - T_SNAP
		var spring := 1.0 - exp(-5.5 * ts) * cos(11.0 * ts)
		_ca.rotation = deg_to_rad(72.0) * spring
		_cb.rotation = deg_to_rad(-72.0) * spring
		_ca.position = Vector2.ZERO
		_cb.position = Vector2.ZERO
		_ring_fall(d)
	# drzwiczki: podskok, zjazd w ladę
	if _t >= T_JOLT and _t < T_SLIDE:
		_door.position = Vector2(0, -4)
	elif _t >= T_SLIDE:
		var u := clampf((_t - T_SLIDE) / (T_DOWN - T_SLIDE), 0.0, 1.0)
		_door.position = Vector2(0, roundf(-4.0 + (_sz.y + 8.0) * u * u))
		if u < 1.0 and int(_t * 60.0) % 2 == 0:
			_emit_dust(Vector2(_pos.x + _h(int(_t * 97.0), 3.0) * _sz.x, _pos.y + _sz.y), 2, 0.7)
		if u >= 1.0 and not _landed:
			_landed = true
			_shake.call(3.0)
			for i in 14:
				_emit_dust(Vector2(_pos.x + _sz.x * (float(i) + 0.5) / 14.0, _pos.y + _sz.y - 4.0), 1, 1.3)
	# zielony żar
	if _t >= T_BURST:
		var up := clampf((_t - T_BURST) / (T_PEAK - T_BURST), 0.0, 1.0)
		var down := clampf((_t - T_PEAK) / (T_END - T_PEAK), 0.0, 1.0)
		var a := up * (1.0 - down * down)
		_work.modulate.a = a
		_flash.modulate.a = (up * up) * (1.0 - down) * 0.9
		# buchnięcie: kopia ADD rośnie w górę od dna otworu i opada
		_flash.pivot_offset = Vector2(_sz.x * 0.5, _sz.y)
		_flash.scale = Vector2(1.0 + 0.04 * up * (1.0 - down), 1.0 + 0.22 * up * (1.0 - down))
		if not _burst and up > 0.6:
			_burst = true
			_shake.call(2.0)
	_step_particles(d)
	_fx.queue_redraw()
	if _t >= T_END + 0.1:
		_finish()


func _snap() -> void:
	_snapped = true
	_shake.call(6.0)
	for i in 9:
		var ang := deg_to_rad(-160.0 + 140.0 * _h(i, 5.0))
		var sp := 380.0 + 420.0 * _h(i, 6.0)
		_links.append([_break + Vector2((_h(i, 7.0) - 0.5) * 30.0, 0), Vector2(cos(ang), sin(ang)) * sp,
			_h(i, 8.0) * TAU, (_h(i, 9.0) - 0.5) * 30.0])
	_emit_dust(_break, 8, 0.8)
	_ring_v = Vector2(40.0, -120.0)


func _ring_fall(d: float) -> void:
	_ring_v.y += GRAV * d
	_ring_off += _ring_v * d
	_ring_rot += d * (2.2 if not _ring_bounced else 1.0)
	var bottom := _pos.y + (_ring.pivot_offset.y + 40.0 * _k) + _ring_off.y
	if bottom >= _floor + 12.0 and _ring_v.y > 0.0:
		_ring_off.y -= bottom - (_floor + 12.0)
		if not _ring_bounced:
			_ring_bounced = true
			_ring_v = Vector2(_ring_v.x * 0.6, -_ring_v.y * 0.28)
			_emit_dust(Vector2(_pos.x + _ring.pivot_offset.x + _ring_off.x, _floor + 10.0), 6, 0.7)
		else:
			_ring_v = Vector2(_ring_v.x * 0.9, 0)
	_ring.position = (_pos + _ring_off).round()
	_ring.rotation = _ring_rot * 0.35
	if _ring_bounced:
		_ring.modulate.a = clampf(_ring.modulate.a - d * 1.6, 0.0, 1.0)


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
	finished.emit()
