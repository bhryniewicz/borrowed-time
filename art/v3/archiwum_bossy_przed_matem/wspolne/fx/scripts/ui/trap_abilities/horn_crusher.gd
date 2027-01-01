# PRASA PANCERNA (Kruszarka rogów): dwie stalowe szczęki zwierają się na stworze, który ma najwięcej życia. W chwili
# zwarcia na jego ciele zostają czerwone pęknięcia – żyją dokładnie tyle, co stan `brittle` (przed końcem przygasają,
# na koniec płyty odpadają). Każdy cios w pęknięty pancerz, czyjkolwiek, odłupuje odłamki.
# Taśmy i czasy: data/trap_ability_fx/horn_crusher.json.
extends "res://scripts/ui/trap_abilities/_base.gd"

const CHIPS := 7
const GRAVITY := 1.6  # opadanie odłamków: droga w dół × u²
const SPREAD := Vector2(0.618, 0.755)
const LOST := 0.5  # mniejszy ubytek życia (podpalenie, zaokrąglenia) nie kruszy

var _press: Control
var _press_on := -1  # id zgniatanego stwora
var _cracks := {}  # id stwora → {node, hp, chip_left – czas stanu przy ostatnich odłamkach, at, seen}


func play_cast(ctx: RefCounted) -> void:
	ctx.tape("cast", ctx.trap_at()["feet"])
	if ctx.targets.is_empty():
		ctx.impact()
		return
	var t: Dictionary = ctx.targets[0]
	_press_on = int(t["id"])
	_press = ctx.tape("press", t["chest"], {"scale": _scale(ctx, t)})
	await ctx.wait(_strike_s(ctx))
	ctx.impact()
	ctx.shake(int(ctx.param("shake_px")), int(ctx.param("shake_frames")))


func on_event(ctx: RefCounted, name: StringName, p: Dictionary) -> void:
	if name != &"creature_status" or str(p["status"]) != "brittle":
		return
	var id := int(p["victim"])
	var g: Dictionary = ctx.victim_at(id)
	if g.is_empty() or _cracks.has(id) and is_instance_valid(_cracks[id]["node"]):
		return  # ponowne zgniecenie tylko odnawia czas – pęknięcia już są
	var node: Control = ctx.tape("cracks", g["chest"], {"delay": _strike_s(ctx), "scale": _scale(ctx, g)})
	if is_instance_valid(_press) and _press.get_parent() == node.get_parent():
		node.get_parent().move_child(node, _press.get_index())  # szczęki odsłaniają pęknięcia, gdy się rozejdą
	ctx.follow_victim(node, id, {"at": "chest", "status": "brittle"})
	_cracks[id] = {"node": node, "hp": INF, "chip_left": INF, "at": g["chest"], "seen": false}


func sync(ctx: RefCounted, _m: Dictionary) -> void:
	if is_instance_valid(_press):
		var g: Dictionary = ctx.victim_at(_press_on)
		if not g.is_empty():
			_press.position = ctx.snapped2(g["chest"])
	for id: int in _cracks.keys():
		_tick_cracks(ctx, id, _cracks[id])


func _tick_cracks(ctx: RefCounted, id: int, c: Dictionary) -> void:
	var v: Dictionary = ctx.victim_json(id)
	var left := 0.0
	for s: Dictionary in v.get("statuses", []):
		if str(s["id"]) == "brittle":
			left = float(s["left_s"])
	if left <= 0.0:
		if c["seen"] or not is_instance_valid(c["node"]):
			_chips(ctx, c["at"], ctx.param("shed_px"), ctx.param("shed_s"), CHIPS * 2)
			_cracks.erase(id)
		return
	c["seen"] = true
	var g: Dictionary = ctx.victim_at(id)
	if not g.is_empty():
		c["at"] = g["chest"]
	if not is_instance_valid(c["node"]):
		return
	var blink := maxf(ctx.param("blink_s", 0.1), 0.01)
	var dim: bool = not ctx.still and left < ctx.param("fade_s") and int(left / blink) % 2 == 1
	(c["node"] as Control).modulate = Pal.STEEL_DARK if dim else Color.WHITE  # gaśnie, ale nie znika
	var hp := float(v.get("hp", 0.0))
	var due: bool = absf(float(c["chip_left"]) - left) >= ctx.param("chip_s")
	if float(c["hp"]) - hp > LOST and due and (c["node"] as Control).visible:
		c["chip_left"] = left
		_chips(ctx, c["at"], ctx.param("chip_px"), ctx.param("chip_s"), CHIPS)
	c["hp"] = hp


## Odłamki pancerza: stalowe płytki z czerwoną krawędzią lecą na boki i spadają.
static func _chips(ctx: RefCounted, at: Vector2, reach: float, s: float, count: int) -> void:
	ctx.paint(s, func(ci: Control, u: float) -> void:
		for i in count:
			var k := fposmod(i * SPREAD.x, 1.0)  # rozrzut bez losowania
			var j := fposmod(i * SPREAD.y + 0.3, 1.0)
			var side := k * 2.0 - 1.0
			var off := Vector2(side * reach * u, reach * (GRAVITY * u * u - (0.3 + j) * u))
			var start := Vector2(side * 14.0, 52.0 * (j - 0.5))
			var px := Vector2(8, 6) if i % 3 == 0 else Vector2(6, 4)
			if u > 0.7:
				px = Vector2(4, 4)
			var r := Rect2(ctx.snapped2(at + start + off), px)
			ci.draw_rect(r.grow(2), Pal.VOID)
			ci.draw_rect(r, Pal.STEEL if i % 3 != 1 else Pal.ALARM)
			ci.draw_rect(Rect2(r.position + Vector2(0, px.y - 2), Vector2(px.x, 2)), Pal.STEEL_DARK))


## Od odpalenia do zwarcia szczęk.
static func _strike_s(ctx: RefCounted) -> float:
	var c: Dictionary = ctx.cfg["tapes"]["press"]
	return float(c["hit_frame"]) / float(c["fps"])


static func _scale(ctx: RefCounted, g: Dictionary) -> float:
	return ctx.param("boss_scale", 1.0) if bool(g["boss"]) else 1.0
