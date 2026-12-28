# Przejście między salami (25.12.2026, zdarzenie `room_transition`): krata w drzwiach po stronie `dir` idzie w górę,
# stara sala wyjeżdża, nowa wjeżdża od tej strony (między nimi pas muru z portalem), krata opada za plecami i unosi się
# kurz. Świat i pułapki nie ruszają się naprawdę – shader przesuwa żywy obraz pola (shaders/room_slide.gdshader),
# więc układ, klikalność i drgania zostają na swoich miejscach. Panel automatu stoi.
# Nic nie wstrzymuje: piasek leci. Klik w pole albo start fali ucina ruch. „Ogranicz ruch”: samo ściemnienie.
# Dziecko FieldClip nad światem; współrzędne = PlayField.
extends Control

const TAPES := preload("res://scripts/ui/transitions/_tapes.gd")
const SHADER := preload("res://shaders/room_slide.gdshader")
## Części czasu przejścia: do tej chwili krata się otwiera, do tej jedzie sala, potem krata opada.
const OPEN := 0.24
const SLIDE := 0.84
const TAIL_S := 0.39  # po przejściu: opada kurz, brama znika (nic już nie zasłania ani nie łapie myszy)
const DOOR_OUT_S := 0.14
const FADE_S := 0.12  # „Ogranicz ruch”: w każdą stronę
const DOOR_Y := 390.0
const TOP_DOOR_Y := 104.0
const DUST_Y := 330.0
const BUMP: Array[float] = [5.0, -3.0, 2.0]  # szarpnięcie po zatrzymaniu, px na klatki 1/40 s
const BUMP_S := 0.025
const WAY := {"left": Vector2.LEFT, "right": Vector2.RIGHT, "up": Vector2.UP, "down": Vector2.DOWN}
const DOOR := {"left": "side", "right": "side", "up": "top", "down": "bottom"}
const BACK := {"left": "right", "right": "left", "up": "down", "down": "up"}
const P := "trans_room_doors_"
const SOUND_OPEN := "trans_room_gate_open"
const SOUND_SLAM := "trans_room_gate_slam"
const IDS: Array[StringName] = [&"trans_room_doors_side_open", &"trans_room_doors_side_close",
	&"trans_room_doors_top_open", &"trans_room_doors_top_close", &"trans_room_doors_bottom_open",
	&"trans_room_doors_bottom_close", &"trans_room_doors_wall_v", &"trans_room_doors_wall_v_tile",
	&"trans_room_doors_wall_h", &"trans_room_doors_dust_v", &"trans_room_doors_dust_h"]

var under := 0.0  # px pola schowane pod brzegiem panelu
var inset := 0.0  # rama pola: tyle px z brzegu to nie świat
var tapes := TAPES.new(IDS)

var _t := -1.0
var _s := 0.5
var _dir := "right"
var _dim := false
var _landed := false
var _slide := ColorRect.new()
var _fx := Control.new()
var _mat := ShaderMaterial.new()


func _ready() -> void:
	name = "RoomTransition"
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mat.shader = SHADER
	_slide.material = _mat
	add_child(_slide)
	add_child(_fx)
	for c: Control in [_slide, _fx]:
		c.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_fx.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_fx.draw.connect(_draw_fx)
	hide()
	EventBus.quit_requested.connect(func(_p: Dictionary) -> void: tapes.release())


func _exit_tree() -> void:
	tapes.release_later()


## Zdarzenie `room_transition`.
func play(p: Dictionary) -> void:
	finish()
	_dir = str(p.get("dir", "right"))
	_s = float(p.get("seconds", 0.0))
	if not WAY.has(_dir) or _s <= 0.0:
		return
	_dim = Settings.reduce_motion
	if not _dim:
		tapes.prepare()
		tapes.take()
		AudioHub.play(SOUND_OPEN)
	_t = 0.0
	_landed = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE if _dim else Control.MOUSE_FILTER_STOP
	show()
	_apply()


func active() -> bool:
	return _t >= 0.0


## Od razu stan końcowy (klik, start fali, nowe życie).
func finish() -> void:
	_t = -1.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	hide()


func _gui_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and (e as InputEventMouseButton).pressed:
		accept_event()
		finish()


func _process(delta: float) -> void:
	if not active() or GameAPI.menu_open:
		return
	_t += delta
	if _t >= (FADE_S * 2.0 if _dim else _s + TAIL_S):
		finish()
		return
	_apply()


## Sala bez zapasu pod panelem.
func _room() -> Vector2:
	return Vector2(size.x - under, size.y)


## Droga sali 0…1 (rusza i staje miękko).
func _way() -> float:
	var u := clampf((_t / _s - OPEN) / (SLIDE - OPEN), 0.0, 1.0)
	return u * u * (3.0 - 2.0 * u)


func _pitch() -> Vector2:
	var wall := Vector2(tapes.size_of(&"trans_room_doors_wall_v").x, tapes.size_of(&"trans_room_doors_wall_h").y)
	return (_room() + wall) * (WAY[_dir] as Vector2)


