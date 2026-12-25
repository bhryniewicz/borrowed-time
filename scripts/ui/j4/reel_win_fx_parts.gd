# ReelWinFxParts – cząsteczki „wygranych v2”: jednorazowe wyrzuty CPUParticles2D (działa w opengl3 i w nagraniu
# --write-movie) z rampami barw z tokenów Pal (przejścia + zanik alfy). Rodzaje: iskra (wzdłuż ruchu), krew (ciężka,
# spada), żar (unosi się), popiół (płatki), ognik duszy (zieleń łaski, unosi się), ziarno piasku (spada).
# „Los” – stałe ziarno z numeru pociągnięcia (use_fixed_seed), bez randi/randf. „Ogranicz ruch” – brak cząstek.
class_name ReelWinFxParts
extends Node2D

## rodzaj → [grawitacja y, tłumienie, tekstura]
const KINDS := {
	&"spark": [380.0, 90.0, &"streak"],
	&"blood": [1300.0, 30.0, &"round"],
	&"ember": [-70.0, 25.0, &"round"],
	&"ash": [30.0, 18.0, &"round"],
	&"wisp": [-160.0, 40.0, &"round"],
	&"grain": [700.0, 10.0, &"round"],
	&"coin": [1300.0, 30.0, &"round"],
	&"shard": [1500.0, 12.0, &"round"],
}
## rodzaj → część Animatora (`reel_winfx_p_*`, biała maska; brak – miękka plama z ReelWinFxKit)
const TEX := {&"spark": &"reel_winfx_p_spark", &"blood": &"reel_winfx_p_drop", &"ember": &"reel_winfx_p_ember",
	&"ash": &"reel_winfx_p_ash", &"wisp": &"reel_winfx_p_ember", &"shard": &"reel_winfx_p_shard"}
const ADD := [&"spark", &"ember", &"wisp"]

var salt := 0
var _n := 0
var _ramps: Dictionary = {}
var _add_mat: CanvasItemMaterial


func _init() -> void:
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	_ramps[&"spark"] = _ramp([Pal.BONE, Pal.ALARM, Pal.BLOOD], [1.0, 1.0, 0.0])
	_ramps[&"blood"] = _ramp([Pal.ALARM, Pal.BLOOD, Pal.SCAB], [1.0, 1.0, 0.0])
	_ramps[&"ember"] = _ramp([Pal.BONE, Pal.ALARM, Pal.SCAB_DARK], [1.0, 0.9, 0.0])
	_ramps[&"ash"] = _ramp([Pal.ASH_LIGHT, Pal.PANEL, Pal.VOID], [0.0, 0.85, 0.0])
	_ramps[&"wisp"] = _ramp([Pal.BONE, Pal.GRACE, Pal.GRACE_DARK], [1.0, 0.8, 0.0])
	_ramps[&"grain"] = _ramp([Pal.BONE, Pal.BONE_SHADE, Pal.FLESH], [1.0, 1.0, 0.0])
	_ramps[&"coin"] = _ramp([Pal.BONE_SHADE, Pal.GOLD, Pal.GOLD_DARK], [1.0, 1.0, 0.0])
	_ramps[&"shard"] = _ramp([Pal.FLESH_DARK, Pal.FLESH_DARK, Pal.INK], [1.0, 1.0, 0.0])
	_add_mat = CanvasItemMaterial.new()
	_add_mat.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD


static func _ramp(cols: Array, alphas: Array) -> Gradient:
	var g := Gradient.new()
	var offs := PackedFloat32Array()
	var cs := PackedColorArray()
	for i in cols.size():
		offs.append(float(i) / float(cols.size() - 1))
		cs.append(Color(cols[i] as Color, float(alphas[i])))
	if float(alphas[0]) <= 0.0:  # popiół: wejście z alfy 0
		offs[1] = 0.12
	g.offsets = offs
	g.colors = cs
	return g


func clear() -> void:
	for c in get_children():
		c.queue_free()
	_n = 0


## Wyrzut `n` cząstek rodzaju `kind` z punktu `at` (albo z punktów `pts`, gdy niepuste): kierunek `dir`, rozrzut
## `spread` (rad, pół-kąt), prędkość `vel` (min, max px/s), życie `life` (min, max s), rozmiar `size` (px), pole
## rozrzutu `box` (półwymiary px).
func burst(kind: StringName, at: Vector2, n: int, dir: Vector2, spread: float, vel: Vector2, life: Vector2,
		size: Vector2, box := Vector2.ZERO, pts := PackedVector2Array()) -> CPUParticles2D:
	if n <= 0 or Settings.reduce_motion:
		return null
	var k: Array = KINDS[kind]
	var p := CPUParticles2D.new()
	p.position = at
	p.amount = n
	p.one_shot = true
	p.explosiveness = 0.92
	p.lifetime = life.y
	p.lifetime_randomness = clampf(1.0 - life.x / life.y, 0.0, 1.0)
	p.local_coords = false
	p.use_fixed_seed = true
	_n += 1
	p.seed = int(ReelWinFxKit.hash01(salt, _n) * 100000.0) + _n
	p.direction = dir.normalized()
	p.spread = rad_to_deg(spread)
	p.initial_velocity_min = vel.x
	p.initial_velocity_max = vel.y
	p.gravity = Vector2(0, float(k[0]))
	p.damping_min = float(k[1]) * 0.5
	p.damping_max = float(k[1])
	var tid: StringName = TEX.get(kind, &"")
	var own := tid != &"" and kind != &"spark" and UiAssets.has_file(tid)
	p.texture = UiAssets.texture(tid) if own else ReelWinFxKit.soft(k[2])
	var tex_w := p.texture.get_size().x if own else (8.0 if k[2] == &"streak" else 64.0)
	if ADD.has(kind):
		p.material = _add_mat
	p.scale_amount_min = size.x / tex_w
	p.scale_amount_max = size.y / tex_w
	var sc := Curve.new()
	sc.add_point(Vector2(0.0, 1.0))
	sc.add_point(Vector2(1.0, 0.35 if kind == &"blood" else 0.6))
	p.scale_amount_curve = sc
	p.color_ramp = _ramps[kind]
	p.particle_flag_align_y = kind == &"spark" or (kind == &"blood" and own)
	if kind == &"ash" or kind == &"shard":
		p.angular_velocity_min = -180.0
		p.angular_velocity_max = 180.0
		p.angle_max = 360.0
	if not pts.is_empty():
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_POINTS
		p.emission_points = pts
	elif box != Vector2.ZERO:
		p.emission_shape = CPUParticles2D.EMISSION_SHAPE_RECTANGLE
		p.emission_rect_extents = box
	p.finished.connect(p.queue_free)
	add_child(p)
	p.emitting = true
	return p
