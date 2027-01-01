# SOLNY ODRZUT (Pompa solna): strumień soli bije z dyszy w posadzkę, od Maszyny rozchodzi się po niej wał soli aż do
# brzegu zasięgu (`range_px`; bez dróg – całe pole) i nigdy poza niego. Gdy wał dobiega, każdy trafiony
# odjeżdża w tył, zostawia w soli ślady poślizgu i wraca krokami
# na swoje miejsce dokładnie tak długo, jak długo idzie od nowa (creature_pushed.walk_s; boss krócej) – póki jest
# cofnięty, nie bije. Na drodze cofa go logika, a poślizg rysuje WallView: tu zostają tylko ślady od starego miejsca
# do nowego. Na posadzce zostaje kruszejący biały nalot.
# Wał i nalot: shaders/salt_wave.gdshader. Taśmy i czasy: data/trap_ability_fx/salt_pump.json.
extends "res://scripts/ui/trap_abilities/_base.gd"

const RoomLayout := preload("res://scripts/systems/room_layout.gd")

const CHIPS := 14

var _shoves := {}  # id stwora → Shove


func play_cast(ctx: RefCounted) -> void:
	ctx.tape("cast", ctx.trap_at()["muzzle"])
	var w := Wave.new()
	w.setup(ctx, _reach(ctx), _center(ctx))
	ctx.add(w, "under")
	var ids: Array = ctx.payload.get("targets", [])
	await ctx.wait(_hit_s(ctx))
	var hit: Array[Dictionary] = []  # dopiero teraz: stwór, który zamknął tłum, w chwili odpalenia nie miał figury
	for id: Variant in ids:
		var g: Dictionary = ctx.victim_at(int(id))
		if not g.is_empty():
			hit.append(g)
	ctx.impact()
	ctx.shake(int(ctx.param("shake_px")), int(ctx.param("shake_frames")))
	for t in hit:
		ctx.paint(ctx.param("spray_s", 0.4), _spray.bind(ctx, t), "over")


func on_event(ctx: RefCounted, name: StringName, p: Dictionary) -> void:
	if name != &"creature_pushed":
		return
	var id := int(p["victim"])
	if is_instance_valid(_shoves.get(id)):
		(_shoves[id] as Node).free()  # nowy odrzut zastępuje poprzedni
	var s := Shove.new()
	s.ctx = ctx
	s.victim = id
	s.find = _body_of.bind(ctx, id)
	s.feet = ctx.ring_feet(int(p["ring"]))
	var was: Dictionary = ctx.victim_at(id)  # figura stoi jeszcze tam, skąd ją odrzuca
	s.road = RoomLayout.on()
	if s.road and not was.is_empty():
		s.from = was["feet"]
		s.delay = _arrive_s(ctx, was["feet"])
		ctx.hub.wall.delay_slide(id, s.delay)
	else:
		s.delay = 0.0 if ctx.still else _hit_s(ctx)
	s.walk_s = float(p["walk_s"])
	_shoves[id] = s
	ctx.add(s, "under")


## Od odpalenia do chwili, w której wał dobiega do brzegu zasięgu.
static func _hit_s(ctx: RefCounted) -> float:
	return ctx.param("wave_delay_s") + ctx.param("wave_s")


## Chwila, w której wał dosięga punktu.
static func _arrive_s(ctx: RefCounted, at: Vector2) -> float:
	if ctx.still:
		return 0.0
	var u := clampf(at.distance_to(_center(ctx)) / _reach(ctx), 0.0, 1.0)
	return ctx.param("wave_delay_s") + ctx.param("wave_s") * (1.0 - sqrt(1.0 - u))


static func _reach(ctx: RefCounted) -> float:
	var far := float(ctx.machine_json().get("range_px", 0.0))
	return far if far > 0.0 else (ctx.field() as Rect2).size.x * 0.5


## Środek koła zasięgu = gniazdo.
static func _center(ctx: RefCounted) -> Vector2:
	return ctx.trap_at()["feet"]


