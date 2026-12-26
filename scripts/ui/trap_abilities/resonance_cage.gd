# CELA DUCHÓW (Klatka rezonansu): dym owija najsilniejszego stwora, zielona smuga wciąga go do celi nad pułapką, a w
# środku mała sylwetka tłucze się o pręty. Kratki pod celą = sekundy do wyjścia (ze snapshotu). Potem drzwi odskakują,
# smuga niesie stwora na wolny pierścień i pasek nad głową pokazuje, ile życia mu ubyło.
# Oddany, zanim cela się zamknie (nikogo innego nie ma na sali): dym od razu go wypuszcza.
# Taśmy i czasy: data/trap_ability_fx/resonance_cage.json.
extends "res://scripts/ui/trap_abilities/_base.gd"

const DRAIN := "ability:spirit_cell"

var _held := {}  # id stwora → ile sekund siedzi
var _cell: Control = null  # pętla celi; null = nie stoi
var _count: Control = null
var _intro: Array[Node] = []  # smuga i zamykanie, dopóki cela nie stoi
var _closing := false
var _turn := 0
var _seen_after := 0.0  # po tylu sekundach od powrotu widać stwora


func play_cast(ctx: RefCounted) -> void:
	if ctx.targets.is_empty():
		return
	_turn += 1
	var turn := _turn
	var prey: Dictionary = ctx.targets[0]
	var center: Vector2 = ctx.trap_at()["center"]
	var feet: Vector2 = prey["feet"]
	ctx.tape("grab", feet)
	var hold := Figure.new()
	hold.wall = ctx.hub.wall
	hold.victim = int(prey["id"])
	hold.left = 0.0 if ctx.still else _cover_s(ctx)
	ctx.add(hold)
	var stands := is_instance_valid(_cell)
	_closing = not stands
	var from := feet - Vector2(0, ctx.param("wisp_from_feet_y"))
	_intro = [_streak(ctx, from, center, ctx.param("wisp_delay_s"))]
	if not stands and not ctx.still:
		_intro.append(ctx.tape("open", center, {"backward": true, "delay": ctx.param("close_delay_s")}))
	await ctx.wait(_cover_s(ctx))
	ctx.impact()
	await ctx.wait(ctx.param("cell_delay_s") - _cover_s(ctx))
	if turn == _turn:
		_closing = false
		if not _held.is_empty():
			_stand(ctx)


func on_event(ctx: RefCounted, name: StringName, p: Dictionary) -> void:
	match name:
		&"creature_jailed":
			_held[int(p["victim"])] = float(p["duration_s"])
		&"creature_released":
			_release(ctx, int(p["victim"]), int(p["ring"]))
		&"trap_hit":
			if str(p["effect"]) == DRAIN:
				var bar := Loss.new()
				bar.ctx = ctx
				bar.hit = p
				bar.delay = _seen_after
				ctx.add(bar)


## Wczytany zapis: ktoś siedzi, a zdarzenia nie było – cela stoi od razu.
func sync(ctx: RefCounted, _m: Dictionary) -> void:
	if _closing or is_instance_valid(_cell):
		return
	for j: Dictionary in ctx.snap.get("jailed", []):
		if int(j["machine"]) == ctx.machine and not _held.has(int(j["victim"]["id"])):
			_held[int(j["victim"]["id"])] = maxf(1.0, float(j["left_s"]))
			_stand(ctx)


func _stand(ctx: RefCounted) -> void:
	var me: Dictionary = ctx.trap_at()
	if me.is_empty() or is_instance_valid(_cell):
		return
	_cell = ctx.tape("cell", me["center"], {"loop": true})
	var c := Count.new()
	c.ctx = ctx
	c.held = _held
	c.position = me["center"] + Vector2(0, ctx.param("count_down"))
	_count = c
	ctx.add(c)


