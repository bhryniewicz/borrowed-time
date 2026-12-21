# ScarTreeMockBrush – malowanie pędzlem w makietach ekranu trwałych ulepszeń (21.12.2026, MAKIETA DO DECYZJI AUTORA).
# Jedno szerokie, mocne pociągnięcie (`scar_mock_brush`: R = czas dotarcia farby, A = włosie) odsłania grafikę:
#   reveal – przed czołem pędzla nic nie widać (blizna na skórze – koncepcja A),
#   recolor – przed czołem szary, zgaszony rysunek, za nim pełny kolor (towar w niszy – koncepcja C).
# swipe() – sama smuga krwi, która przechodzi i wsiąka. „Ogranicz ruch” – od razu stan końcowy.
class_name ScarTreeMockBrush
extends RefCounted

const BRUSH_ID := &"scar_mock_brush"
const PAINT_S := 0.32  # ROBOCZE: czas pociągnięcia
const SOAK_S := 0.5  # ROBOCZE: wsiąkanie smugi
const CODE := """
shader_type canvas_item;
uniform sampler2D brush : filter_linear, repeat_disable;
uniform float t = 1.0;
uniform float soak = 0.0;
uniform int mode = 0;
uniform float dim = 0.4;
uniform vec4 tint : source_color = vec4(1.0);
varying vec4 mod;
void vertex() {
	mod = COLOR;
}
void fragment() {
	vec4 b = texture(brush, UV);
	float k = t * 1.15;
	float on = smoothstep(b.r - 0.02, b.r + 0.02, k);
	float wet = on * (1.0 - smoothstep(b.r, b.r + 0.4, k)) * step(t, 0.999);
	vec4 c = texture(TEXTURE, UV);
	if (mode == 0) {
		COLOR = vec4(c.rgb * (1.0 + wet * 0.9), c.a * on);
	} else if (mode == 1) {
		vec3 g = vec3(dot(c.rgb, vec3(0.299, 0.587, 0.114))) * dim * tint.rgb;
		COLOR = vec4(mix(g, c.rgb * (1.0 + wet * 0.8), on), c.a);
	} else {
		float dry = smoothstep(soak - 0.25, soak, b.r * 0.4 + b.a * 0.6);
		COLOR = vec4(tint.rgb * (0.75 + wet * 0.8), b.a * on * (1.0 - soak) * dry);
	}
	COLOR *= mod;
}
"""

static var _shader: Shader


static func _mat(mode: int, t: float) -> ShaderMaterial:
	if _shader == null:
		_shader = Shader.new()
		_shader.code = CODE
	var m := ShaderMaterial.new()
	m.shader = _shader
	m.set_shader_parameter(&"brush", UiAssets.texture(BRUSH_ID))
	m.set_shader_parameter(&"mode", mode)
	m.set_shader_parameter(&"t", t)
	return m


static func reveal(t: float) -> ShaderMaterial:
	return _mat(0, t)


static func recolor(t: float, dim: float, tint: Color) -> ShaderMaterial:
	var m := _mat(1, t)
	m.set_shader_parameter(&"dim", dim)
	m.set_shader_parameter(&"tint", tint)
	return m


## Puszcza farbę na materiale `m` (t 0 → 1).
static func paint(host: Node, m: ShaderMaterial, delay := 0.0) -> void:
	if Settings.reduce_motion:
		m.set_shader_parameter(&"t", 1.0)
		return
	m.set_shader_parameter(&"t", 0.0)
	var tw := host.create_tween()
	tw.tween_interval(delay)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter(&"t", v), 0.0, 1.0, PAINT_S)


## Szeroka smuga farby na środku `at`, znika sama.
static func swipe(host: Control, at: Vector2, box: Vector2, angle: float, col: Color) -> void:
	if Settings.reduce_motion:
		return
	var r := TextureRect.new()
	r.texture = UiAssets.texture(BRUSH_ID)
	r.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	r.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	r.size = box
	r.pivot_offset = box * 0.5
	r.position = at - box * 0.5
	r.rotation = angle
	var m := _mat(2, 0.0)
	m.set_shader_parameter(&"tint", col)
	r.material = m
	host.add_child(r)
	var tw := r.create_tween()
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter(&"t", v), 0.0, 1.0, PAINT_S * 0.8)
	tw.tween_method(func(v: float) -> void: m.set_shader_parameter(&"soak", v), 0.0, 1.0, SOAK_S)
	tw.tween_callback(r.queue_free)
