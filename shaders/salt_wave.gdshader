// Solny odrzut Pompy solnej (scripts/ui/trap_abilities/salt_pump.gd): wał soli biegnie po posadzce od Maszyny do brzegu
// jej zasięgu, za nim zostaje kruszejący nalot. Nic nie wychodzi poza koło `radius`. Mat (1.01.2027): gładkie brzegi, trzy płaskie
// tony i ciemny kontur, bez ziarna; barwy z Pal ustawia skrypt.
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

float over(float v, float at_v) {
	float w = max(fwidth(v), 0.0001);
	return smoothstep(at_v - w, at_v + w, v);
}

// Okrągłe grudki w losowych miejscach kratki `cell`.
float lumps(vec2 p, float cell, float r_px, float share) {
	vec2 c = floor(p / cell);
	float k = hash(c + 3.0);
	vec2 spot = (c + 0.3 + 0.4 * vec2(hash(c), hash(c + 19.0))) * cell;
	float r = k < share ? r_px * (0.6 + 0.8 * hash(c + 41.0)) : -2.0;
	return 1.0 - smoothstep(r - 0.7, r + 0.7, length(p - spot));
}

void fragment() {
	vec2 p = UV * rect_px - rect_px * 0.5;
	float r = length(p);
	vec4 col = vec4(0.0);
	// nalot: łaty soli za wałem, kruszą się od cieńszych miejsc; ciemny brzeg, jeden jaśniejszy ton w środku
	float patchy = vnoise(p / vec2(46.0, 24.0)) * 0.8 + vnoise(p / vec2(20.0, 11.0)) * 0.2;
	float need = mix(1.0, 0.56, crust) + 0.10 * smoothstep(0.0, radius, r);
	float there = over(patchy, need) * (1.0 - step(front, r));
	col = vec4(mix(edge.rgb, mix(low.rgb, mid.rgb, 0.35), over(patchy, need + 0.035)), there * 0.6);
	col.rgb = mix(col.rgb, mid.rgb, over(patchy, need + 0.14));
	// wał: piksel należy do ściany, gdy punkt posadzki pod nim leży na froncie
	float on = -1.0;
	float top_px = 1.0;
	for (int i = 0; i < 32; i++) {
		float h = float(i) * 1.5;
		vec2 foot = p + vec2(0.0, h);
		float top = crest(foot) * power;
		if (abs(length(foot) - front) < 7.0 && h <= top && top > 3.0) {
			on = h / max(top, 1.0);
			top_px = top;
			break;
		}
	}
	if (on >= 0.0 && power > 0.0) {
		float streak = vnoise(vec2(atan(p.y, p.x) * front / 14.0, 2.0));
		float lit = on * 0.8 + streak * 0.4 - max(p.y, 0.0) / radius * 0.1;
		vec3 c = mix(low.rgb, mid.rgb, over(lit, 0.45));
		c = mix(c, high.rgb, over(lit, 0.88));
		if ((on == 0.0 && r > front + 4.5) || (1.0 - on) * top_px < 2.5) {
			c = edge.rgb;
		}
		col = vec4(c, smoothstep(0.0, 0.45, power));
	}
	// grudki nad grzbietem
	float dust = length(p + vec2(0.0, height * 0.9)) - front;
	if (on < 0.0 && abs(dust + 8.0) < 22.0 && power > 0.15) {
		float ink = lumps(p, 20.0, 5.0, 0.35);
		float body = lumps(p, 20.0, 3.2, 0.35);
		col = mix(col, vec4(mix(edge.rgb, high.rgb, body), 1.0), ink);
	}
	COLOR = r <= radius ? col : vec4(0.0);
}
