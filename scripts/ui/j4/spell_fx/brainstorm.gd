# Burza mózgów (trap_abilities_charge, 28.12.2026): pod sufitem schodzi się chmura z mózgów, błyskawice biją z niej
# w każdą pułapkę, która dostała ładowanie (trap_abilities_charged), wokół pułapek zapala się niebieski prąd, a na
# posadzkę kapią strzępy. Taśmy i liczby: data/spell_fx/brainstorm.json; łuki – ta sama taśma co w skill_screen_fx.gd.
extends RefCounted

const ARC_SHADER := preload("res://shaders/skill_bolt.gdshader")
const ARC: StringName = &"skill_bolt_arc"
const ARC_FRAMES := 8


func play(ctx: RefCounted) -> void:
	ctx.sfx("skill_bolt_cast")
	if not ctx.applied:
		ctx.impact()
		return
	for c: Array in ctx.cfg["params"]["clouds"]:  # [płat, x w części pola, y, skąd wchodzi (część pola), opóźnienie]
		_cloud(ctx, c)
	_drips(ctx)
	await ctx.wait(ctx.param("strike_at_s"))
	var hit: Array = ctx.traps.filter(func(t: Dictionary) -> bool: return int(t["id"]) in ctx.hub.bonds.charged)
	var arcs := _arcs(ctx, hit)
	for i in hit.size():
		ctx.tape("charge", hit[i]["feet"], {"delay": ctx.param("step_s") * i})
	ctx.impact()
	ctx.sfx("skill_bolt_strike")
	ctx.shake(int(ctx.param("shake_px")), int(ctx.param("shake_frames")))
	await ctx.wait(ctx.param("again_s") * ctx.param("strikes") + ctx.param("step_s") * hit.size())
	arcs.hide()


## Płat chmury: wsuwa się, tętni, a na koniec chowa się w suficie.
func _cloud(ctx: RefCounted, c: Array) -> void:
	var wide: float = ctx.field.size.x
	var from := Vector2(wide * float(c[3]), ctx.param("above_y"))
	var at := Vector2(wide * float(c[1]), float(c[2]))
	var gather: float = ctx.param("gather_s")
	var lobe: Control = ctx.tape("brain_" + str(c[0]), from, {"delay": float(c[4]),
		"loop_s": gather + ctx.param("stay_s") + ctx.param("leave_s")})
	var move := func(p: Vector2) -> void: lobe.position = p.snapped(Vector2(2, 2))
	var tw := lobe.create_tween()
	tw.tween_interval(float(c[4]))
	tw.tween_method(move, from, at, gather).set_trans(Tween.TRANS_CUBIC).set_ease(Tween.EASE_OUT)
	tw.tween_interval(ctx.param("stay_s"))
	tw.tween_method(move, at, Vector2(at.x, ctx.param("above_y")), ctx.param("leave_s")).set_ease(Tween.EASE_IN)


## Strzępy mózgu kapią z chmury i rozbryzgują się na posadzce.
func _drips(ctx: RefCounted) -> void:
	var s: Array = ctx.cfg["params"]["drip_s"]
	var n := int(ctx.param("drips"))
	for i in n:
		var x: float = ctx.field.size.x * (0.06 + 0.88 * fposmod(i * 0.382 + 0.2, 1.0))
		var y: float = ctx.field.size.y * lerpf(ctx.param("floor_from"), ctx.param("floor_to"), ReelWinFxKit.hash01(i, 7))
		var fall: Control = ctx.fly("drip", Vector2(x, ctx.param("drip_from_y")), Vector2(x, y),
			lerpf(s[0], s[1], ReelWinFxKit.hash01(i, 8)), 0.0,
			{"layer": ctx.board, "delay": ctx.param("gather_s") + ctx.param("drip_every_s") * i})
		fall.arrived.connect(func() -> void: ctx.tape("splat", Vector2(x, y)), CONNECT_ONE_SHOT)


## Łuki z chmury do pułapek; każda obrywa `strikes` razy, po kolei.
func _arcs(ctx: RefCounted, traps: Array) -> Control:
	var c := Control.new()
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	c.size = ctx.field.size
	var m := ShaderMaterial.new()
	m.shader = ARC_SHADER
	m.set_shader_parameter(&"c_core", Pal.BONE)
	m.set_shader_parameter(&"c_halo", Pal.VOLT)
	c.material = m
	var now := {"t": 0.0}
	c.draw.connect(_draw_arcs.bind(ctx, c, traps, now))
	ctx.add(c)
	var step := func(t: float) -> void:
		now["t"] = t
		c.queue_redraw()
	var long: float = ctx.param("again_s") * ctx.param("strikes") + ctx.param("step_s") * traps.size()
	c.create_tween().tween_method(step, 0.0, long, long)
	return c


func _draw_arcs(ctx: RefCounted, c: Control, traps: Array, now: Dictionary) -> void:
	var tapes := {ARC: UiAssets.texture(ARC)}
	var long: float = ctx.param("arc_s")
	for i in traps.size():
		var r: Rect2 = traps[i]["rect"]
		var to := r.position + r.size * Vector2(0.5, ctx.param("trap_at"))
		for n in int(ctx.param("strikes")):
			var t: float = float(now["t"]) - ctx.param("step_s") * i - ctx.param("again_s") * n
			if t < 0.0 or t >= long:
				continue
			var h := ReelWinFxKit.hash01(i * 5 + n, 31)
			var from := Vector2(lerpf(to.x, ctx.field.size.x * h, 0.45), ctx.param("from_y"))
			var frame := (i + n) % 2 * ARC_FRAMES + mini(ARC_FRAMES - 1, int(t / long * ARC_FRAMES))
			ReelSkillTape.link(c, tapes, ARC, frame, from, to, pow(1.0 - t / long, 1.2), ctx.param("arc_fat"))
