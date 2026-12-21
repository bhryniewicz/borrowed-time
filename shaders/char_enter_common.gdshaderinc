// Wspólne dla shaderów wejścia postaci (char_enter_*, char_fog_transition): kadr ilustracji i szum.
// Kadr: `zoom` – powiększenie całości, `breath` – dodatkowe powiększenie postaci (elipsa `fig`: środek xy i promień
// zw w UV, miękki brzeg) względem tła – lekka paralaksa „żywej” ilustracji. zoom = 1 i breath = 0 → piksel w piksel.
uniform float zoom = 1.0;
uniform float breath = 0.0;
uniform vec4 fig = vec4(0.62, 0.55, 0.28, 0.6);

float figure_mask(vec2 uv) {
	return 1.0 - smoothstep(0.45, 1.25, length((uv - fig.xy) / fig.zw));
}

vec2 frame_uv(vec2 uv) {
	vec2 q = (uv - 0.5) / zoom + 0.5;
	return q - (q - vec2(fig.x, 1.0)) * breath * figure_mask(q);
}

float e_hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float e_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(e_hash(i), e_hash(i + vec2(1.0, 0.0)), f.x),
			mix(e_hash(i + vec2(0.0, 1.0)), e_hash(i + vec2(1.0)), f.x), f.y);
}

float e_fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int k = 0; k < 4; k++) {
		v += a * e_noise(p);
		p = p * 2.07 + vec2(3.1, 7.7);
		a *= 0.5;
	}
	return v / 0.9375;
}
