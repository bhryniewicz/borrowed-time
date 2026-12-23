// Światło „Burzy” na całej scenie: czyta gotowy obraz, ściemnia go i ziębi, a wyładowania NAPRAWDĘ go oświetlają
// (mnożą obraz – widać cegły, posadzkę i Maszyny, nie płaską plamę). Pod sklepieniem chmura podświetlana od środka.
// Tu też drżenie kadru i fala uderzenia – przesunięcie odczytu obrazu, bez ruszania sceny.
shader_type canvas_item;
render_mode unshaded;

const int N = 12;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 rect_px = vec2(1920.0, 1080.0);
uniform float panel_x = 1401.0;      // lewa krawędź automatu
uniform float dim_field = 1.0;       // jasność pola gry
uniform float dim_panel = 1.0;       // jasność automatu
uniform float cold = 0.0;            // 0…1: odbarwienie w zimny odcień
uniform float cloud = 0.0;           // gęstość chmury
uniform float sheet = 0.0;           // rozproszone światło z chmury
uniform float time_s = 0.0;
uniform vec2 shake = vec2(0.0);
uniform vec4 c_cold : source_color;
uniform vec4 c_cloud : source_color;
uniform vec4 lights[N];              // x, y uderzenia (px), siła, promień (px)
uniform vec4 bolts[N];               // x u góry, x u dołu, y dołu, siła
uniform vec4 wave = vec4(0.0);       // środek (px), promień (px), siła (px)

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
	vec2 off = shake;
	if (wave.w > 0.0) {  // fala uderzenia – pierścień w rzucie posadzki
		vec2 d = (p - wave.xy) * vec2(1.0, 1.9);
		float r = length(d);
		off -= d / max(r, 1.0) * wave.w * exp(-pow((r - wave.z) / 46.0, 2.0));
	}
	float zoom = 1.0 + 2.0 * length(shake) / rect_px.y;  // zapas na krawędziach przy drżeniu
	vec2 q = (p - rect_px * 0.5) / zoom + rect_px * 0.5 + off / zoom;
	vec2 uv = clamp(q / rect_px, vec2(0.0), vec2(1.0));
	vec3 src = textureLod(screen_tex, uv, 0.0).rgb;
	float field = 1.0 - smoothstep(panel_x - 3.0, panel_x + 3.0, p.x);
	// rzeźba: gradient jasności obrazu udaje nachylenie powierzchni
	vec2 e = 3.0 / rect_px;
	vec2 slope = vec2(lum(uv + vec2(e.x, 0.0)) - lum(uv - vec2(e.x, 0.0)), lum(uv + vec2(0.0, e.y)) - lum(uv - vec2(0.0, e.y)));
	float lit = 0.0;
	float mist = 0.0;
	for (int i = 0; i < N; i++) {
		if (lights[i].z > 0.0) {
			vec2 d = (p - lights[i].xy) * vec2(1.0, 1.55);
			float r = length(d);
			float k = lights[i].z / (1.0 + pow(r / lights[i].w, 2.0) * 3.0) * smoothstep(lights[i].w * 3.2, 0.0, r);
			lit += k * clamp(1.0 + dot(slope, -d / max(r, 1.0)) * 5.0, 0.3, 2.2);
		}
		if (bolts[i].w > 0.0) {
			float t = clamp(p.y / max(bolts[i].z, 1.0), 0.0, 1.0);
			float dx = p.x - mix(bolts[i].x, bolts[i].y, t);
			float over = smoothstep(bolts[i].z + 60.0, bolts[i].z - 120.0, p.y);
			float k = bolts[i].w * over / (1.0 + dx * dx / 16000.0) * smoothstep(520.0, 0.0, abs(dx));
			lit += k * clamp(1.0 - slope.x * sign(dx) * 4.0, 0.3, 2.0);
			mist += k;
		}
	}
	lit += sheet * mix(1.0, 0.45, UV.y);
	float g = dot(src, vec3(0.299, 0.587, 0.114));
	vec3 tint = c_cold.rgb / max(c_cold.r, max(c_cold.g, c_cold.b));
	vec3 base = mix(src, g * tint * 1.1, cold * 0.62 * field);
	vec3 col = base * mix(dim_panel, dim_field, field);
	// światło: obraz pomnożony + odrobina dodana, żeby czernie też dostały poświatę
	vec3 glow = tint * tint;
	col += (src * 0.55 + g * tint * 0.9 + 0.035 * glow) * lit * mix(0.28, 1.0, field);
	if (cloud > 0.0 && p.y < 420.0 && field > 0.0) {
		vec2 c = p / vec2(330.0, 170.0);
		float n = fbm(c + vec2(time_s * 0.10, fbm(c * 1.4 - time_s * 0.13) * 1.5));
		float dens = smoothstep(0.30, 0.68, n + 0.42 - p.y / 330.0) * cloud * field;
		float puff = smoothstep(0.25, 0.8, n);
		vec3 cc = c_cloud.rgb * (0.35 + 0.8 * puff) + glow * (mist * 0.42 + sheet * 0.5) * (0.12 + puff * puff);
		col = mix(col, cc, clamp(dens * 0.93, 0.0, 1.0));
	}
	col = mix(col, 1.0 - exp(-col), smoothstep(0.6, 1.3, max(col.r, max(col.g, col.b))));  // bez przepaleń
	COLOR = vec4(col, 1.0);
}
