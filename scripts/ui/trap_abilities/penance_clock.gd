# ZATRZYMANA GODZINA (Zegar Pokuty): wskazówka staje, od zegara idzie po sali szary front i wszystko za nim blaknie.
# Stwory, które front minął, ruszają się tak wolno, jak każe strefa (`slow`), i zostawiają szare powidoki; pułapki
# dostają prąd (niebieskie strzałki w górę = szybsze ładowanie). Czerwony łuk tarczy odlicza czas strefy ze snapshotu.
# Koniec: wskazówka rusza wstecz, front wraca do zegara i kolory razem z nim.
# Taśmy i czasy: data/trap_ability_fx/penance_clock.json. Dźwięki grają ze zdarzeń (data/audio.json).
extends "res://scripts/ui/trap_abilities/_base.gd"

const ELLIPSE := Vector2(1.0, 0.5)  # front w rzucie posadzki
const FADE := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 center;
uniform float front = 0.0;
uniform float keep = 0.2;
uniform vec4 pale : source_color;
uniform vec4 bright : source_color;
varying vec2 at;
void vertex() {
	at = VERTEX;
}
void fragment() {
	float d = length((at - center) * vec2(1.0, 2.0));
	float aa = max(fwidth(d), 0.01);
	float back = front - d;
	if (back < -aa) {
		discard;
	}
	vec3 c = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	vec3 g = mix(mix(vec3(l), c, keep), pale.rgb, 0.14);
	// czoło jak farba w macie: ciemny kontur, przygaszony jasny pas, dwa płaskie stopnie
	vec3 col = mix(g, bright.rgb, 0.08 * (1.0 - smoothstep(150.0 - aa, 150.0 + aa, back)));
	col = mix(col, mix(g, bright.rgb, 0.2), 1.0 - smoothstep(60.0 - aa, 60.0 + aa, back));
	col = mix(col, mix(g, bright.rgb, 0.5), 1.0 - smoothstep(14.0 - aa, 14.0 + aa, back));
	col = mix(col, g * 0.2, 1.0 - smoothstep(5.0 - aa, 5.0 + aa, back));
	COLOR = vec4(col, smoothstep(-aa, aa, back));
}
"""
## Szarość figury: wyblakły ekran przycięty do sylwetki stwora (alfa jego tekstury), jaśniejszy niż posadzka za nim.
const BODY := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform float keep = 0.2;
uniform float lift = 1.0;
void fragment() {
	vec3 c = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(min(mix(vec3(l), c, keep) * lift, vec3(1.0)), step(0.5, texture(TEXTURE, UV).a));
}
"""
const GHOST := """
shader_type canvas_item;
render_mode unshaded;
uniform vec4 pale : source_color;
uniform float keep = 0.0;
uniform float wash = 0.55;
varying float a;
void vertex() {
	a = COLOR.a;
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(mix(mix(vec3(l), c.rgb, keep), pale.rgb, wash), c.a * a);
}
"""


func play_cast(ctx: RefCounted) -> void:
	var c := dial_at(ctx)
	ctx.tape("cast", c)
	ctx.tape("wave", floor_at(ctx), {"delay": ctx.param("wave_delay_s")})
	await ctx.wait(ctx.param("wave_delay_s"))
	ctx.impact()


func play_end(ctx: RefCounted, _reason: String) -> void:
	if not ctx.still and not (ctx.trap_at() as Dictionary).is_empty():
		ctx.tape("cast", dial_at(ctx), {"backward": true})


func zone_view(ctx: RefCounted, _z: Dictionary) -> Control:
	var s := Stopped.new()
	s.dial = dial_at(ctx)
	s.wave_from = floor_at(ctx)
	return s


static func dial_at(ctx: RefCounted) -> Vector2:
	var me: Dictionary = ctx.trap_at()
	return (me["center"] as Vector2) + Vector2(0, ctx.param("dial_dy")) if not me.is_empty() else Vector2.ZERO