## Lewy górny róg starej sali; nowa stoi o `_pitch()` dalej.
func _old_at() -> Vector2:
	var at := -_pitch() * _way()
	var i := int((_t - _s * SLIDE) / BUMP_S)
	if _t >= _s * SLIDE and i < BUMP.size():
		at -= (WAY[_dir] as Vector2) * BUMP[i]
	return at.round()


func _apply() -> void:
	_fx.queue_redraw()
	if _dim:
		_slide.hide()
		return
	var moving := _t < _s * SLIDE + BUMP_S * BUMP.size()
	_slide.visible = moving
	if moving:
		_mat.set_shader_parameter(&"rect_size", size)
		_mat.set_shader_parameter(&"room", _room())
		_mat.set_shader_parameter(&"pos_old", _old_at())
		_mat.set_shader_parameter(&"pos_new", _old_at() + _pitch())
		_mat.set_shader_parameter(&"inner", Vector4(inset, inset, size.x - 1.0, size.y - inset - 1.0))
	if _t >= _s * SLIDE and not _landed:
		_landed = true
		AudioHub.play(SOUND_SLAM)
	if _t >= _s:
		mouse_filter = Control.MOUSE_FILTER_IGNORE


func _draw_fx() -> void:
	if not active():
		return
	if _dim:
		var a := clampf(1.0 - absf(_t / FADE_S - 1.0), 0.0, 1.0)
		_fx.draw_rect(Rect2(Vector2.ZERO, size), Color(Pal.VOID_DEEP, a))
		return
	var old := _old_at()
	var new := old + _pitch()
	if _t < _s * SLIDE:
		_door(_dir, "open", old, _t / (_s * OPEN))
	_wall(old)
	var shut := (_t - _s * SLIDE) / (_s * (1.0 - SLIDE))
	var left := _s + TAIL_S - _t
	if _way() > 0.0:
		_door(str(BACK[_dir]), "close", new, shut, clampf(left / DOOR_OUT_S, 0.0, 1.0))
	if _t >= _s * SLIDE:
		_dust(new)


## Brama w ścianie `side` sali o rogu `at`; `u` – postęp taśmy 0…1. Na koniec chowa się w mur.
func _door(side: String, what: String, at: Vector2, u: float, there := 1.0) -> void:
	var id := StringName(P + str(DOOR[side]) + "_" + what)
	var px := tapes.size_of(id)
	var r := _room()
	var pos := Vector2(roundf((r.x - px.x) * 0.5), TOP_DOOR_Y)
	match side:
		"right": pos = Vector2(r.x - px.x, DOOR_Y)
		"left": pos = Vector2(0, DOOR_Y)
		"down": pos.y = r.y - px.y
	# wsuwa się i chowa za krawędzią pola (górna: ku stropowi)
	pos += (WAY[side] as Vector2) * ((1.0 - there) * (px + Vector2(0, TOP_DOOR_Y if side == "up" else 0.0))).round()
	tapes.draw(_fx, id, at + pos, int(clampf(u, 0.0, 0.999) * tapes.frames(id)),
		Vector2(-1, 1) if side == "left" else Vector2.ONE)


func _wall(old: Vector2) -> void:
	var r := _room()
	if _dir == "left" or _dir == "right":
		var w := tapes.size_of(&"trans_room_doors_wall_v")
		var x := old.x + (r.x if _dir == "right" else -w.x)
		tapes.draw(_fx, &"trans_room_doors_wall_v", Vector2(x, 0))
		var y := w.y
		while y < r.y:
			tapes.draw(_fx, &"trans_room_doors_wall_v_tile", Vector2(x, y))
			y += tapes.size_of(&"trans_room_doors_wall_v_tile").y
		return
	var h := tapes.size_of(&"trans_room_doors_wall_h")
	var y := old.y + (r.y if _dir == "down" else -h.y)
	var x0 := roundf((r.x - h.x) * 0.5)  # portal w osi drzwi także na szerszym polu
	tapes.draw(_fx, &"trans_room_doors_wall_h", Vector2(x0, y))
	for i in range(1, ceili(size.x / h.x) + 1):
		tapes.draw(_fx, &"trans_room_doors_wall_h", Vector2(x0 + h.x * i, y), 0, Vector2(-1, 1))
		tapes.draw(_fx, &"trans_room_doors_wall_h", Vector2(x0 - h.x * i, y), 0, Vector2(-1, 1))


func _dust(new: Vector2) -> void:
	var side := _dir == "left" or _dir == "right"
	var id := &"trans_room_doors_dust_v" if side else &"trans_room_doors_dust_h"
	var f := int((_t - _s * SLIDE) * tapes.fps(id))
	if f >= tapes.frames(id):
		return
	var px := tapes.size_of(id)
	var r := _room()
	match _dir:
		"right": tapes.draw(_fx, id, new + Vector2(0, DUST_Y), f)
		"left": tapes.draw(_fx, id, new + Vector2(r.x - px.x, DUST_Y), f, Vector2(-1, 1))
		"up": tapes.draw(_fx, id, new + Vector2(roundf((r.x - px.x) * 0.5), r.y - px.y), f)
		"down": tapes.draw(_fx, id, new + Vector2(roundf((r.x - px.x) * 0.5), 0), f, Vector2(1, -1))
