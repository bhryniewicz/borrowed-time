# DESTYLAT (Destylator ektoplazmy): każde zabójstwo na sali dolewa do kolby zielonej cieczy (poziom ze snapshotu), przy
# odpaleniu ciecz wybucha z zaworu i leje się łukiem do sąsiada. Dalej zależnie od extra.mode:
# heal – strugi zamykają rysy, dymek mówi ile życia wróciło; revive – szary wrak drga i rusza w kłębie pary;
# haste – pluśnięcie i fiolka przy sąsiedzie, która opróżnia się tyle, ile trwa przyspieszenie (`haste` ze snapshotu).
# Taśmy i czasy: data/trap_ability_fx/ecto_still.json.
extends "res://scripts/ui/trap_abilities/_base.gd"

const REVIVE := "revive"
const HASTE := "haste"

var _flask: Flask


func play_cast(ctx: RefCounted) -> void:
	var me: Dictionary = ctx.trap_at()
	var mode := str((ctx.payload.get("extra", {}) as Dictionary).get("mode", ""))
	var goals: Array[Dictionary] = []
	for t: Dictionary in ctx.traps:
		goals.append(t.merged({"hp": _points(int(t["id"]))}))
	if is_instance_valid(_flask):
		_flask.drain()
	ctx.tape("cast", me["feet"])
	ctx.impact()
	var valve: Vector2 = me["feet"] + Vector2(ctx.param("pour_x"), ctx.param("pour_y"))
	for t in goals:
		_pour(ctx, valve, t)
		if mode == HASTE:
			_splash(ctx, t)
			continue
		ctx.tape("patch", t["feet"], {"delay": ctx.param("patch_delay_s")})
		if mode == REVIVE:
			_wake(ctx, t)
	await ctx.wait(0.0)  # skutki już policzone
	for t in goals:
		if mode == HASTE:
			_vial(ctx, int(t["id"]))
		else:
			_gain(ctx, t, _points(int(t["id"])) - int(t["hp"]))


## Kolba stoi przez całą walkę; zepsuty destylator ma ją pustą i niewidoczną.
func sync(ctx: RefCounted, m: Dictionary) -> void:
	if not is_instance_valid(_flask):
		_flask = Flask.new()
		_flask.ctx = ctx
		ctx.add(_flask, "mid")
		ctx.follow_trap(_flask, ctx.machine, {"at": "feet"})
		if not EventBus.enemy_killed.is_connected(_on_killed):
			EventBus.enemy_killed.connect(_on_killed.bind(weakref(ctx)))
	_flask.show_level(m)


## Kropla z zabitego do kolby – widać, co ją napełnia.
func _on_killed(p: Dictionary, ref: WeakRef) -> void:
	var ctx: RefCounted = ref.get_ref()
	if ctx == null or ctx.dead or ctx.still or not is_instance_valid(_flask) or not _flask.visible:
		return
	var v: Dictionary = ctx.victim_at(int(p.get("victim", -1)))
	var me: Dictionary = ctx.trap_at()
	if v.is_empty() or me.is_empty():
		return
	var from: Vector2 = v["chest"]
	var to: Vector2 = me["feet"] + Vector2(ctx.param("drop_x"), ctx.param("drop_y"))
	var arc: float = ctx.param("drop_arc")
	ctx.paint(ctx.param("drop_s"), func(ci: Control, u: float) -> void:
		for pass_i in 2:
			for i in 5:
				var k := maxf(0.0, u - i * 0.05)
				var at: Vector2 = ctx.snapped2(from.lerp(to, k) - Vector2(0, arc * 4.0 * k * (1.0 - k)))
				var px := 10.0 - 2.0 * i
				var r := Rect2(at - Vector2(px, px) * 0.5, Vector2(px, px))
				if pass_i == 0:
					ci.draw_rect(r.grow(2.0), Pal.VOID)
				else:
					ci.draw_rect(r, Pal.BONE if i == 0 else (Pal.GRACE if i < 3 else Pal.GRACE_DARK)))


static func _points(id: int) -> int:
	var m := Run.machines.get_inst(id)
	return MachineHealth.points(m) if m != null else 0


func _pour(ctx: RefCounted, valve: Vector2, goal: Dictionary) -> void:
	var s := Stream.new()
	s.ctx = ctx
	s.from = valve
	s.to = goal["feet"] + Vector2(ctx.param("pour_x"), ctx.param("pour_y"))
	ctx.add(s, "over")


## Sam plusk (bez rys – pułapka jest cała): wybuch z taśmy `cast` od klatki uderzenia.
func _splash(ctx: RefCounted, goal: Dictionary) -> void:
	var c: Dictionary = ctx.cfg["tapes"]["cast"]
	ctx.tape("cast", goal["feet"], {"delay": ctx.param("patch_delay_s") - float(c["hit_frame"]) / float(c["fps"])})