func _release(ctx: RefCounted, id: int, ring: int) -> void:
	_held.erase(id)
	var me: Dictionary = ctx.trap_at()
	if me.is_empty() or ring < 0:
		return
	var feet: Vector2 = ctx.ring_feet(ring)
	var grab_at: float = ctx.param("early_grab_delay_s")
	var veil := Figure.new()
	if is_instance_valid(_cell):
		grab_at = ctx.param("back_grab_delay_s")
		if _held.is_empty():
			_cell.queue_free()
			_count.queue_free()
			ctx.tape("open", me["center"])
		_streak(ctx, me["center"], feet - Vector2(0, ctx.param("wisp_from_feet_y")), ctx.param("back_wisp_delay_s"))
	else:
		_turn += 1
		_closing = false
		veil.wait = 0.0 if ctx.still else _cover_s(ctx)
		for n in _intro:
			if is_instance_valid(n):
				n.queue_free()
	_intro = []
	ctx.tape("grab", feet, {"backward": true, "delay": grab_at})
	_seen_after = 0.0 if ctx.still else grab_at + ctx.param("back_show_s")
	veil.wall = ctx.hub.wall
	veil.victim = id
	veil.hide_it = true
	veil.left = _seen_after
	ctx.add(veil)


## Klatka, w której dym zasłania całego stwora.
static func _cover_s(ctx: RefCounted) -> float:
	var c: Dictionary = ctx.cfg["tapes"]["grab"]
	return float(c["hit_frame"]) / float(c["fps"])


## Smuga: kłęby jeden za drugim po łuku, głowa największa, ogon rzednie; wyrasta z `from` i cała wsiąka w `to`.
static func _streak(ctx: RefCounted, from: Vector2, to: Vector2, delay: float) -> Control:
	var c: Dictionary = ctx.cfg["tapes"]["wisp"]
	var tex := load(str(c["texture"])) as Texture2D
	var size := Vector2(float(c["frame_w"]), float(c["frame_h"]))
	var frames := int(c["frames"])
	var way := maxf(from.distance_to(to), 1.0)
	var tail: float = way if ctx.still else minf(way * 0.8, ctx.param("tail_px"))
	var n := maxi(2, int(tail / maxf(1.0, ctx.param("tail_step_px", 1.0))))
	var mid := (from + to) * 0.5 - Vector2(0, ctx.param("wisp_arc"))
	return ctx.paint(ctx.param("wisp_s"), func(ci: Control, u: float) -> void:
		var head := way if ctx.still else (way + tail) * u
		for i in range(n - 1, -1, -1):
			var k := (head - tail * i / n) / way
			if k < 0.0 or k > 1.0:
				continue
			var at := from.lerp(mid, k).lerp(mid.lerp(to, k), k)
			at.y += sin(k * TAU * 2.0) * float(ctx.param("wisp_wave"))
			ci.draw_texture_rect_region(tex, Rect2(ctx.snapped2(at) - size * 0.5, size),
				Rect2(Vector2(size.x * (i * frames / n), 0), size)), "over", delay)


## Figura stwora schowana albo zatrzymana na `left` sekund. Zatrzymana: logika już go zabrała, a stoi, aż zakryje go
## dym. Schowana (hide_it): wrócił, ale widać go dopiero z dymu – bez spadku ze Zsypu; `wait` = tyle jeszcze stoi, bo
## dym go dopiero zakrywa.
class Figure:
	extends Control

	var wall: WallView
	var victim := -1
	var left := 0.0
	var hide_it := false
	var wait := 0.0

	func _ready() -> void:
		if not hide_it and left > 0.0:
			wall.keep[victim] = true

	func _process(delta: float) -> void:
		left -= delta
		wait -= delta
		if left <= 0.0:
			queue_free()
		elif hide_it and wait <= 0.0 and _damned() != null:
			_damned().visible = false

	func _exit_tree() -> void:
		if not is_instance_valid(wall):
			return
		if not hide_it:
			wall.keep.erase(victim)
		elif _damned() != null and not _damned().visible:
			_damned().visible = true
			_damned().play_fall(_damned().position)  # od razu na miejscu, samo przysiadnięcie

	func _damned() -> Damned:
		for c in wall.get_children():
			if c is Damned and (c as Damned).victim_id == victim and not c.is_queued_for_deletion():
				return c
		return null