## Rama nie ma przesuwania stwora: bierzemy jego węzeł `_body` (pierwsze dziecko figury). Przesunięcie ciała figura
## sama traktuje jak lot ze Zsypu i nie macha wtedy łapami; kotwice efektów (victim_box) zostają na pierścieniu.
static func _body_of(ctx: RefCounted, id: int) -> Control:
	var wall: Control = ctx.hub.wall
	if wall.is_boss(id):
		return wall.get_tree().get_first_node_in_group(BossFigure.GROUP).get_child(0) as Control
	var d: Damned = wall.figure(id)
	return d.get_child(0) as Control if d != null else null


## Bryzg soli na stworze: grudki lecą w tył i w górę, potem opadają.
static func _spray(ci: Control, u: float, ctx: RefCounted, t: Dictionary) -> void:
	var r: Rect2 = t["rect"]
	var from: Vector2 = t["feet"] - Vector2(0, r.size.y * 0.25)
	var far: float = ctx.param("spray_px")
	for i in CHIPS:
		var side := (float(i) / (CHIPS - 1) - 0.5) * 2.0
		var lift := 0.35 + 0.95 * float(i * 7 % 5) / 4.0
		var low := 14.0 * float(i * 3 % 4) / 3.0
		var d := Vector2(side * (r.size.x * 0.4 + far * 0.7 * u), low + (-far * 3.0 * u + far * 2.6 * u * u) * lift)
		var px := 6.0 if u < 0.6 and i % 3 != 0 else 4.0
		var at: Vector2 = ctx.snapped2(from + d)
		ci.draw_rect(Rect2(at + Vector2(-2, 2), Vector2(px, px)), Pal.STEEL_DARK)  # cień grudki zamiast obrysu
		ci.draw_rect(Rect2(at, Vector2(px, px - 2.0)), Pal.BONE if i % 2 == 0 else Pal.STEEL)


## Wał soli na posadzce: biegnie, opada przy brzegu, potem kruszeje nalot.
class Wave:
	extends ColorRect

	const SHADER := preload("res://shaders/salt_wave.gdshader")
	const FALL_S := 0.28  # wał opada na brzegu
	const STILL_FRONT := 0.72  # „Ogranicz ruch”: jedna klatka

	var ctx: RefCounted

	var _far := 0.0
	var _t := 0.0
	var _mat := ShaderMaterial.new()

	func setup(p_ctx: RefCounted, far: float, center: Vector2) -> void:
		ctx = p_ctx
		_far = far
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		size = Vector2.ONE * far * 2.0
		position = center - size * 0.5
		material = _mat
		_mat.shader = SHADER
		for row: Array in [[&"rect_px", size], [&"radius", far], [&"edge", Pal.VOID], [&"low", Pal.STEEL_DARK],
				[&"mid", Pal.STEEL], [&"high", Pal.BONE], [&"height", ctx.param("wave_h_px")]]:
			_mat.set_shader_parameter(row[0], row[1])
		_apply()

	func _process(delta: float) -> void:
		_t += delta
		if _t >= ctx.param("wave_delay_s") + ctx.param("wave_s") + ctx.param("crust_s"):
			queue_free()
		_apply()

	func _apply() -> void:
		var run := clampf((_t - ctx.param("wave_delay_s")) / ctx.param("wave_s"), 0.0, 1.0)
		var after: float = _t - ctx.param("wave_delay_s") - ctx.param("wave_s")
		var part := 1.0 - (1.0 - run) * (1.0 - run)
		_mat.set_shader_parameter(&"front", _far * (STILL_FRONT if ctx.still else part))
		_mat.set_shader_parameter(&"power", 1.0 if ctx.still else
			minf(run * 6.0, 1.0) * clampf(1.0 - maxf(after, 0.0) / FALL_S, 0.0, 1.0))
		_mat.set_shader_parameter(&"crust", 1.0 - clampf(after / ctx.param("crust_s"), 0.0, 1.0))