## Wrak stoi szary i drga, aż zakryje go para; logika postawiła pułapkę od razu, więc do tej chwili widać kopię.
func _wake(ctx: RefCounted, goal: Dictionary) -> void:
	ctx.tape("steam", goal["feet"], {"delay": ctx.param("steam_delay_s")})
	var v: MachineView = ctx.hub.floor_view.view(int(goal["id"]))
	if ctx.still or v == null:
		return
	var w := Wreck.new()
	w.ctx = ctx
	w.art = v.art_node()
	ctx.add(w, "mid")
	ctx.follow_trap(w, int(goal["id"]), {"at": "feet"})


## „klucz +N”: ile życia naprawdę wróciło.
func _gain(ctx: RefCounted, goal: Dictionary, hp: int) -> void:
	if hp <= 0:
		return
	await ctx.wait(ctx.param("gain_delay_s"))
	var g: Dictionary = ctx.trap_at(int(goal["id"]))
	if g.is_empty():
		return
	var box := SchemBits.box(Pal.VOID, 3, Vector4(6, 0, 8, 0), Pal.GRACE)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var row := HBoxContainer.new()
	row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	row.add_child(UiBits.icon(&"icon_repair", 1))
	row.add_child(UiBits.label("+%d" % hp, &"LabelTitle", Pal.BONE))
	box.add_child(row)
	ctx.add(box, "over")
	box.reset_size()
	ctx.follow_trap(box, int(goal["id"]), {"at": "head", "seconds": ctx.param("gain_s"),
		"offset": Vector2(-box.size.x * 0.5, -box.size.y - ctx.param("gain_up"))})


## Fiolka na czas przyspieszenia; ponowne odpalenie napełnia tę samą.
func _vial(ctx: RefCounted, id: int) -> void:
	var key := "DistillateVial%d" % id
	var old: Node = ctx.mid.get_node_or_null(key)
	if old != null and not old.is_queued_for_deletion():
		return
	var v := Vial.new()
	v.name = key
	v.ctx = ctx
	v.machine = id
	ctx.add(v, "mid")
	ctx.follow_trap(v, id, {"at": "feet", "buff": HASTE})


## Klatka `i` taśmy `name` kotwicą w punkcie (0, 0) węzła.
static func _frame(ci: Control, ctx: RefCounted, name: String, i: int) -> void:
	var c: Dictionary = ctx.cfg["tapes"][name]
	var size := Vector2(float(c["frame_w"]), float(c["frame_h"]))
	var a: Array = c["anchor"]
	ci.draw_texture_rect_region(load(str(c["texture"])), Rect2(-Vector2(float(a[0]), float(a[1])), size),
		Rect2(Vector2(i * size.x, 0), size))


## Słupek cieczy w kolbie destylatora.
class Flask:
	extends Control

	var ctx: RefCounted
	var _level := 0
	var _drain_t := INF

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func drain() -> void:
		if not ctx.still:
			_drain_t = 0.0

	func show_level(m: Dictionary) -> void:
		var a: Dictionary = m.get("ability", {})
		visible = not a.is_empty() and not bool(m.get("broken", false))
		if not visible:
			return
		var top := _last()
		_level = top if bool(a["ready"]) else clampi(int(top * float(a["count"]) / maxf(1.0, float(a["need"]))), 0, top)
		var v: MachineView = ctx.hub.floor_view.view(ctx.machine)
		if v != null:  # drgnięcie po ciosie
			rotation = v.art_node().rotation

	func _last() -> int:
		return int(ctx.cfg["tapes"]["level"]["frames"]) - 1

	func _process(delta: float) -> void:
		_drain_t += delta
		queue_redraw()

	func _draw() -> void:
		var left := _last() - int(_drain_t * float(ctx.cfg["tapes"]["level"]["fps"])) if _drain_t < 1.0 else 0
		_frame(self, ctx, "level", maxi(_level, left))


## Łuk cieczy z taśmy `pour` dopasowany do miejsca sąsiada kolumnami po 2 px (bez obracania pikseli); w tej samej
## kolumnie posadzki łuk idzie pionowo i wygina się w bok.
class Stream:
	extends Control

	const PX := 2.0

	var ctx: RefCounted
	var from := Vector2.ZERO
	var to := Vector2.ZERO
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		var c: Dictionary = ctx.cfg["tapes"]["pour"]
		var life: float = 0.5 if ctx.still else ctx.param("pour_delay_s") + float(c["frames"]) / float(c["fps"])
		if _t >= life:
			queue_free()
		queue_redraw()

	func _draw() -> void:
		var c: Dictionary = ctx.cfg["tapes"]["pour"]
		var late := _t - float(ctx.param("pour_delay_s"))
		if late < 0.0 and not ctx.still:
			return
		var f := int(c["still"]) if ctx.still else mini(int(late * float(c["fps"])), int(c["frames"]) - 1)
		var size := Vector2(float(c["frame_w"]), float(c["frame_h"]))
		var up := float((c["anchor"] as Array)[1])
		var d := to - from
		var flat := absf(d.x) >= size.x * 0.5
		var x_axis := Vector2(signf(d.x), 0) if flat else Vector2(0, signf(d.y))
		draw_set_transform_matrix(Transform2D(x_axis, Vector2.DOWN if flat else Vector2.LEFT, from))
		var tex := load(str(c["texture"])) as Texture2D
		var n := maxi(1, int((absf(d.x) if flat else absf(d.y)) / PX))
		var rise := d.y if flat else -d.x
		for i in n:
			var k := float(i) / n
			var src := Rect2(f * size.x + floorf(k * size.x / PX) * PX, 0, PX, size.y)
			draw_texture_rect_region(tex, Rect2(i * PX, snappedf(rise * k, PX) - up, PX, size.y), src)


