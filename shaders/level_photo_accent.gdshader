// Zdjęcie na druku zlecenia (LevelOrderForm, 21.12.2026): ten sam obraz Kręgu, na trudniejszych poziomach coraz mocniej
// zabarwiony (`tint` z Pal) i ciemniejszy w cieniach. `amount` 0 = oryginał. Ilustracja świata (filtr liniowy).
shader_type canvas_item;

uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform vec4 tint : source_color = vec4(0.7, 0.1, 0.1, 1.0);

varying vec4 v_mod;  // modulate rodzica (przyciemnienie druku)

void vertex() {
	v_mod = COLOR;
}

void fragment() {
	vec4 img = texture(TEXTURE, UV);
	float l = dot(img.rgb, vec3(0.299, 0.587, 0.114));
	vec3 duo = tint.rgb * smoothstep(0.02, 0.55, l) * 1.05 + vec3(smoothstep(0.55, 1.0, l) * 0.12);
	COLOR = vec4(mix(img.rgb, duo, amount), img.a) * v_mod;
}
