// Wygrane v2 – cięcie linii (ReelWinFxSlash): prostokąt wzdłuż odcinka A→B, UV.x wzdłuż, UV.y w poprzek.
// Rana (ciemna szczelina z żarem gasnącym alarm → krew → strup), ostrze (jasny rdzeń gasnący od ogona),
// błysk głowicy (soczewka + krótki krzyż). Barwy tylko z uniformów (tokeny Pal), przejścia mix/alfa.
shader_type canvas_item;

uniform vec4 c_bone : source_color;
uniform vec4 c_alarm : source_color;
uniform vec4 c_blood : source_color;
uniform vec4 c_scab : source_color;
uniform vec4 c_ink : source_color;
uniform float len = 300.0;      // długość odcinka A→B (px)
uniform float margin = 80.0;    // zapas prostokąta przed A i za B (px)
uniform float thick = 120.0;    // wysokość prostokąta (px)
uniform float head = 0.0;       // 0..1 – głowica cięcia
uniform float tail = 0.0;       // 0..1 – ogon ostrza
uniform float wmax = 12.0;
uniform float ember = 1.0;      // żar rany 0..1
uniform float age = 0.0;        // 0..1: barwa krawędzi rany alarm → krew → strup
uniform float flash = 0.0;      // błysk głowicy 0..1
uniform float flash_len = 90.0;
uniform float glow_r = 14.0;
uniform float fade = 1.0;

vec4 over(vec4 dst, vec3 c, float a) {
	float oa = a + dst.a * (1.0 - a);
	vec3 oc = (c * a + dst.rgb * dst.a * (1.0 - a)) / max(oa, 0.0001);
	return vec4(oc, oa);
}

float prof(float s, float s0, float s1, float w, float taper) {
	if (s < s0 || s > s1 || s1 <= s0) {
		return 0.0;
	}
	return w * pow(sin(3.14159 * (s - s0) / (s1 - s0)), taper);
}

void fragment() {
	float x = UV.x * (len + 2.0 * margin) - margin;
	float y = (UV.y - 0.5) * thick;
	float s = x / len;
	vec4 o = vec4(0.0);
	// 1) rana – poświata krwi, żar, ciemna szczelina, krawędź w kolorze wieku
	float wg = prof(s, 0.0, head, wmax * 0.55, 0.5);
	float dg = abs(y) - wg * 0.5;
	if (wg > 0.0) {
		float gl = exp(-max(dg, 0.0) / glow_r) * (0.35 + 0.25 * ember);
		o = over(o, c_blood.rgb, clamp(gl, 0.0, 1.0));
		float eg = exp(-max(dg, 0.0) / 5.0) * 0.6 * ember;
		o = over(o, c_alarm.rgb, clamp(eg, 0.0, 1.0));
		o = over(o, c_ink.rgb, 0.9 * clamp(0.5 - dg, 0.0, 1.0));
		float we = prof(s, 0.02, head * 0.98, wmax * 0.16, 0.5);
		vec3 ec = mix(c_alarm.rgb, c_blood.rgb, smoothstep(0.0, 0.4, age));
		ec = mix(ec, c_scab.rgb, smoothstep(0.4, 1.0, age));
		o = over(o, ec, clamp(0.5 - (abs(y) - we * 0.5), 0.0, 1.0));
	}
	// 2) ostrze
	if (tail < 1.0) {
		float wb = prof(s, tail, head, wmax * (1.0 - tail * 0.5), 0.45);
		if (wb > 0.0) {
			float db = abs(y) - wb * 0.5;
			o = over(o, c_bone.rgb, clamp(exp(-max(db, 0.0) / 8.0) * 0.6, 0.0, 1.0));
			o = over(o, c_bone.rgb, clamp(0.5 - db, 0.0, 1.0));
		}
	}
	// 3) błysk głowicy
	if (flash > 0.0) {
		float hx = head * len;
		float dx = x - hx;
		float ln = flash_len * (0.6 + 0.4 * flash);
		float lens = 0.0;
		if (dx > -ln && dx < ln * 0.5) {
			float k = dx < 0.0 ? 1.0 + dx / ln : 1.0 - dx / (ln * 0.5);
			lens = clamp(3.0 * k - abs(y) + 0.5, 0.0, 1.0);
		}
		float cr = ln * 0.35;
		float cross = 0.0;
		if (abs(y) < cr) {
			cross = clamp(2.5 * (1.0 - abs(y) / cr) - abs(dx) + 0.5, 0.0, 1.0);
		}
		float m = max(lens, cross);
		float halo = exp(-length(vec2(dx * 0.35, y)) / 10.0) * 0.9;
		o = over(o, c_blood.rgb, clamp(halo * flash, 0.0, 1.0));
		o = over(o, c_bone.rgb, m * flash);
	}
	COLOR = vec4(o.rgb, o.a * fade * COLOR.a);
}
