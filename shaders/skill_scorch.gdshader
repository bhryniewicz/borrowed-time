// Osmalenie posadzki po piorunie: R = sadza, G = pęknięcia. Alfa rysowania = siła śladu, czerwony kanał rysowania =
// żar pęknięć (1 świeży … 0 zimny).
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform vec4 c_soot : source_color;
uniform vec4 c_hot : source_color;
uniform vec4 c_ember : source_color;
varying vec4 k;

void vertex() {
	k = COLOR;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float a = clamp(t.r * 0.80 + t.g * 0.55, 0.0, 0.92) * k.a;
	float g = t.g * t.g;
	vec3 glow = mix(c_ember.rgb, c_hot.rgb, smoothstep(0.55, 1.0, k.r)) * g * smoothstep(0.0, 0.45, k.r) * k.a;
	COLOR = vec4(c_soot.rgb * a * (1.0 - g) + glow, a);
}
