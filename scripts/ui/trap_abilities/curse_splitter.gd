# PIECZĘĆ ZWIERCIADLANA (Rozdzielacz klatw): z rozdzielacza leci pieczęć do najsłabszej pułapki, odłamki składają się
# przed nią w pęknięte lustro, które obraca się przez cały czas działania (czas = szyna u stóp osłanianej pułapki, życie
# lustra = pasek huba). Cios w lustro krzesze iskrę na ramie, a przy każdym pulsie kolców od lustra do każdego bijącego
# leci czerwona smuga. Rozbite lustro sypie się w kawałki; po czasie, po fali albo po stracie pułapki rozlatuje się
# cicho (składanie od tyłu). Taśmy i czasy: data/trap_ability_fx/curse_splitter.json.
extends "res://scripts/ui/trap_abilities/_base.gd"

const PX := 2.0


func play_cast(ctx: RefCounted) -> void:
	ctx.impact()
	var me: Dictionary = ctx.trap_at()
	if me.is_empty():
		return
	burst(ctx, me["muzzle"], 0.6)
	for m: Dictionary in ctx.traps:
		if int(m["id"]) != ctx.machine:
			ctx.paint(ctx.param("send_s", 0.3), _send.bind(ctx, me["muzzle"], Mirror.spot(ctx, m)), "over", 0.0, 0.9)


func zone_view(_ctx: RefCounted, _z: Dictionary) -> Control:
	return Mirror.new()


## Pieczęć w drodze do sąsiada: krzyż z klocków i gasnący ślad.
static func _send(ci: Control, u: float, ctx: RefCounted, from: Vector2, to: Vector2) -> void:
	for i in range(9, -1, -1):
		var k := clampf(u - i * 0.035, 0.0, 1.0)
		var at: Vector2 = ctx.snapped2(from.lerp(to, k) - Vector2(0, 40.0 * sin(PI * k)))
		var w := 8.0 if i < 3 else (6.0 if i < 6 else 4.0)
		ctx.dot(ci, Rect2(at - Vector2(w, w) * 0.5, Vector2(w, w)), Pal.ALARM if i < 5 else Pal.SCAB)
		if i == 0:
			ci.draw_rect(Rect2(at - Vector2(14, 4), Vector2(28, 8)), Pal.VOID)
			ci.draw_rect(Rect2(at - Vector2(4, 14), Vector2(8, 28)), Pal.VOID)
			ci.draw_rect(Rect2(at - Vector2(12, 2), Vector2(24, 4)), Pal.ALARM)
			ci.draw_rect(Rect2(at - Vector2(2, 12), Vector2(4, 24)), Pal.ALARM)
			ci.draw_rect(Rect2(at - Vector2(2, 2), Vector2(4, 4)), Pal.BONE)


