// „Nadgodziny” na całej scenie: zimne światło jarzeniówek (zapala się pasami od automatu) i trzy lampy alarmowe,
// których snopy obracają się w rzucie sali – suną po posadzce i ścianie, oświetlając obraz (mnożą go), a w kurzu
// widać sam snop. Bez mrugania: każde miejsce dostaje najwyżej ok. 1,5 rozjaśnienia na sekundę.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 rect_px = vec2(1920.0, 1080.0);
uniform float panel_x = 1401.0;      // lewa krawędź automatu
uniform float dim_field = 1.0;       // jasność pola gry
uniform float dim_panel = 1.0;       // jasność automatu
uniform float time_s = 0.0;
uniform vec2 shake = vec2(0.0);
uniform float cold = 0.0;            // 0…1: odbarwienie w stal
uniform float beam = 0.0;            // siła snopów
uniform float glare = 0.0;           // błysk odbicia karty
uniform vec2 scan = vec2(0.0);       // x listwy światła (px), siła
uniform vec4 tubes = vec4(0.0);      // siła czterech pasów jarzeniówek, od lewej
uniform vec4 lamps[3];               // x, y klosza (px), kąt, siła
uniform vec4 clock_px = vec4(0.0);    // środek i połowa boków tabliczki czasu (px)
uniform float clock_on = 0.0;        // 0…1: tabliczka czasu wychodzi z mroku automatu
uniform vec4 c_cold : source_color;
uniform vec4 c_beam : source_color;
uniform vec4 c_bone : source_color;

const float WALL = 395.0;            // styk ściany i posadzki

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vn(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 5; i++) {
		v += a * vn(p);
		p = mat2(vec2(0.8, 0.6), vec2(-0.6, 0.8)) * p * 2.03 + 3.7;
		a *= 0.5;
	}
	return v;
}

float lum(vec2 uv) {
	return dot(textureLod(screen_tex, uv, 0.0).rgb, vec3(0.299, 0.587, 0.114));
}

void fragment() {
	vec2 p = UV * rect_px;
	float zoom = 1.0 + 2.0 * length(shake) / rect_px.y;  // zapas na krawędziach przy drżeniu
	vec2 uv = clamp(((p - rect_px * 0.5) / zoom + rect_px * 0.5 + shake / zoom) / rect_px, vec2(0.0), vec2(1.0));
	vec3 src = textureLod(screen_tex, uv, 0.0).rgb;
	float field = 1.0 - smoothstep(panel_x - 3.0, panel_x + 3.0, p.x);
	// rzeźba: gradient jasności obrazu udaje nachylenie powierzchni
	vec2 e = 3.0 / rect_px;
	vec2 slope = vec2(lum(uv + vec2(e.x, 0.0)) - lum(uv - vec2(e.x, 0.0)), lum(uv + vec2(0.0, e.y)) - lum(uv - vec2(0.0, e.y)));
	float g = dot(src, vec3(0.299, 0.587, 0.114));
	vec3 tint = c_cold.rgb / max(c_cold.r, max(c_cold.g, c_cold.b));
	vec2 cq = max(abs(p - clock_px.xy) - clock_px.zw, vec2(0.0));
	float panel = mix(dim_panel, 1.0, clock_on * exp(-dot(cq, cq) / 900.0));
	vec3 col = mix(src, g * tint * 1.25, cold * 0.80 * field) * mix(panel, dim_field, field);
	float relief = clamp(1.0 + (slope.x + slope.y) * 4.0, 0.3, 2.2);
	vec3 body = src * 0.5 + g * 1.1 + 0.030;
	// jarzeniówki: cztery zimne pasy światła w głąb sali
	float lit = glare;
	for (int i = 0; i < 4; i++) {
		float mid = panel_x * (float(i) + 0.5) / 4.0;
		float dx = (p.x - mid) / mix(95.0, 190.0, clamp((p.y - WALL) / 680.0, 0.0, 1.0));
		lit += tubes[i] * exp(-dx * dx) * smoothstep(WALL - 260.0, WALL + 120.0, p.y) * 1.25;
	}
	float bar = exp(-pow((p.x - scan.x) / 34.0, 2.0)) + 0.45 * exp(-max(p.x - scan.x, 0.0) / 170.0) * step(scan.x, p.x);
	lit += bar * scan.y * 2.2;
	col += body * mix(tint, c_bone.rgb, 0.45) * lit * relief * mix(0.25, 1.0, field);
	col += c_bone.rgb * exp(-pow((p.x - scan.x) / 7.0, 2.0)) * scan.y * 0.55 * field;
	// lampy: punkt obrazu → miejsce w sali (x, głębokość)
	float z = p.y > WALL ? (1080.0 - p.y) / (1080.0 - WALL) * 900.0 : 900.0;
	vec3 red = c_beam.rgb / c_beam.r;
	float dust = 0.35 + 1.1 * fbm(p / vec2(210.0, 120.0) + vec2(time_s * 0.25, -time_s * 0.12));
	for (int i = 0; i < 3; i++) {
		vec4 l = lamps[i];
		vec2 d = vec2(p.x - l.x, z - 430.0);
		float r = length(d);
		float c = abs(dot(d / max(r, 1.0), vec2(sin(l.z), cos(l.z))));  // dwa lustra – snop w obie strony
		float spot = (pow(c, 80.0) + 0.10 * pow(c, 9.0)) * smoothstep(30.0, 190.0, r) / (1.0 + r * r / 700000.0);
		col += body * red * spot * l.w * beam * relief * 2.3 * field;
		// snop w kurzu: od klosza, skrót perspektywy przez kierunek w głąb
		for (float m = -1.0; m < 2.0; m += 2.0) {
			vec2 dir = vec2(sin(l.z) * m, 0.42 - cos(l.z) * m * 0.40);
			float ln = length(dir);
			dir /= ln;
			vec2 q = p - l.xy;
			float al = dot(q, dir);
			float ac = abs(dot(q, vec2(-dir.y, dir.x))) / (9.0 + max(al, 0.0) * 0.10);
			float shaft = step(0.0, al) * exp(-ac * ac * 1.4) * exp(-al / (480.0 * ln + 60.0));
			col += c_beam.rgb * shaft * dust * l.w * beam * 0.62 * field;
		}
		vec2 gl = p - l.xy;
		col += c_beam.rgb * exp(-dot(gl, gl) / 5200.0) * l.w * beam * 0.55 * field;
	}
	col = mix(col, 1.0 - exp(-col), smoothstep(0.6, 1.3, max(col.r, max(col.g, col.b))));  // bez przepaleń
	COLOR = vec4(col, 1.0);
}
