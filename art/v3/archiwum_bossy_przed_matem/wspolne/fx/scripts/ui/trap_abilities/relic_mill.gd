# PANCERZ Z OPIŁKÓW (Młyn relikwii): młyn przyspiesza, opiłki lecą łukiem do sąsiadów i układają się na pułapkach
# w łuski z kolcami. Łuski stoją dokładnie tyle, ile wzmocnienie `armor` ze snapshotu (pod nimi znaczniki czasu),
# na ostatnie sekundy drżą i odpadają. Cios w pancerz błyska po łuskach, a kolce strzelają igłą w bijącego.
# Taśmy i czasy: data/trap_ability_fx/relic_mill.json.
extends "res://scripts/ui/trap_abilities/_base.gd"

const BUFF := "armor"
const THORNS := "ability:thorns"
const SPINS := 3


func play_cast(ctx: RefCounted) -> void:
	var me: Dictionary = ctx.trap_at()
	var goals: Array[Dictionary] = []
	for t: Dictionary in ctx.traps:
		if int(t["id"]) != ctx.machine:
			goals.append(t)
	ctx.tape("cast", me["feet"])
	_spin(ctx)
	var c: Dictionary = ctx.cfg["tapes"]["cast"]
	await ctx.wait(float(c["hit_frame"]) / float(c["fps"]))
	ctx.impact()
	_dress(ctx, ctx.machine)
	for t in goals:
		_send(ctx, me["center"], t)


## Kamień młyna robi kilka uderzeń pod rząd (sama taśma pracy, bez skutków).
func _spin(ctx: RefCounted) -> void:
	for i in SPINS:
		var v: MachineView = ctx.hub.floor_view.view(ctx.machine)
		if v == null or ctx.still:
			return
		v.strike()
		await ctx.wait(ctx.param("spin_step_s"))


## Dwa roje jeden za drugim; pierwszy przynosi łuski.
func _send(ctx: RefCounted, from: Vector2, goal: Dictionary) -> void:
	var to: Vector2 = goal["center"]
	var arc: float = ctx.param("fly_arc")
	var opts := {"flip": to.x < from.x}
	var first: Control = ctx.fly("fly", from, to, ctx.param("fly_s"), arc, opts)
	first.connect(&"arrived", _dress.bind(ctx, int(goal["id"])))
	if not ctx.still:
		ctx.fly("fly", from, to, ctx.param("fly_s"), arc * 0.5, opts.merged({"delay": ctx.param("fly_gap_s")}))


## Zakłada łuski; już założone (kolejne odpalenie albo drugi młyn) tylko błyskają i liczą czas od nowa.
func _dress(ctx: RefCounted, id: int) -> void:
	var key := "FilingsArmor%d" % id
	var old: Node = ctx.mid.get_node_or_null(key)
	if old != null and not old.is_queued_for_deletion() and not (old as Scales).falling:
		(old as Scales).glint()
		return
	if not Scales.has_buff(ctx, id):
		return
	if old != null:
		old.name = key + "Old"
	var s := Scales.new()
	s.name = key
	s.ctx = ctx
	s.machine = id
	ctx.add(s, "mid")
	ctx.follow_trap(s, id, {"at": "feet"})


