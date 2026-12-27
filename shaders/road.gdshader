// Wydeptana droga na posadzce (27.12.2026, scripts/ui/roads/road_view.gd): pas wzdłuż łamanej – jaśniejszy, wytarty
// środek ze smugami po ciągniętych nogach, ciemniejszy brudny brzeg i kredowe strzałki kierunku marszu.
// Wierzchołki w px prostokąta węzła; bez tekstur, więc pas leży na każdej posadzce.
shader_type canvas_item;

const int MAX_POINTS = 24;

uniform vec2 pts[MAX_POINTS];
uniform float at[MAX_POINTS];
uniform int count = 0;
uniform vec2 rect_px;
uniform vec2 seed;
uniform float half_w = 35.0;
uniform vec4 dust : source_color;
uniform vec4 dirt : source_color;
uniform vec4 chalk : source_color;
uniform vec4 stain : source_color;
uniform float level = 1.0; // siła pasa
uniform float arrows = 0.0; // siła strzałek
uniform float gap = 74.0; // co ile px strzałka
uniform float beat = -1.0; // numer rozjaśnionej strzałki (co trzecia); < 0 = równo

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x),
		mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

void fragment() {
	vec2 p = UV * rect_px;
	vec2 w = p + seed;
	float best = 1e6;
	float along = 0.0;
	float across = 0.0;
	for (int i = 1; i < count; i++) {
		vec2 a = pts[i - 1];
		vec2 ab = pts[i] - a;
		float len = max(length(ab), 0.001);
		vec2 dir = ab / len;
		float t = clamp(dot(p - a, dir), 0.0, len);
		float d = distance(p, a + dir * t);
		if (d < best) {
			best = d;
			along = at[i - 1] + t;
			across = dot(p - a, vec2(-dir.y, dir.x));
		}
	}
	float coarse = noise(w / 34.0);
	float fine = noise(w / 9.0);
	float d = best + (coarse - 0.5) * 20.0 + (fine - 0.5) * 7.0;
	float body = 1.0 - smoothstep(half_w * 0.45, half_w, d);
	float edge = smoothstep(half_w * 0.5, half_w * 0.85, d) * (1.0 - smoothstep(half_w * 0.85, half_w * 1.35, d));
	float drag = noise(vec2(along / 38.0, across / 4.6 + coarse * 1.6) + seed * 0.01);
	drag = smoothstep(0.42, 0.85, drag);
	float worn = body * (0.11 + 0.11 * drag + 0.11 * coarse);
	float blot = body * smoothstep(0.70, 0.86, noise(w / 27.0 + 40.0)) * 0.42;

	// strzałka: kąt ostry w stronę marszu, brzeg wykruszony jak kreda
	float k = floor(along / gap);
	float x = along - (k + 0.5) * gap + abs(across) * 0.85 + (fine - 0.5) * 3.0;
	float mark = (1.0 - smoothstep(3.6, 6.4, abs(x - 6.0))) * (1.0 - smoothstep(16.0, 20.0, best)); // best, nie across: na rogu kreda nie ucieka z pasa
	mark *= smoothstep(0.20, 0.52, noise(w / 3.4) * 0.6 + drag * 0.2 + coarse * 0.35);
	float lit = beat < 0.0 ? 0.8 : (abs(mod(k - beat, 3.0)) < 0.5 ? 1.0 : 0.55);
	mark *= arrows * lit;

	// od dołu: brud brzegu, kurz, plamy, kreda
	vec3 c = dirt.rgb;
	float o = edge * 0.42;
	float n = worn + o * (1.0 - worn);
	c = mix(c, dust.rgb, worn / max(n, 0.001));
	o = n;
	n = blot + o * (1.0 - blot);
	c = mix(c, stain.rgb, blot / max(n, 0.001));
	o = n * level;
	n = mark + o * (1.0 - mark);
	c = mix(c, chalk.rgb, mark / max(n, 0.001));
	COLOR = vec4(c, n);
}
