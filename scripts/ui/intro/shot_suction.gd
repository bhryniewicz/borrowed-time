# Ujęcie 3: ssawka rusza – wir łapie demona, ciało się rozciąga i znika w lejku, a zgrubienie jedzie wężem do kapsuły.
extends "res://scripts/ui/intro/intro_stage.gd"

const PULL := preload("res://shaders/intro_pull.gdshader")
const VORTEX := preload("res://shaders/intro_vortex.gdshader")
const ON_AT := 0.6
const GRIP_AT := 1.3
const GO_AT := 2.5
const IN_AT := 3.75
const GULP_AT := 4.35
const GRID := 28

var _guy: Sprite2D
var _pal: Sprite2D
var _hose: Sprite2D
var _demon: MeshInstance2D
var _pull: ShaderMaterial
var _wind: ColorRect
var _spin: ShaderMaterial
var _mouth_glow: Sprite2D
var _cap_glow: Sprite2D
var _embers: Node2D
var _mouth := Vector2.ZERO
var _reach := 1.0


func build() -> void:
	layer(&"intro_s3_bg")
	_mouth = point(&"intro_s3_bg", "mouth")
	var aim := point(&"intro_s3_bg", "demon")
	_reach = _mouth.distance_to(aim)
	var ax := (aim - _mouth).normalized()
	_demon = _grid(&"intro_s3_demon")
	_pull = ShaderMaterial.new()
	_pull.shader = PULL
	_pull.set_shader_parameter(&"mouth", _mouth)
	_pull.set_shader_parameter(&"axis", ax)
	_pull.set_shader_parameter(&"reach", _reach)
	_pull.set_shader_parameter(&"tint", Pal.GRACE)
	_demon.material = _pull
	_spin = ShaderMaterial.new()
	_spin.shader = VORTEX
	for c: Array in [[&"deep", Pal.GRACE_DARK.darkened(0.55)], [&"mid", Pal.GRACE_DARK], [&"lite", Pal.GRACE]]:
		_spin.set_shader_parameter(c[0], c[1])
	_wind = ColorRect.new()
	_wind.size = Vector2(_reach * 1.15, 760)
	_wind.pivot_offset = Vector2(0, 380)
	_wind.rotation = ax.angle()
	_wind.material = _spin
	_wind.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_spin.set_shader_parameter(&"box", _wind.size)
	add_child(_wind)
	_mouth_glow = glow(Color(Pal.GRACE, 0.75), 560.0)
	_pal = layer(&"intro_s3_pal")
	_guy = layer(&"intro_s3_guy")
	_hose = layer(&"intro_s3_hose")
	_cap_glow = glow(Color(Pal.GRACE, 0.8), 520.0)
	_embers = embers(22, Color(Pal.GRACE, 0.7))
	layer(&"intro_s3_fg", 1.7)


## Siatka z obrazem warstwy – shader przesuwa jej wierzchołki.
func _grid(id: StringName) -> MeshInstance2D:
	var e := UiAssets.entry(id)
	var at := vec(e.get("at", [0, 0]))
	var px := vec(e.get("size", [1, 1]))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for y in GRID + 1:
		for x in GRID + 1:
			var uv := Vector2(x, y) / GRID
			st.set_uv(uv)
			st.add_vertex(Vector3(at.x + px.x * uv.x, at.y + px.y * uv.y, 0))
	for y2 in GRID:
		for x2 in GRID:
			var i := y2 * (GRID + 1) + x2
			for k: int in [i, i + 1, i + GRID + 1, i + 1, i + GRID + 2, i + GRID + 1]:
				st.add_index(k)
	var m := MeshInstance2D.new()
	m.name = String(id)
	m.mesh = st.commit()
	m.texture = tex(id)
	m.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(m)
	return m


func still() -> float:
	return 2.75


func apply(t: float) -> void:
	cue(t, ON_AT, "intro_vacuum")
	cue(t, GO_AT, "intro_pull")
	cue(t, IN_AT, "intro_gulp")
	var on := soft(t, ON_AT, ON_AT + 0.5)
	var off := soft(t, IN_AT + 0.15, IN_AT + 0.7)
	var hum := on * (1.0 - off)
	cam(Vector2(30.0 - 13.0 * t, 0) + shake(t, IN_AT, 22.0, 0.45) + shake(t, GULP_AT, 9.0),
			1.0 + 0.045 * soft(t, GO_AT - 0.4, IN_AT))
	var grip := soft(t, GRIP_AT, GRIP_AT + 0.5)
	var tug := 0.5 + 0.5 * sin(t * 7.0)
	var s := 0.16 * grip * (0.65 + 0.35 * tug) + 0.90 * pow(seg(t, GO_AT, IN_AT), 1.5)
	_pull.set_shader_parameter(&"pull", s)
	_pull.set_shader_parameter(&"clock", t)
	_pull.set_shader_parameter(&"green", 0.75 * soft(t, GO_AT, IN_AT))
	_demon.visible = t < IN_AT + 0.02
	_demon.position = spot(Vector2(0, 10.0 * sin(t * 2.4) * (1.0 - grip)))
	_demon.scale = Vector2.ONE * mag()
	_wind.position = spot(_mouth) - _wind.pivot_offset
	_wind.scale = Vector2.ONE * mag()
	_spin.set_shader_parameter(&"clock", t)
	_spin.set_shader_parameter(&"power", hum)
	_mouth_glow.position = spot(_mouth)
	var burst := (1.0 - seg(t, IN_AT, IN_AT + 0.4)) * float(t >= IN_AT)
	_mouth_glow.modulate.a = hum * (0.55 + 0.2 * sin(t * 23.0)) + 0.9 * burst
	# ekipa: drży, przy końcu zapiera się, połknięcie odrzuca
	var kick := soft(t, IN_AT, IN_AT + 0.08) - soft(t, IN_AT + 0.1, IN_AT + 0.6)
	var back := Vector2(-16.0 * soft(t, GO_AT, IN_AT) - 26.0 * kick, 0)
	var jit := Vector2(sin(t * 67.0), cos(t * 59.0)) * 2.4 * hum
	nudge(_guy, back * 0.4 + jit)
	nudge(_hose, back * 0.2 + jit * 0.5)
	nudge(_pal, jit * 0.4)
	var g := seg(t, IN_AT + 0.08, GULP_AT)
	_hose.frame = 0 if g <= 0.0 or g >= 1.0 else 1 + mini(8, int(g * 9.0))
	_cap_glow.position = spot(Vector2(190, 900))
	var gulp := soft(t, GULP_AT - 0.05, GULP_AT + 0.1) * (1.0 - 0.45 * soft(t, GULP_AT + 0.1, GULP_AT + 0.6))
	_cap_glow.modulate.a = 0.15 * hum + gulp
	_embers.modulate.a = hum
	show_embers(_embers, t * 2.0)
