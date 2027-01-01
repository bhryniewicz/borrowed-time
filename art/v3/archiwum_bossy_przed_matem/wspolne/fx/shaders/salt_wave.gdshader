// Solny odrzut Pompy solnej (scripts/ui/trap_abilities/salt_pump.gd): wał soli biegnie po posadzce od Maszyny do brzegu
// jej zasięgu, za nim zostaje kruszejący nalot. Nic nie wychodzi poza koło `radius`. Kratka 2 px i te same tony co taśmy
// pułapek; barwy z Pal ustawia skrypt.
shader_type canvas_item;

uniform vec2 rect_px = vec2(900.0);  // prostokąt węzła, Maszyna w środku
uniform float radius = 420.0;
uniform float front = 0.0;   // dokąd doszedł wał (px)
uniform float power = 1.0;   // 1 = pełny wał, 0 = opadł
uniform float crust = 1.0;   // 1 = świeży nalot, 0 = zniknął
uniform float height = 46.0; // wysokość wału
uniform vec4 edge : source_color = vec4(0.1, 0.1, 0.11, 1.0);
uniform vec4 low : source_color = vec4(0.3, 0.3, 0.36, 1.0);
uniform vec4 mid : source_color = vec4(0.55, 0.57, 0.66, 1.0);
uniform vec4 high : source_color = vec4(0.95, 0.85, 0.85, 1.0);

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

// Wysokość wału w kierunku `d` od Maszyny.
float crest(vec2 d) {
	vec2 n = normalize(d + 0.001);
	return height * (0.45 + 0.75 * vnoise(n * 9.0 + 3.0) * vnoise(n * 23.0 + 11.0) * 1.6);
}

void fragment() {
	vec2 p = floor(UV * rect_px / 2.0) * 2.0 - rect_px * 0.5;
	float r = length(p);
	vec4 col = vec4(0.0);
	float grain = hash(p + 7.0);
	// nalot: łaty soli za wałem, kruszą się od cieńszych miejsc
	float patchy = vnoise(p / vec2(46.0, 24.0)) * 0.62 + vnoise(p / vec2(13.0, 7.0)) * 0.38;
	float need = mix(1.0, 0.56, crust) + 0.10 * smoothstep(0.0, radius, r);
	if (r < front && patchy > need) {
		col = mix(low, mid, step(0.5, grain) * 0.6 + 0.2);
		if (grain > 0.94) {
			col = high;
		}
		col.a = 0.55;
	}
	// wał: piksel należy do ściany, gdy punkt posadzki pod nim leży na froncie
	float on = -1.0;
	for (int i = 0; i < 12; i++) {
		float h = float(i) * 4.0;
		vec2 foot = p + vec2(0.0, h);
		float top = crest(foot) * power;
		float d = length(foot) - front;
		if (abs(d) < 7.0 && h <= top && top > 3.0) {
			on = h / max(top, 1.0);
			break;
		}
	}
	if (on >= 0.0 && power > 0.0) {
		float streak = vnoise(vec2(atan(p.y, p.x) * front / 7.0, 2.0)) * 0.5 + grain * 0.25;
		float lit = on * 0.8 + streak * 0.55 - max(p.y, 0.0) / radius * 0.1;
		vec3 c = lit > 0.86 ? high.rgb : (lit > 0.42 ? mid.rgb : low.rgb);
		if (on == 0.0 && length(p) > front + 3.0) {
			c = edge.rgb;
		}
		col = vec4(c, step(grain, power * 2.2));
	}
	// pył nad grzbietem
	float dust = length(p + vec2(0.0, height * 0.9)) - front;
	if (col.a == 0.0 && abs(dust + 8.0) < 22.0 && grain > 0.93 && power > 0.15) {
		col = vec4(high.rgb, 1.0);
	}
	COLOR = r <= radius ? col : vec4(0.0);
}
