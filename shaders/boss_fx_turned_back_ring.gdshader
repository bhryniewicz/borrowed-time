// Obręcz Odwróconego na posadzce: `fill` 0–1 = odliczanie do wbicia (łuk od góry zgodnie z zegarem), reszta przygaszona.
shader_type canvas_item;

uniform float fill : hint_range(0.0, 1.0) = 1.0;
uniform float dim : hint_range(0.0, 1.0) = 0.25;
uniform float power : hint_range(0.0, 3.0) = 1.0;

void fragment() {
	vec2 p = UV - 0.5;
	float a = atan(p.x, -p.y) / TAU;
	a = a < 0.0 ? a + 1.0 : a;
	float on = step(a, fill);
	vec4 c = texture(TEXTURE, UV);
	float g = dot(c.rgb, vec3(0.3, 0.5, 0.2));
	c.rgb = mix(vec3(g) * vec3(0.9, 0.62, 0.8), c.rgb * power, on);
	c.a *= mix(dim, 1.0, on);
	COLOR = c * COLOR;
}