class Mirror:
	extends "res://scripts/ui/trap_abilities/_zone.gd"

	const FX := preload("res://scripts/ui/trap_abilities/_base.gd")
	const THORNS := "ability:thorns"
	const BROKEN := "broken"
	const RIM := Vector2(30, 46)  # rama lustra: stąd wychodzą iskry i smugi
	const SPARK_S := 0.14
	const RAIL_Y := 8.0
	const RAIL_H := 4.0

	var _hold := true
	var _tex := {}
	var _at := Vector2.ZERO
	var _guarded := -1
	var _chests := {}  # id stwora → ostatnio widziany środek (kolec może go właśnie zabić)
	var _spark_t := INF
	var _spark_dir := Vector2.UP

	func _init() -> void:
		super()
		layer = "mid"
		out_s = 1.05  # po rozbiciu wraca jeszcze ostatni puls kolców

	func on_start() -> void:
		for n: String in ["cast", "mirror"]:
			_tex[n] = load(str(ctx.cfg["tapes"][n]["texture"]))
		if traps.is_empty():
			return
		_guarded = int(traps[0]["id"])
		_place(traps[0])
		EventBus.trap_hit.connect(_on_trap_hit)

	func on_hit(_p: Dictionary) -> void:
		if _spark_t < float(ctx.param("ray_gap_s", 0.35)):
			return
		_spark_t = 0.0
		_spark_dir = _to_nearest()

	## `broken` przychodzi też, gdy padł sam rozdzielacz: lustro z resztą życia gaśnie, nie pęka.
	func end(reason: String) -> void:
		super("gone" if reason == BROKEN and hp > 0 else reason)

	func on_end(reason: String) -> void:
		if reason == BROKEN and _guarded >= 0:
			ctx.tape("shatter", _at)
			ctx.shake(2, 6)

	func _process(delta: float) -> void:
		_spark_t += delta
		for v: Dictionary in ctx.everyone():
			_chests[int(v["id"])] = v["chest"]
		var g: Dictionary = ctx.trap_at(_guarded) if _guarded >= 0 else {}
		if not g.is_empty():
			_place(g)
		super(delta)

	## Środek lustra: przed bryłą pułapki, pod jej paskami życia i gotowości.
	static func spot(c: RefCounted, trap: Dictionary) -> Vector2:
		var r: Rect2 = trap["rect"]
		return c.snapped2(Vector2(r.get_center().x, r.position.y + float(c.param("mirror_dy", 58.0))))

	func _place(trap: Dictionary) -> void:
		traps[0] = trap
		_at = spot(ctx, trap)

	## Odbity cios: smuga od ramy lustra do piersi bijącego. `machine` zdarzenia = osłaniana pułapka, nie rozdzielacz.
	func _on_trap_hit(p: Dictionary) -> void:
		if str(p.get("effect", "")) != THORNS or int(p.get("machine", -1)) != _guarded:
			return
		var id := int(p.get("victim", -1))
		if not _chests.has(id):
			return
		var to: Vector2 = _chests[id]
		ctx.span("ray", _at + (to - _at).normalized() * RIM, to)
		await ctx.wait(ctx.param("ray_land_s", 0.17))
		FX.burst(ctx, _chests[id], 0.4)

	func _to_nearest() -> Vector2:
		var best := Vector2.UP
		var low := INF
		for v: Dictionary in ctx.everyone():
			var d: Vector2 = (v["chest"] as Vector2) - _at
			if d.length() < low:
				low = d.length()
				best = d.normalized()
		return best

	func paint() -> void:
		if _guarded < 0:
			return
		if ending == BROKEN:  # taśma rozbicia rusza klatkę później – lustro nie może zgasnąć przed nią
			if _hold and not ctx.still:
				_frame_at("cast", int(ctx.cfg["tapes"]["cast"]["frames"]) - 1)
				_hold = false
			return
		var c: Dictionary = ctx.cfg["tapes"]["cast"]
		var last := int(c["frames"]) - 1
		if ending != "":  # rozlatuje się na odłamki
			var back := last - int(end_t * float(c["fps"]))
			if back >= 0 and not ctx.still:
				_frame_at("cast", back)
			return
		var f := int(t * float(c["fps"]))
		if duration_s > 0.0:
			_rail()
		if f <= last and not ctx.still:
			_frame_at("cast", f)
			return
		var m: Dictionary = ctx.cfg["tapes"]["mirror"]
		var turn := t - (last + 1) / float(c["fps"])
		_frame_at("mirror", int(m["still"]) if ctx.still else int(turn * float(m["fps"])) % int(m["frames"]))
		if _spark_t < SPARK_S:
			_spark()

	func _frame_at(tape: String, f: int) -> void:
		var c: Dictionary = ctx.cfg["tapes"][tape]
		var tex: Texture2D = _tex[tape]
		var s := Vector2(float(c["frame_w"]), tex.get_height())
		draw_texture_rect_region(tex, Rect2(_at - Vector2(float(c["anchor"][0]), float(c["anchor"][1])), s),
			Rect2(Vector2(f * s.x, 0), s))

	## Cios w lustro: iskry na ramie od strony bijącego.
	func _spark() -> void:
		var from := _at + _spark_dir * RIM
		var k := _spark_t / SPARK_S
		for i in 5:
			var dir := _spark_dir.rotated((i - 2) * 0.55)
			var p: Vector2 = ctx.snapped2(from + dir * (4.0 + 16.0 * k))
			ctx.dot(self, Rect2(p - Vector2(4, 4), Vector2(8, 8)), Pal.VOID)
			ctx.dot(self, Rect2(p - Vector2(2, 2), Vector2(4, 4)), Pal.BONE if i % 2 == 0 else Pal.ALARM)

	## Czas działania: czerwona szyna u stóp osłanianej pułapki zbiega się do środka.
	func _rail() -> void:
		var r: Rect2 = traps[0]["rect"]
		var c := r.get_center().x
		var y := r.end.y + RAIL_Y
		var half := r.size.x * 0.5
		draw_rect(Rect2(c - half - PX, y - PX, half * 2.0 + PX * 2.0, RAIL_H + PX * 2.0), Pal.VOID)
		draw_rect(Rect2(c - half, y, half * 2.0, RAIL_H), Pal.SCAB_DARK)
		var w := snappedf(half * clampf(left_s / duration_s, 0.0, 1.0), PX)
		draw_rect(Rect2(c - w, y, w * 2.0, RAIL_H), Pal.ALARM)
