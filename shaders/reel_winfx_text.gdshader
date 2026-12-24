// Wygrane v2 (automat, 18.12.2026) – gładki napis z maski słowa (SubViewport: wypełnienie jasne, obrys ciemny).
// Barwy tylko z uniformów (tokeny Pal ustawiane w ReelWinFxText) i przejść między nimi (mix, alfa).
// Efekty: rampa wypełnienia (kość → cień kości → akcent), rozżarzenie (`hot`), połysk po skosie (`sweep`),
// poświata pod literami (`glow`), połowa przy rozcięciu po skosie (`half`), rozpad w popiół progiem szumu (`burn`).
shader_type canvas_item;

uniform vec4 c_top : source_color;
uniform vec4 c_mid : source_color;
uniform vec4 c_bot : source_color;
uniform vec4 c_rim : source_color;   // obrys
uniform vec4 c_hot : source_color;   // rozżarzenie wypełnienia
uniform vec4 c_hot_rim : source_color;
uniform vec4 c_glow : source_color;  // poświata pod napisem
uniform vec4 c_edge : source_color;  // żar na krawędzi rozpadu
uniform vec4 c_edge2 : source_color;
uniform vec2 px = vec2(0.004, 0.01); // rozmiar piksela tekstury (1 / rozmiar)
uniform vec4 box = vec4(0.0, 0.0, 1.0, 1.0); // prostokąt liter w UV (x0, y0, x1, y1) – rampa i połysk
uniform float hot = 0.0;
uniform float sweep = -1.0;          // położenie pasa połysku 0..1 (poza – brak)
uniform float glow = 0.0;
uniform float glow_r = 10.0;         // promień poświaty (px tekstury)
uniform float half_side = 0.0;       // 0 – całość, 1 – górna połowa, -1 – dolna
uniform float slope = 0.18;
uniform float burn = 0.0;            // 0 – brak; rośnie do ~1.2
uniform float burn_lr = 0.3;         // udział kierunku (od lewej) w rozpadzie
uniform float burn_seed = 0.0;
uniform float alpha = 1.0;
uniform float keep = 0.0;            // 1 – tekstura kolorowa (Animator): barwy z tekstury, efekty tylko na licu
uniform vec4 c_tint : source_color = vec4(1.0);
uniform float tint = 0.0;            // zabarwienie lica (tylko `keep`): mnożenie zostawia fazy i cienie liter
uniform float use_face = 0.0;        // 1 – lico liter z osobnej maski `face_tex` (alfa)
uniform sampler2D face_tex : filter_linear;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	float a = hash(i);
	float b = hash(i + vec2(1.0, 0.0));
	float c = hash(i + vec2(0.0, 1.0));
	float d = hash(i + vec2(1.0, 1.0));
	return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

float fbm(vec2 p) {
	float v = 0.0;
	float a = 0.5;
	for (int i = 0; i < 4; i++) {
		v += a * vnoise(p);
		p *= 2.03;
		a *= 0.5;
	}
	return v;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec2 q = (UV - box.xy) / max(box.zw - box.xy, vec2(0.0001));
	float lum = dot(t.rgb, vec3(0.299, 0.587, 0.114));
	float fill = use_face > 0.5 ? texture(face_tex, UV).a : smoothstep(0.25, 0.55, lum);
	// rampa wypełnienia: kość u góry, cień kości, akcent u dołu
	vec3 f = mix(c_top.rgb, c_mid.rgb, smoothstep(0.0, 0.55, q.y));
	f = mix(f, c_bot.rgb, smoothstep(0.5, 1.0, q.y));
	// połysk po skosie
	if (sweep > -0.5) {
		float s = q.x - q.y * 0.35;
		float band = 1.0 - smoothstep(0.0, 0.09, abs(s - sweep * 1.5 + 0.25));
		f = mix(f, c_top.rgb, band * 0.85);
	}
	vec3 col;
	if (keep > 0.5) {
		col = mix(t.rgb, t.rgb * c_tint.rgb * 1.25, tint * fill);
		if (sweep > -0.5) {
			float s2 = q.x - q.y * 0.35;
			col = mix(col, c_top.rgb, (1.0 - smoothstep(0.0, 0.09, abs(s2 - sweep * 1.5 + 0.25))) * 0.75 * fill);
		}
		col = mix(col, c_hot.rgb, hot * fill);
		col = mix(col, c_hot_rim.rgb, hot * 0.8 * (1.0 - fill));
	} else {
		f = mix(f, c_hot.rgb, hot);
		vec3 rim = mix(c_rim.rgb, c_hot_rim.rgb, hot * 0.8);
		col = mix(rim, f, fill);
	}
	float a = t.a;
	// rozpad w popiół: próg szumu (+ kierunek od lewej), żar na krawędzi
	if (burn > 0.0) {
		float n = fbm(UV / px * 0.06 + burn_seed) * (1.0 - burn_lr) + q.x * burn_lr;
		float kb = clamp((n - burn) / 0.05, 0.0, 1.0);
		float edge = clamp(1.0 - abs(n - burn) / 0.06, 0.0, 1.0) * step(0.3, t.a);
		col = mix(col, mix(c_edge.rgb, c_edge2.rgb, clamp((burn - n) * 8.0, 0.0, 1.0)), edge);
		a = max(a * kb, edge * clamp(1.2 - burn, 0.0, 1.0));
	}
	// połowa przy rozcięciu
	if (half_side != 0.0) {
		float side = (q.y - 0.5) - (q.x - 0.5) * slope;
		a *= half_side > 0.0 ? 1.0 - smoothstep(-0.01, 0.01, side) : smoothstep(-0.01, 0.01, side);
	}
	// poświata pod literami (przejście tła w barwę tokenu)
	if (glow > 0.0 && a < 1.0) {
		float acc = 0.0;
		for (int i = 0; i < 12; i++) {
			float an = float(i) * 0.5236;
			vec2 d = vec2(cos(an), sin(an)) * px;
			acc += texture(TEXTURE, UV + d * glow_r * 0.45).a * 0.55;
			acc += texture(TEXTURE, UV + d * glow_r).a * 0.45;
		}
		float g = clamp(acc / 12.0, 0.0, 1.0) * glow;
		float ga = clamp(g, 0.0, 1.0) * (1.0 - a);
		col = (col * a + c_glow.rgb * ga) / max(a + ga, 0.0001);
		a = a + ga;
	}
	COLOR = vec4(col, a * alpha * COLOR.a);
}