## Łuski na jednej pułapce.
class Scales:
	extends Control

	const JOLT := 2.0
	const JOLT_S := 0.12
	## Rząd łuski: (od, szerokość), wysokość PX.
	const PIP_ROWS: Array[Vector2] = [Vector2(0, 12), Vector2(0, 12), Vector2(0, 12), Vector2(2, 8), Vector2(4, 4)]
	const PIP_STEP := 18.0
	const PX := 2.0

	var ctx: RefCounted
	var machine := -1
	var falling := false

	var _tex := {}
	var _t := 0.0
	var _left := 0.0
	var _total := 0.01
	var _jolt_t := INF

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	static func has_buff(p_ctx: RefCounted, id: int) -> bool:
		return left_s(p_ctx, id) > 0.0

	## Ile jeszcze trwa pancerz; 0 – nie ma go, pułapka zepsuta albo po walce.
	static func left_s(p_ctx: RefCounted, id: int) -> float:
		var m: Dictionary = p_ctx.machine_json(id)
		if bool(m.get("broken", false)) or Run.phase == null or not Run.phase.is_fighting():
			return 0.0
		for b: Dictionary in m.get("buffs", []):
			if str(b["id"]) == BUFF:
				return float(b["left_s"])
		return 0.0

	func _ready() -> void:
		for n: String in ["armor", "shed"]:
			_tex[n] = load(str(ctx.cfg["tapes"][n]["texture"]))
		_left = left_s(ctx, machine)
		_total = maxf(_total, _left)
		EventBus.trap_hit.connect(_on_trap_hit)
		EventBus.machine_hit.connect(_on_machine_hit)

	## Jeszcze raz błysk po łuskach.
	func glint() -> void:
		_t = minf(_t, ctx.param("glint_from") / float(ctx.cfg["tapes"]["armor"]["fps"]))

	func _on_machine_hit(p: Dictionary) -> void:
		if int(p["machine"]) == machine and not falling:
			_jolt_t = 0.0

	## Kolec z łusek w tego, kto bije.
	func _on_trap_hit(p: Dictionary) -> void:
		if falling or str(p.get("effect", "")) != THORNS or int(p.get("machine", -1)) != machine:
			return
		var v: Dictionary = ctx.victim_at(int(p.get("victim", -1)))
		if v.is_empty():
			return
		glint()
		var from: Vector2 = position - Vector2(0, ctx.param("thorn_up"))
		var to: Vector2 = v["chest"]
		var c: RefCounted = ctx
		ctx.paint(ctx.param("thorn_s"), func(ci: Control, u: float) -> void: _draw_thorn(ci, c, from, to, u), "over",
			0.0, 0.6)

	## Igła: ciemny obrys, stalowy trzon, jasny szpic; u celu odpryski.
	static func _draw_thorn(ci: Control, c: RefCounted, from: Vector2, to: Vector2, u: float) -> void:
		var dir := (to - from).normalized()
		var tip := from.lerp(to, minf(1.0, u / 0.6))
		if u <= 0.6:
			for pass_i in 2:
				for i in 9:
					var w := 4.0 if i < 3 else (6.0 if i < 6 else 8.0)
					var r := Rect2(c.snapped2(tip - dir * i * 5.0) - Vector2(w, w) * 0.5, Vector2(w, w))
					if pass_i == 0:
						ci.draw_rect(r.grow(PX), Pal.VOID)
					else:
						ci.draw_rect(r, Pal.BONE if i < 4 else Pal.STEEL)
			return
		var k := (u - 0.6) / 0.4
		for i in 6:
			var at: Vector2 = c.snapped2(to + Vector2.from_angle(TAU * i / 6.0 + 0.4) * (8.0 + 22.0 * k))
			ci.draw_rect(Rect2(at - Vector2(4, 4), Vector2(8, 8)), Pal.VOID)
			ci.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Pal.ALARM if i % 2 == 0 else Pal.BONE)

	func _process(delta: float) -> void:
		_t += delta
		_jolt_t += delta
		if falling:
			var c: Dictionary = ctx.cfg["tapes"]["shed"]
			if ctx.still or _t * float(c["fps"]) >= float(c["frames"]):
				queue_free()
		else:
			_left = left_s(ctx, machine)
			_total = maxf(_total, _left)
			if _left <= 0.0:
				falling = true
				_t = 0.0
		queue_redraw()

	func _draw() -> void:
		var tape := "shed" if falling else "armor"
		var c: Dictionary = ctx.cfg["tapes"][tape]
		var last := int(c["frames"]) - 1
		var f := int(c["still"]) if ctx.still else mini(int(_t * float(c["fps"])), last)
		var size := Vector2(float(c["frame_w"]), float(c["frame_h"]))
		var a: Array = c["anchor"]
		draw_texture_rect_region(_tex[tape], Rect2(Vector2(_shake() - float(a[0]), -float(a[1])), size),
			Rect2(Vector2(f * size.x, 0), size))
		if not falling:
			_draw_pips()

	func _shake() -> float:
		if ctx.still or falling:
			return 0.0
		if _jolt_t < JOLT_S:
			return JOLT if _jolt_t < JOLT_S * 0.5 else -JOLT
		if _left < ctx.param("warn_s"):
			return JOLT if int(_left / maxf(ctx.param("warn_step_s"), 0.01)) % 2 == 0 else 0.0
		return 0.0

	## Czas pancerza: łuski w rzędzie, ubywają od prawej.
	func _draw_pips() -> void:
		var n := int(ctx.param("pips"))
		var lit := ceili(n * _left / _total)
		for i in n:
			var from := Vector2((i - n * 0.5) * PIP_STEP + (PIP_STEP - 12.0) * 0.5, ctx.param("pips_down"))
			for pass_i in 2:
				for y in PIP_ROWS.size():
					var r := Rect2(from + Vector2(PIP_ROWS[y].x, y * PX), Vector2(PIP_ROWS[y].y, PX))
					if pass_i == 0:
						draw_rect(r.grow(PX), Pal.VOID)
					elif i < lit:
						draw_rect(r, Pal.BONE if y == 0 else Pal.STEEL)
					else:
						draw_rect(r, Pal.VOID_2)