## Odrzut jednego stwora: poślizg w tył, powrót krokami; pod nim ślady stóp wyżłobione w soli.
class Shove:
	extends Control

	const GROOVE := 14.0  # rozstaw śladów od środka
	const GROOVE_W := 8.0
	const GROOVE_STEP := 6.0
	const LATE_S := 1.0  # spowolniony idzie dłużej, niż mówi walk_s – czeka na końcu śladu
	const LAST := 0.12  # część drogi, na której czeka

	var ctx: RefCounted
	var victim := -1
	var body: Control
	var find: Callable  # figura nowego stwora powstaje dopiero w następnej klatce
	var feet := Vector2.ZERO
	var road := false
	var from := Vector2.INF  # droga: skąd odrzucony
	var walk_s := 1.0
	var delay := 0.0

	var _t := 0.0
	var _back := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _exit_tree() -> void:
		if is_instance_valid(body) and not road:
			body.position.y = 0.0

	func _process(delta: float) -> void:
		_t += delta
		if _t < delay:
			return
		if road:
			if from == Vector2.INF or _t >= walk_s:
				queue_free()
			queue_redraw()
			return
		if body == null:
			body = find.call()
		if not is_instance_valid(body) or ctx.victim_at(victim).is_empty():
			queue_free()
			return
		if ctx.hub.wall.is_boss(victim):
			feet = ctx.victim_at(victim)["feet"]
		var walking := bool(ctx.victim_json(victim).get("walking", false))
		if _t >= walk_s and (not walking or _t >= walk_s + LATE_S):
			queue_free()
			return
		var far: float = ctx.param("back_px")
		var slide: float = ctx.param("slide_s", 0.25)
		var u := (_t - delay) / slide
		var hop := 0.0
		if ctx.still:
			_back = far
		elif u < 1.0:
			_back = far * (1.0 - pow(1.0 - u, 3.0))
		else:
			var step: float = ctx.param("step_s", 0.3)
			var steps := maxf(1.0, floorf((walk_s - delay - slide) / step))
			var k := clampf((_t - delay - slide) / (walk_s - delay - slide), 0.0, 1.0) * steps
			var part := fposmod(k, 1.0)
			_back = far * maxf(1.0 - (floorf(k) + smoothstep(0.35, 0.85, part)) / steps, LAST if walking else 0.0)
			hop = ctx.param("hop_px") if part > 0.35 and part < 0.85 else 0.0
		body.position.y = -snappedf(_back + hop, 2.0)
		queue_redraw()

	func _draw() -> void:
		if road:
			_draw_road()
			return
		if _t < delay or not is_instance_valid(body):
			return
		var far: float = ctx.param("back_px")
		var top := far if _t > delay + ctx.param("slide_s") else _back
		var fade := clampf((walk_s - _t) / 0.4, 0.0, 1.0)
		var rows := int(top / GROOVE_STEP * (1.0 if fade > 0.5 else 0.5))
		for side: float in [-1.0, 1.0]:
			for i in rows:
				var wobble := 2.0 * float((i * 3 + victim + int(side)) % 3 - 1)
				var at: Vector2 = ctx.snapped2(feet + Vector2(side * GROOVE + wobble, -i * GROOVE_STEP))
				var w := GROOVE_W + 2.0 * float((i + victim) % 3)
				draw_rect(Rect2(at - Vector2(w * 0.5, 0), Vector2(w, 4)), Pal.VOID_2)
				draw_rect(Rect2(at + Vector2(-w * 0.5 if i % 2 == 0 else w * 0.5, 2), Vector2(4, 2)), Pal.STEEL_DARK)

	## Dwie bruzdy od miejsca, w którym stał, do tego, w które go cofnęło.
	func _draw_road() -> void:
		if _t < delay or from == Vector2.INF:
			return
		var way := feet - from
		var fade := clampf((walk_s - _t) / 0.4, 0.0, 1.0)
		var reach := 1.0 if ctx.still else clampf((_t - delay) / maxf(ctx.param("slide_s", 0.25), 0.01), 0.0, 1.0)
		var n := int(way.length() * reach / GROOVE_STEP * (1.0 if fade > 0.5 else 0.5))
		var across := way.normalized().orthogonal() * Vector2(GROOVE, GROOVE * 0.5)
		for side: float in [-1.0, 1.0]:
			for i in n:
				var at: Vector2 = ctx.snapped2(from + way.normalized() * i * GROOVE_STEP + across * side)
				var w := GROOVE_W + 2.0 * float((i + victim) % 3)
				draw_rect(Rect2(at - Vector2(w * 0.5, 0), Vector2(w, 4)), Pal.VOID_2)
				draw_rect(Rect2(at + Vector2(-w * 0.5 if i % 2 == 0 else w * 0.5, 2), Vector2(4, 2)), Pal.STEEL_DARK)
