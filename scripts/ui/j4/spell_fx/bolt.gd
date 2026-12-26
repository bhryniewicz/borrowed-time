# Piorun (enemies_damage_all, 25.12.2026): prąd iskrzy na polach symbolu i we wnęce, ładunek leci pod sklepienie nad
# linią stworów, pęka i z góry bije w każdego stwora (od środka na boki). count = kolejne uderzenia w tych, co stoją.
# Pusta sala – jeden piorun w posadzkę. Taśmy i czasy: data/spell_fx/bolt.json.
# Kotwica `strike` to pierś, a posadzka taśmy leży `floor_dy` px pod nią – dlatego cel liczony jest od stóp.
extends RefCounted

const STRIKES: Array[String] = ["strike", "strike2"]


func play(ctx: RefCounted) -> void:
	ctx.sfx("skill_bolt_cast")
	ctx.tape("cast", ctx.chamber)
	for i: int in ctx.hit_cells:
		var cell: Rect2 = ctx.cells[i]
		ctx.tape("cell", cell.get_center())
	if not ctx.applied and not ctx.targets.is_empty():
		ctx.impact()
		return
	await ctx.wait(ctx.param("cast_s"))
	var feet := _feet(ctx, false)
	var mid := 0.0
	for p in feet:
		mid += p.x / feet.size()
	var top := Vector2(mid, ctx.param("sky_y"))
	var from: Vector2 = ctx.chamber + Vector2(0.0, ctx.param("from_dy"))
	var ball: Control = ctx.fly("fly", from, top, ctx.param("fly_s"), ctx.param("arc"))
	await ball.arrived
	ctx.tape("burst", top)
	var rounds := 1 if ctx.still else clampi(ctx.count, 1, int(ctx.param("rounds_max")))
	for n in rounds:
		if n > 0:
			await ctx.wait(ctx.param("again_s"))
			feet = _feet(ctx, true)
		await _volley(ctx, feet, mid, n)


## Salwa: po piorunie na cel, od środka linii na boki. Wraca, gdy trafi ostatni; pierwsza salwa to chwila skutku.
func _volley(ctx: RefCounted, feet: Array[Vector2], mid: float, n: int) -> void:
	feet.sort_custom(func(a: Vector2, b: Vector2) -> bool: return absf(a.x - mid) < absf(b.x - mid))
	var gap: float = ctx.param("spread_s") / maxi(1, feet.size() - 1)
	var last: Control
	for i in feet.size():
		var k := i + n
		var at := feet[i] - Vector2(0.0, ctx.param("floor_dy"))
		last = ctx.tape(STRIKES[k % STRIKES.size()], at, {"delay": gap * i, "flip": k % 4 > 1})
		last.hit.connect(_scorch.bind(ctx, feet[i]), CONNECT_ONE_SHOT)
	await last.hit
	ctx.impact()
	ctx.sfx("skill_bolt_strike")
	_flash(ctx, ctx.param("flash_a" if n == 0 else "again_flash_a"))
	ctx.shake(int(ctx.param("shake_px")), int(ctx.param("shake_frames")))


## Błysk sali pod piorunami – nad nimi zszarzałby ich biel.
func _flash(ctx: RefCounted, alpha: float) -> void:
	var before: int = ctx.board.get_child_count()
	ctx.flash(Pal.ASH_LIGHT, alpha, ctx.param("flash_s"))
	if ctx.board.get_child_count() > before:
		ctx.board.move_child(ctx.board.get_child(-1), 0)


## Przypalenie pod piorunami (najniżej na warstwie planszy).
func _scorch(ctx: RefCounted, at: Vector2) -> void:
	var s: Control = ctx.tape("scorch", at)
	if s.get_parent() == ctx.board:
		ctx.board.move_child(s, 0)


## Stopy celów tam, gdzie stoją teraz (szły, gdy kręciły się bębny). `again` – tylko ci, którzy przeżyli.
func _feet(ctx: RefCounted, again: bool) -> Array[Vector2]:
	var out: Array[Vector2] = []
	var wall: WallView = ctx.hub.wall
	var to: Transform2D = ctx.hub.get_global_transform().affine_inverse() * wall.get_global_transform()
	for t: Dictionary in ctx.targets:
		if again and bool(t["dies"]):
			continue
		var box := wall.victim_box(int(t["id"]))
		if box.has_area():
			box = to * box
			out.append(Vector2(box.get_center().x, box.end.y))
		elif bool(t["dies"]):
			out.append(t["feet"])
	if out.is_empty():
		out.append(ctx.ground.get_center())
	return out
