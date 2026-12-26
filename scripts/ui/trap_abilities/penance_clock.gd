# ZATRZYMANA GODZINA (Zegar Pokuty): wskazówka staje, od zegara idzie po sali szary front i wszystko za nim blaknie.
# Stwory, które front minął, ruszają się tak wolno, jak każe strefa (`slow`), i zostawiają szare powidoki; pułapki
# dostają prąd (niebieskie strzałki w górę = szybsze ładowanie). Czerwony łuk tarczy odlicza czas strefy ze snapshotu.
# Koniec: wskazówka rusza wstecz, front wraca do zegara i kolory razem z nim.
# Taśmy i czasy: data/trap_ability_fx/penance_clock.json.
extends "res://scripts/ui/trap_abilities/_base.gd"

const ELLIPSE := Vector2(1.0, 0.5)  # front w rzucie posadzki
const FADE := """
shader_type canvas_item;
render_mode unshaded;
uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 center;
uniform float front = 0.0;
uniform float keep = 0.2;
uniform float edge = 0.0;
uniform float lift = 1.0;
uniform vec4 pale : source_color;
uniform vec4 bright : source_color;
varying vec2 at;
void vertex() {
	at = VERTEX;
}
void fragment() {
	vec2 q = floor(at / 6.0) * 6.0 + 3.0;
	float d = length((q - center) * vec2(1.0, 2.0));
	if (d > front) {
		discard;
	}
	vec3 c = textureLod(screen_tex, SCREEN_UV, 0.0).rgb;
	float l = dot(c, vec3(0.3, 0.59, 0.11)) * lift;
	vec3 g = mix(mix(vec3(l), c, keep), pale.rgb, 0.14 * step(0.0, edge));
	float back = front - d;
	float band = step(back, 12.0) * 0.8 + step(12.0, back) * step(back, 60.0) * 0.28
		+ step(60.0, back) * step(back, 150.0) * 0.12;
	COLOR = vec4(mix(g, bright.rgb, band * max(edge, 0.0)), 1.0);
}
"""
const GHOST := """
shader_type canvas_item;
render_mode unshaded;
uniform vec4 pale : source_color;
varying float a;
void vertex() {
	a = COLOR.a;
}
void fragment() {
	vec4 c = texture(TEXTURE, UV);
	float l = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	COLOR = vec4(mix(vec3(l), pale.rgb, 0.55), c.a * a);
}
"""


func play_cast(ctx: RefCounted) -> void:
	var c := dial_at(ctx)
	ctx.sfx("trap_penance_clock_ability")
	ctx.tape("cast", c)
	ctx.tape("wave", floor_at(ctx), {"delay": ctx.param("wave_delay_s")})
	await ctx.wait(ctx.param("wave_delay_s"))
	ctx.impact()


func play_end(ctx: RefCounted, _reason: String) -> void:
	ctx.sfx("trap_penance_clock_ability_end")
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
	const LIFT := 1.7  # wyblakły stwór jaśniejszy niż posadzka za nim
	const UNDER_FEET := 6.0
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
		_attach(_body_grey, "over", FADE, true)
		_body_grey.draw.connect(_draw_body_grey)
		_attach(_ghosts, "mid", GHOST, false)
		_ghosts.draw.connect(_draw_ghosts)
		(_floor_grey.material as ShaderMaterial).set_shader_parameter(&"edge", 1.0)
		(_body_grey.material as ShaderMaterial).set_shader_parameter(&"edge", -1.0)
		(_body_grey.material as ShaderMaterial).set_shader_parameter(&"lift", LIFT)
		tree_exiting.connect(_clean)

	func on_end(_reason: String) -> void:
		_front_end = _front

	func paint() -> void:
		_front = _front_now()
		for n: Control in [_floor_grey, _body_grey]:
			(n.material as ShaderMaterial).set_shader_parameter(&"front", _front)
			n.queue_redraw()
		_ghosts.queue_redraw()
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

	func _clean() -> void:
		for n: Node in [_floor_grey, _body_grey, _ghosts] + _copies:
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

	## Figury stworów za frontem: {id, node (sprite)}.
	func _figures() -> Array[Dictionary]:
		var out: Array[Dictionary] = []
		for c: Node in ctx.hub.wall.get_children():
			var id := -1
			if c is Damned:
				id = (c as Damned).victim_id
			elif c is BossFigure:
				id = (c as BossFigure).last_id
			if id >= 0 and (c as Control).visible and _far((c as Control).position) <= _front:
				out.append({"id": id, "figure": c})
		return out

	## Ruch figur zwalnia tak samo jak w logice; pojawienie się i błyski trafień idą normalnie.
	func _slow_down(delta: float) -> void:
		var back := delta * float((z.get("props", {}) as Dictionary).get("slow", 0.0))
		for f in _figures():
			_caught.get_or_add(f["id"], t)
			if f["figure"] is Damned:
				var d := f["figure"] as Damned
				d._attack_t -= back
				d._idle_t -= back
				d._breath_t -= back
			else:
				(f["figure"] as BossFigure)._in_t -= back

	func _draw_body_grey() -> void:
		for f in _figures():
			var s: Control = f["figure"]._sprite
			var to := _body_grey.get_global_transform().affine_inverse() * s.get_global_transform()
			var r := to * Rect2(Vector2.ZERO, s.size)
			r.end.y = minf(r.end.y, (f["figure"] as Control).position.y + UNDER_FEET)  # niżej są paski życia pułapek
			_body_grey.draw_rect(r, Pal.BONE)

	## Powidoki: dwie szare kopie figury z każdej strony, rozsuwają się, gdy front ją minie.
	func _draw_ghosts() -> void:
		var step: float = ctx.param("echo_px", 14.0)
		for f in _figures():
			var s: TextureRect = f["figure"]._sprite
			if s.texture == null:
				continue
			var k := 1.0 if ctx.still else clampf((t - float(_caught.get(f["id"], t))) / ctx.param("echo_in_s"), 0.0, 1.0)
			if ending != "":
				k = 1.0 - k_out()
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
		for pass_i in 2:
			for i in ARROW_W:
				var b := Rect2(at + Vector2((i - half) * PX - PX * 0.5, absf(i - half) * PX), Vector2(PX, PX * 2.0))
				draw_rect(b.grow(2.0) if pass_i == 0 else b, Pal.VOID if pass_i == 0 else col)