## Kopia zepsutej pułapki: ta sama szarość i przechył co MachineHealthView.
class Wreck:
	extends Control

	var ctx: RefCounted
	var art: TextureRect
	var _copy := TextureRect.new()
	var _t := 0.0

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _ready() -> void:
		var mat := ShaderMaterial.new()
		mat.shader = MachineHealthView.SHADER
		mat.set_shader_parameter(&"dead_tint", Pal.ASH_LIGHT)
		mat.set_shader_parameter(&"dead", 1.0)
		_copy.material = mat
		_copy.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_copy.texture = art.texture
		_copy.texture_filter = art.texture_filter
		_copy.expand_mode = art.expand_mode
		_copy.stretch_mode = art.stretch_mode
		_copy.size = art.size
		_copy.position = art.position - MachineView.V6_BASE
		_copy.pivot_offset = Vector2(art.size.x * 0.5, art.size.y)
		_copy.rotation_degrees = MachineHealthView.DEAD_TILT
		add_child(_copy)
		art.visible = false

	func _exit_tree() -> void:
		if is_instance_valid(art):
			art.visible = true

	func _process(delta: float) -> void:
		_t += delta
		if _t >= ctx.param("wreck_s"):
			queue_free()
			return
		var shiver := _t - float(ctx.param("patch_delay_s"))
		if shiver > 0.0:
			var side := 1.0 if int(shiver / maxf(ctx.param("shiver_step_s"), 0.01)) % 2 == 0 else -1.0
			_copy.rotation_degrees = MachineHealthView.DEAD_TILT + side * ctx.param("shiver_deg")


## Fiolka destylatu przypięta do przyspieszonej pułapki: słupek = ile zostało, dwie strzałki = szybciej.
class Vial:
	extends Control

	const GLASS := Vector2(24, 52)
	const CAP := Vector2(28, 6)
	const PX := 2.0
	const ARROW := 5  # połowa wysokości strzałki w klockach

	var ctx: RefCounted
	var machine := -1
	var _t := 0.0
	var _left := 0.0
	var _total := 0.01

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE

	func _process(delta: float) -> void:
		_t += delta
		_left = 0.0
		for b: Dictionary in ctx.machine_json(machine).get("buffs", []):
			if str(b["id"]) == HASTE:
				_left = float(b["left_s"])
		_total = maxf(_total, _left)
		visible = (ctx.still or _t >= ctx.param("patch_delay_s")) and Run.phase != null and Run.phase.is_fighting()
		queue_redraw()

	func _draw() -> void:
		var at := Vector2(ctx.param("vial_x"), ctx.param("vial_y"))  # lewy górny róg szkła
		var c: Dictionary = ctx.cfg["tapes"]["level"]
		var glass := Rect2(at, GLASS)
		# rurka do pułapki
		draw_rect(Rect2(at + Vector2(-14, 36), Vector2(16, 8)), Pal.VOID)
		draw_rect(Rect2(at + Vector2(-14, 38), Vector2(16, 4)), Pal.STEEL_DARK)
		draw_rect(glass.grow(PX), Pal.VOID)
		var i := clampi(ceili((int(c["frames"]) - 1) * _left / _total), 0, int(c["frames"]) - 1)
		draw_texture_rect_region(load(str(c["texture"])), glass, Rect2(Vector2(i * GLASS.x, 0), GLASS))
		for y: float in [at.y - CAP.y, at.y + GLASS.y]:
			var r := Rect2(Vector2(at.x + (GLASS.x - CAP.x) * 0.5, y), CAP)
			draw_rect(r.grow(PX), Pal.VOID)
			draw_rect(r, Pal.STEEL_DARK)
			draw_rect(Rect2(r.position, Vector2(CAP.x, PX)), Pal.STEEL)
		var lit := 0 if ctx.still else int(_t / maxf(ctx.param("arrow_s"), 0.01)) % 2
		for k in 2:
			_arrow(at + Vector2(k * 12, -30), Pal.GRACE if ctx.still or k == lit else Pal.GRACE_DARK)

	func _arrow(at: Vector2, tint: Color) -> void:
		for pass_i in 2:
			for y in ARROW * 2 - 1:
				var x := (ARROW - 1 - absi(y - ARROW + 1)) * PX
				var r := Rect2(at + Vector2(x, y * PX), Vector2(6, PX))
				draw_rect(r.grow(PX) if pass_i == 0 else r, Pal.VOID if pass_i == 0 else tint)
