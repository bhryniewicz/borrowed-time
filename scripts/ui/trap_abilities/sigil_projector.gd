# ŁADUNEK SĄSIADÓW (Projektor sigili): po posadzce biegnie prąd do ładowanych pułapek, a na ich obudowach zapala się
# tyle lampek, ile zostało mocniejszych uderzeń (`charges` wzmocnienia `charged` ze snapshotu). Mocniejsze uderzenie
# tyle lampek, ile zostało mocniejszych uderzeń (`charges` wzmocnienia `charged`). Mocniejsze uderzenie
# Taśmy i czasy: data/trap_ability_fx/sigil_projector.json.
extends "res://scripts/ui/trap_abilities/_base.gd"

const BUFF := "charged"

static var _owner := {}  # id pułapki → projektor, który ją ostatnio ładował (dwa projektory = jeden komplet lampek)

var _lamps := {}  # id pułapki → Array lampek (od lewej)
var _struck := {}  # id pułapki → miejsca trafień od ostatniej klatki


func play_cast(ctx: RefCounted) -> void:
	if not EventBus.trap_hit.is_connected(_on_strike):
		EventBus.trap_hit.connect(_on_strike.bind(weakref(ctx)))
	var from: Vector2 = ctx.trap_at()["feet"]
	ctx.tape("cast", from)
	for t: Dictionary in ctx.traps:
		if int(t["id"]) != ctx.machine:
			ctx.span("line", from, t["feet"], {"delay": ctx.param("line_delay_s")})
	ctx.impact()


func on_event(ctx: RefCounted, name: StringName, p: Dictionary) -> void:
	if name != &"trap_buffed" or str(p["buff"]) != BUFF:
		return
	var id := int(p["machine"])
	_owner[id] = ctx.machine
	_struck.erase(id)
	_clear(id)
	var g: Dictionary = ctx.trap_at(id)
	if g.is_empty():
		return
	var count := int(p["charges"])
	var list: Array = []
	for i in count:
		var off := Vector2((i - (count - 1) * 0.5) * ctx.param("lamp_gap"), ctx.param("lamp_y"))
		list.append(ctx.tape("lamp", (g["feet"] as Vector2) + off,
			{"hold": true, "delay": ctx.param("lamp_delay_s") + i * ctx.param("lamp_step_s")}))
	_lamps[id] = list


func sync(ctx: RefCounted, _m: Dictionary) -> void:
	for id: int in _lamps.keys():
		if int(_owner.get(id, -1)) != ctx.machine:
			_clear(id)
		else:
			_tick(ctx, id)
	_struck.clear()


func _tick(ctx: RefCounted, id: int) -> void:
	var left := 0
	var left_s := 0.0
	for b: Dictionary in ctx.machine_json(id).get("buffs", []):
		if str(b["id"]) == BUFF:
			left = int(b["charges"])
			left_s = float(b["left_s"])
	var list: Array = _lamps[id]
	if left < list.size():
		for at: Vector2 in _struck.get(id, []):
			_jolt(ctx, at)
	while list.size() > left:
		_douse(ctx, list.pop_back())
	if list.is_empty():
		_lamps.erase(id)
		return
	var blink := maxf(ctx.param("blink_s", 0.1), 0.01)
	var dim: bool = not ctx.still and left_s < ctx.param("fade_s") and int(left_s / blink) % 2 == 1
	for n: Variant in list:
		if is_instance_valid(n):
			(n as Control).modulate = Pal.ASH_LIGHT if dim else Color.WHITE


## Zwykłe uderzenie sąsiada: gdzie trafiło (stwór może zaraz zniknąć).
func _on_strike(p: Dictionary, ref: WeakRef) -> void:
	var ctx: RefCounted = ref.get_ref()
	var id := int(p.get("machine", -1))
	if ctx == null or ctx.dead or not _lamps.has(id) or str(p.get("effect", "")).begins_with("ability:"):
		return
	var g: Dictionary = ctx.victim_at(int(p.get("victim", -1)))
	if not g.is_empty():
		(_struck.get_or_add(id, []) as Array).append(g["chest"])


## Lampka gaśnie: ta sama taśma od końca. „Ogranicz ruch” – znika od razu.
func _douse(ctx: RefCounted, lamp: Variant) -> void:
	if not is_instance_valid(lamp):
		return
	var n := lamp as Control
	if n.visible and not ctx.still:
		ctx.tape("lamp", n.position, {"backward": true})
	n.queue_free()


func _clear(id: int) -> void:
	for n: Variant in _lamps.get(id, []):
		if is_instance_valid(n):
			(n as Node).queue_free()
	_lamps.erase(id)


## Premia do uderzenia: łamane iskry prądu rozchodzą się od trafionego miejsca.
static func _jolt(ctx: RefCounted, at: Vector2) -> void:
	var arms := int(ctx.param("jolt_arms"))
	var reach: float = ctx.param("jolt_px")
	ctx.paint(ctx.param("jolt_s"), func(ci: Control, u: float) -> void:
		for i in arms:
			var dir := Vector2.from_angle(TAU * (i + 0.25) / arms)
			var side := dir.orthogonal() * (8.0 if i % 2 == 0 else -8.0)
			var a := at + dir * reach * lerpf(0.15, 0.6, u)
			var c := at + dir * reach * lerpf(0.6, 1.0, u)
			var points := [a, a.lerp(c, 0.4) + side, a.lerp(c, 0.6) - side, c]
			var px := 4.0 if u < 0.6 else 2.0  # najpierw gruba, potem cienka
			for k in 3:
				_zap(ctx, ci, points[k], points[k + 1], px + 4.0, Pal.VOLT_DARK)
			for k in 3:
				_zap(ctx, ci, points[k], points[k + 1], px, Pal.BONE if u < 0.35 else Pal.VOLT), "over", 0.0, 0.2)


## Odcinek z klocków 2 px (bez wygładzania).
static func _zap(ctx: RefCounted, ci: Control, from: Vector2, to: Vector2, px: float, tint: Color) -> void:
	var n := maxi(1, int(from.distance_to(to) / 2.0))
	for i in n + 1:
		var p: Vector2 = ctx.snapped2(from.lerp(to, float(i) / n))
		ci.draw_rect(Rect2(p - Vector2(px, px) * 0.5, Vector2(px, px)), tint)
