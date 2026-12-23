// Światło kogutów alarmowych (ControllerVisitFx): dwa snopy obracające się wokół lamp, dodawane do obrazu.
shader_type canvas_item;
render_mode blend_add, unshaded;

uniform vec4 color : source_color = vec4(1.0);
uniform vec2 rect_px = vec2(1920.0, 1080.0);
uniform vec2 lamp_a = vec2(0.0);
uniform vec2 lamp_b = vec2(0.0);
uniform float angle = 0.0;
uniform float power = 0.0;
uniform float reach = 1300.0;
uniform float ambient = 0.10;

float lamp(vec2 p, vec2 at, float a) {
	vec2 d = p - at;
	float l = length(d);
	float c = dot(d / max(l, 1.0), vec2(cos(a), sin(a)));
	float cone = smoothstep(0.90, 1.0, abs(c)) * (c > 0.0 ? 1.0 : 0.45);
	float fall = 1.0 - smoothstep(0.0, reach, l);
	return cone * fall * fall * 0.75 + exp(-l / 110.0) * 0.55;
}

void fragment() {
	vec2 p = UV * rect_px;
	float k = lamp(p, lamp_a, angle) + lamp(p, lamp_b, 3.14159 - angle) + ambient;
	COLOR = vec4(color.rgb * k * power, 1.0);
}
