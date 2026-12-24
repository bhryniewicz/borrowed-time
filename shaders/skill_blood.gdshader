// Krew z taśm skill_rain (R światło na bryle, G połysk, B krycie); alfa rysowania = krycie całości, czerwony kanał
// rysowania = jasność.
shader_type canvas_item;
render_mode unshaded;

uniform vec4 c_deep : source_color;
uniform vec4 c_blood : source_color;
uniform vec4 c_shine : source_color;
varying vec4 k;

void vertex() {
	k = COLOR;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float s = t.r / max(t.b, 0.01);
	vec3 c = mix(c_deep.rgb * 0.7, c_blood.rgb, smoothstep(0.15, 0.85, s)) + c_shine.rgb * t.g * 0.8;
	COLOR = vec4(c * k.r, t.b * k.a);
}