static func floor_at(ctx: RefCounted) -> Vector2:
	var me: Dictionary = ctx.trap_at()
	return (me["center"] as Vector2) + Vector2(0, ctx.param("wave_dy")) if not me.is_empty() else Vector2.ZERO


## Strefa na całą salę: tarcza z łukiem i strzałki prądu (ten węzeł) oraz podwieszone szarości i powidoki.
class Stopped:
	extends "res://scripts/ui/trap_abilities/_zone.gd"

	const ECHOES: Array[Vector2] = [Vector2(2, 0.22), Vector2(1, 0.42)]  # krok, krycie
	const LIFT := 1.7
	const BOSS_KEEP := 0.35  # boss: reszta barwy i domieszka stali na sylwetce
	const BOSS_WASH := 0.0
	const BOSS_ECHO := 0.6  # duża figura: powidoki słabsze, żeby nie zlewały się z ciałem
	const BOSS_KEY := -1  # klucz bossa w _caught
	const PX := 4.0
	const ARROW_W := 5  # klocków
	const ARROWS := 3
	const ARROW_STEP := 20.0
	const ARROW_OUT := 8.0  # od boku pułapki

	var wave_from := Vector2.ZERO  # środek frontu na posadzce
	var dial := Vector2.ZERO  # środek tarczy
	var _reach := 0.0  # front w najdalszym rogu sali
	var _front := 0.0
	var _front_end := 0.0  # front w chwili końca
	var _floor_grey := Control.new()
	var _body_grey := Control.new()
	var _copies: Array[BackBufferCopy] = []
	var _ghosts := Control.new()
	var _boss: BossFigure  # duża figura między pułapkami, więc szarość i powidoki wiszą na jego sprite
	var _boss_grey := Control.new()
	var _boss_ghosts := Control.new()
	var _caught: Dictionary = {}  # id stwora → czas, kiedy minął go front
	var _tape_tex: Texture2D
	var _frame_px := Vector2.ZERO
	var _frames := 1

	func _init() -> void:
		super()
		layer = "over"
		show_meter = false

	func on_start() -> void:
		out_s = ctx.param("back_s", 0.5)
		var f: Rect2 = ctx.field()
		for corner: Vector2 in [f.position, f.end, Vector2(f.position.x, f.end.y), Vector2(f.end.x, f.position.y)]:
			_reach = maxf(_reach, _far(corner))
		var c: Dictionary = ctx.cfg["tapes"]["dial"]
		_tape_tex = load(str(c["texture"])) as Texture2D
		_frame_px = Vector2(float(c["frame_w"]), _tape_tex.get_height())
		_frames = int(c["frames"])
		_attach(_floor_grey, "under", FADE, true)
		_floor_grey.draw.connect(func() -> void: _floor_grey.draw_rect(f, Pal.BONE))
		_attach(_body_grey, "over", BODY, true)
		_body_grey.draw.connect(_draw_body_grey)
		_attach(_ghosts, "under", GHOST, false)  # za stworami
		_ghosts.draw.connect(_draw_ghosts)
		(_body_grey.material as ShaderMaterial).set_shader_parameter(&"lift", LIFT)
		_boss = ctx.hub.get_tree().get_first_node_in_group(BossFigure.GROUP) as BossFigure
		if _boss != null:
			_hang(_boss_ghosts, 0.0, 0.55, _draw_boss_ghosts)
			_boss_ghosts.show_behind_parent = true
			_hang(_boss_grey, BOSS_KEEP, BOSS_WASH, _draw_boss_grey)
		tree_exiting.connect(_clean)

	func on_end(_reason: String) -> void:
		_front_end = _front

	func paint() -> void:
		_front = _front_now()
		(_floor_grey.material as ShaderMaterial).set_shader_parameter(&"front", _front)
		_floor_grey.queue_redraw()
		_body_grey.queue_redraw()
		_ghosts.queue_redraw()
		_sync_boss()
		for m: Dictionary in ctx.traps:
			_current(int(m["id"]))
		var cast: Dictionary = ctx.cfg["tapes"]["cast"]
		if ending == "" and (ctx.still or t >= float(cast["frames"]) / float(cast["fps"])):
			_draw_dial()

	func _process(delta: float) -> void:
		super(delta)
		if ending == "":
			_slow_down(delta)

	## Warstwa z własnym shaderem; `screen` – czyta ekran, więc dostaje świeżą kopię tuż przed sobą.
	func _attach(n: Control, where: String, code: String, screen: bool) -> void:
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new()
		mat.shader.code = code
		mat.set_shader_parameter(&"pale", Pal.STEEL)
		n.material = mat
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.size = TrapFx.AREA
		ctx.add(n, where)
		if not screen:
			return
		mat.set_shader_parameter(&"bright", Pal.BONE)
		mat.set_shader_parameter(&"center", wave_from)
		var copy := BackBufferCopy.new()
		copy.copy_mode = BackBufferCopy.COPY_MODE_VIEWPORT
		ctx.add(copy, where)
		_copies.append(copy)
		n.get_parent().move_child(n, 0)  # pod tarczą, dymkiem i rozbłyskami
		n.get_parent().move_child(copy, 0)

	func _hang(n: Control, keep: float, wash: float, painter: Callable) -> void:
		var mat := ShaderMaterial.new()
		mat.shader = Shader.new()
		mat.shader.code = GHOST
		mat.set_shader_parameter(&"pale", Pal.STEEL)
		mat.set_shader_parameter(&"keep", keep)
		mat.set_shader_parameter(&"wash", wash)
		n.material = mat
		n.mouse_filter = Control.MOUSE_FILTER_IGNORE
		n.visible = false
		n.draw.connect(painter)
		_boss._sprite.add_child(n)

	func _clean() -> void:
		for n: Node in [_floor_grey, _body_grey, _ghosts, _boss_grey, _boss_ghosts] + _copies:
			if is_instance_valid(n):
				n.queue_free()

	func _far(at: Vector2) -> float:
		return ((at - wave_from) / ELLIPSE).length()

	func _front_now() -> float:
		if ending != "":
			return _front_end * (1.0 - k_out())
		if ctx.still:
			return _reach
		return clampf((t - ctx.param("wave_delay_s")) * ctx.param("wave_px_s"), 0.0, _reach)

	func _boss_caught() -> bool:
		return is_instance_valid(_boss) and _boss.active() and _boss.visible and _far(_boss.position) <= _front

	func _sync_boss() -> void:
		var on := _boss_caught()
		if on:
			_caught.get_or_add(BOSS_KEY, t)
		_boss_ghosts.visible = on
		_boss_grey.visible = on and (ctx.still or _boss._hit_t >= BossFigure.FLASH_S)  # błysk trafienia widać
		_boss_ghosts.queue_redraw()
		_boss_grey.queue_redraw()

	func _draw_boss_grey() -> void:
		_boss_grey.draw_texture_rect(_boss._sprite.texture, Rect2(Vector2.ZERO, _boss._sprite.size), false)

	func _draw_boss_ghosts() -> void:
		var s := _boss._sprite
		var step: float = ctx.param("boss_echo_px", 30.0) * _echo_k(BOSS_KEY)
		for e in ECHOES:
			for side: float in [-1.0, 1.0]:
				var off := Vector2(snappedf(side * e.x * step, 2.0), 0)
				_boss_ghosts.draw_texture_rect(s.texture, Rect2(off, s.size), false, Color(Pal.BONE, e.y * BOSS_ECHO))

	## Rozsunięcie powidoków 0…1.
	func _echo_k(id: int) -> float:
		if ending != "":
			return 1.0 - k_out()
		return 1.0 if ctx.still else clampf((t - float(_caught.get(id, t))) / ctx.param("echo_in_s"), 0.0, 1.0)

	## Figury stworów przy pierścieniach za frontem: {id, figure}.
	func _figures() -> Array[Dictionary]:
		var out: Array[Dictionary] = []
		for d: Damned in ctx.hub.wall.figures():
			if d.victim_id >= 0 and d.visible and _far(d.position) <= _front:
				out.append({"id": d.victim_id, "figure": d})
		return out

	## Ruch figur zwalnia tak samo jak w logice; pojawienie się i błyski trafień idą normalnie.
	func _slow_down(delta: float) -> void:
		var back := delta * float((z.get("props", {}) as Dictionary).get("slow", 0.0))
		for f in _figures():
			_caught.get_or_add(f["id"], t)
			var d := f["figure"] as Damned
			d._attack_t -= back
			d._tape.t -= back
			d._breath_t -= back
		if _boss_caught() and _boss._in_t > BossFigure.RISE_STEP_S * BossFigure.RISE_A.size():
			_boss._in_t -= back

	func _draw_body_grey() -> void:
		for f in _figures():
			var s: TextureRect = f["figure"]._sprite
			if s.texture == null:
				continue
			_body_grey.draw_set_transform_matrix(
				_body_grey.get_global_transform().affine_inverse() * s.get_global_transform())
			_body_grey.draw_texture_rect(s.texture, Rect2(Vector2.ZERO, s.size), false)
		_body_grey.draw_set_transform_matrix(Transform2D.IDENTITY)

	## Powidoki: dwie szare kopie figury z każdej strony, rozsuwają się, gdy front ją minie.
	func _draw_ghosts() -> void:
		var step: float = ctx.param("echo_px", 14.0)
		for f in _figures():
			var s: TextureRect = f["figure"]._sprite
			if s.texture == null:
				continue
			var k := _echo_k(int(f["id"]))
			var to := _ghosts.get_global_transform().affine_inverse() * s.get_global_transform()
			for e in ECHOES:
				for side: float in [-1.0, 1.0]:
					var off := Vector2(snappedf(side * e.x * step * k, 2.0), 0)
					_ghosts.draw_set_transform_matrix(Transform2D(0.0, off) * to)
					_ghosts.draw_texture_rect(s.texture, Rect2(Vector2.ZERO, s.size), false, Color(Pal.BONE, e.y))
		_ghosts.draw_set_transform_matrix(Transform2D.IDENTITY)

	## Klatka tarczy z czasu strefy, nie z zegara animacji: łuk gaśnie dokładnie z końcem.
	func _draw_dial() -> void:
		var gone := 1.0 - clampf(left_s / maxf(duration_s, 0.01), 0.0, 1.0)
		var i := clampi(int(gone * _frames), 0, _frames - 1)
		draw_texture_rect_region(_tape_tex, Rect2(ctx.snapped2(dial - _frame_px * 0.5), _frame_px),
			Rect2(Vector2(i * _frame_px.x, 0), _frame_px))

	## Prąd wspina się po bokach pułapki, dopóki szybciej się ładuje.
	func _current(id: int) -> void:
		var g: Dictionary = ctx.trap_at(id)
		if g.is_empty() or ending != "" or _far(g["center"]) > _front:
			return
		if bool(ctx.machine_json(id).get("broken", false)):
			return
		var r: Rect2 = g["rect"]
		var lit := ARROWS - 1 if ctx.still else int(t * ctx.param("tick_fps", 8.0)) % (ARROWS + 1)
		for side: float in [0.0, 1.0]:
			var x := lerpf(r.position.x - ARROW_OUT, r.end.x + ARROW_OUT, side)
			for n in ARROWS:
				_arrow(ctx.snapped2(Vector2(x, r.end.y - 30.0 - n * ARROW_STEP)), Pal.VOLT if n == lit else Pal.VOLT_DARK)

	func _arrow(at: Vector2, col: Color) -> void:
		var half := (ARROW_W - 1) * 0.5
		var tip := PackedVector2Array([at + Vector2(-half, half) * PX, at, at + Vector2(half, half) * PX])
		draw_polyline(tip, Pal.VOID, PX * 2.0 + 3.0, true)
		draw_polyline(tip, col, PX * 1.4, true)
