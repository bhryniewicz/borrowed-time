# GŁUCHY DZWON (Dzwonnica egzorcyzmów): dzwon wyrasta z pułapki i bije raz – w chwili uderzenia drży obraz, a po
# posadzce rozchodzą się szare kręgi. Stwór, do którego doszło czoło fali, ma głowę w kleszczach drgań: łuki dygoczą
# przez cały czas ogłuszenia (ze snapshotu) i pękają dokładnie na jego koniec.
# Taśmy i czasy: data/trap_ability_fx/exorcism_bell.json.
extends "res://scripts/ui/trap_abilities/_base.gd"

const FLOOR_FLAT := 2.0  # posadzka w skrócie: droga w pionie liczy się podwójnie (kręgi 2:1)
const RING_PX := 4.0
const RING_STEPS := 6  # odcinków na łuk
const RING_GAPS: Array[float] = [0.0, 26.0, 64.0]  # o ile px za czołem biegną kolejne kręgi
const RING_ARC := 44.0  # długość łuku między przerwami


func play_cast(ctx: RefCounted) -> void:
	var at: Vector2 = ctx.trap_at()["center"]
	ctx.tape("cast", at - Vector2(0, ctx.param("cast_up")), {"speed": ctx.param("cast_speed", 1.0)})
	await ctx.wait(_strike_s(ctx))
	ctx.tape("wave", _wave_at(ctx, at), {"speed": ctx.param("wave_speed", 1.0)})
	if not ctx.still:
		ctx.paint(ctx.param("far_to") / ctx.param("front_px_s", 1.0), _far.bind(ctx, _wave_at(ctx, at)), "under")
	ctx.impact()
	ctx.shake(int(ctx.param("shake_px")), int(ctx.param("shake_frames")))


func on_event(ctx: RefCounted, name: StringName, p: Dictionary) -> void:
	if name != &"creature_status" or str(p["status"]) != "stun":
		return
	var id := int(p["victim"])
	var v: Dictionary = ctx.victim_at(id)
	var me: Dictionary = ctx.trap_at()
	if v.is_empty() or me.is_empty():
		return
	var way: Vector2 = (v["feet"] as Vector2) - _wave_at(ctx, me["center"])
	way.y *= FLOOR_FLAT
	var d := Daze.new()
	d.ctx = ctx
	d.victim = id
	d.delay = 0.0 if ctx.still else _strike_s(ctx) + way.length() / maxf(1.0, ctx.param("front_px_s", 1.0))
	var down: float = ctx.param("daze_down")
	if bool(v["boss"]):
		d.zoom = ctx.param("boss_zoom", 1.0)
		down = ctx.param("boss_down")
	ctx.add(d, "over")
	ctx.follow_victim(d, id, {"at": "head", "offset": Vector2(0, down), "status": "stun"})


## Dalekie kręgi: przejmują falę od taśmy i niosą ją po całej sali; im dalej, tym więcej przerw i ciemniejsza stal.
static func _far(ci: Control, u: float, ctx: RefCounted, at: Vector2) -> void:
	var field: Rect2 = ctx.field()
	var part := clampf(u, 0.0, 1.0)
	for k in RING_GAPS.size():
		var r: float = ctx.param("far_to") * u - RING_GAPS[k]
		if r < ctx.param("far_from"):
			continue
		var tint := Pal.STEEL if k == 0 and part < 0.75 else Pal.STEEL_DARK
		var arcs := int(TAU * r / RING_ARC)
		for arc in arcs:
			if (arc * 7 + k * 3) % 10 < int(part * 9.0):
				continue
			var line := PackedVector2Array()
			for i in RING_STEPS + 1:
				var p := at + Vector2.from_angle(TAU * (arc + 0.92 * i / RING_STEPS) / arcs) * (r + RING_PX * (arc % 2)) \
					/ Vector2(1.0, FLOOR_FLAT)
				if field.has_point(p):
					line.append(p)
			if line.size() > 1:
				ci.draw_polyline(line, Pal.VOID, RING_PX + 4.0, true)
				ci.draw_polyline(line, tint, RING_PX, true)


## Od odpalenia do klatki uderzenia serca dzwonu.
static func _strike_s(ctx: RefCounted) -> float:
	var c: Dictionary = ctx.cfg["tapes"]["cast"]
	return float(c["hit_frame"]) / (float(c["fps"]) * ctx.param("cast_speed", 1.0))


static func _wave_at(ctx: RefCounted, center: Vector2) -> Vector2:
	return center + Vector2(0, ctx.param("wave_down"))


## Łuki drgań na głowie stwora: klatki daze_from…daze_to w kółko, reszta taśmy (pęknięcie) na ostatnią chwilę stanu.
class Daze:
	extends Control

	const PULSE_PX := 2.0

	var ctx: RefCounted
	var victim := -1
	var delay := 0.0
	var zoom := 1.0

	var _tex: Texture2D
	var _c := {}
	var _t := 0.0
	var _left := INF

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		_c = ctx.cfg["tapes"]["hit"]
		_tex = load(str(_c["texture"])) as Texture2D

	func _process(delta: float) -> void:
		_t += delta
		for s: Dictionary in ctx.victim_json(victim).get("statuses", []):
			if str(s["id"]) == "stun":
				_left = float(s["left_s"])
		queue_redraw()

	func _frame() -> int:
		if ctx.still:
			return int(_c["still"])
		var from := int(ctx.param("daze_from"))
		var to := int(ctx.param("daze_to"))
		var tail := int(_c["frames"]) - 1 - to
		var broken := tail - int(_left * float(_c["fps"]))
		if broken > 0:
			return mini(to + broken, int(_c["frames"]) - 1)
		return from + int((_t - delay) * ctx.param("daze_fps", 1.0)) % (to - from + 1)

	func _draw() -> void:
		if _t < delay or _tex == null:
			return
		var size := Vector2(float(_c["frame_w"]), _tex.get_height())
		var a: Array = _c["anchor"]
		var jolt := 0.0 if ctx.still else PULSE_PX * (int(_t * float(_c["fps"])) % 2)
		draw_texture_rect_region(_tex, Rect2(Vector2(jolt - float(a[0]) * zoom, -float(a[1]) * zoom), size * zoom),
			Rect2(Vector2(_frame() * size.x, 0), size))