## Kratki sekund pod celą: pełne = tyle jeszcze siedzi (przy dwóch – ten, który wyjdzie pierwszy).
## Czas minął, a wszystkie pierścienie są zajęte: kratki migają – czeka na wolne miejsce.
class Count:
	extends Control

	const PIP := Vector2(10, 8)
	const GAP := 2.0
	const EDGE := 2.0
	const BLINK := 3.0

	var ctx: RefCounted
	var _t := 0.0
	var held := {}

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		queue_redraw()

	func _draw() -> void:
		var left := INF
		var total := 0.0
		for j: Dictionary in ctx.snap.get("jailed", []):
			var id := int(j["victim"]["id"])
			if int(j["machine"]) == ctx.machine and float(j["left_s"]) < left:
				left = float(j["left_s"])
				total = float(held.get(id, left))
		var n := ceili(total)
		if n <= 0:
			return
		var w := n * (PIP.x + GAP) - GAP
		var from := Vector2(-snappedf(w * 0.5, 2.0), 0)
		draw_rect(Rect2(from, Vector2(w, PIP.y)).grow(EDGE * 2.0), Pal.VOID)
		draw_rect(Rect2(from, Vector2(w, PIP.y)).grow(EDGE), Pal.STEEL_DARK)
		for i in n:
			var r := Rect2(from + Vector2(i * (PIP.x + GAP), 0), PIP)
			draw_rect(r, Pal.VOID)
			if left <= 0.0:
				draw_rect(r, Pal.GRACE if not ctx.still and int(_t * BLINK) % 2 == 0 else Pal.GRACE_DARK)
				continue
			var part := snappedf(PIP.x * clampf(left - i, 0.0, 1.0), 2.0)
			draw_rect(Rect2(r.position, Vector2(part, PIP.y)), Pal.GRACE)


## Pasek nad oddanym stworem: było (jasny kawałek miga), zostało (czerwony).
class Loss:
	extends Control

	const BAR := Vector2(84, 10)
	const EDGE := 2.0
	const UP := 14.0
	const NO_FIG := 110.0  # zginął przy powrocie, figury nie ma
	const BLINK := 8.0

	var ctx: RefCounted
	var hit := {}
	var delay := 0.0

	var _t := 0.0
	var _at := Vector2.INF

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		if _t > delay + ctx.param("loss_s"):
			queue_free()
		queue_redraw()

	func _draw() -> void:
		if _t < delay:
			return
		var v: Dictionary = ctx.victim_at(int(hit["victim"]))
		if not v.is_empty():
			_at = v["head"]
		elif _at == Vector2.INF:
			_at = ctx.ring_feet(int(hit["ring"])) - Vector2(0, NO_FIG)
		var top := maxf(float(hit["hp_max"]), 1.0)
		var now := BAR.x * clampf(float(hit["hp"]) / top, 0.0, 1.0)
		var was := BAR.x * clampf((float(hit["hp"]) + float(hit["damage"])) / top, 0.0, 1.0)
		var from: Vector2 = ctx.snapped2(_at - Vector2(BAR.x * 0.5, UP + BAR.y))
		draw_rect(Rect2(from, BAR).grow(EDGE * 2.0), Pal.VOID)
		draw_rect(Rect2(from, BAR).grow(EDGE), Pal.STEEL_DARK)
		draw_rect(Rect2(from, BAR), Pal.VOID)
		draw_rect(Rect2(from, Vector2(snappedf(now, 2.0), BAR.y)), Pal.ALARM)
		var u: float = (_t - delay) / maxf(ctx.param("loss_s"), 0.01)
		if ctx.still or u < 0.3 or u < 0.7 and int(_t * BLINK) % 2 == 0:
			draw_rect(Rect2(from + Vector2(snappedf(now, 2.0), 0), Vector2(snappedf(was - now, 2.0), BAR.y)), Pal.BONE)
