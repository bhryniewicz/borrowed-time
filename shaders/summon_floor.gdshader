// Przywołanie Maszyny – znak na posadzce (MachineSummonFx). Leży w warstwie pod Maszynami (FloorView.decal_layer),
// więc Maszyna i jej cień go zasłaniają. Prostokąt obejmuje trapez znaku; każdy piksel rzutowany odwrotnie na
// płaszczyznę posadzki (horyzont `horizon` px nad środkiem – bliższa krawędź większa, dalsza mniejsza, skrót głębi
// `aspect`). Kreska modulowana jasnością kamienia tła (`bg_tex` – fugi przygaszają, płyty jaśniejsze) i szumem
// w rzucie posadzki; żar „wsiąka” (szeroka miękka poświata pod kreską, gorący środek). Mieszanie premul: rgb = światło
// dodane, alfa = przyciemnienie (wypalony ślad). Nad `floor_top` (ściana) nic nie rysuje.
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform vec4 mantle : source_color = vec4(0.94, 0.1, 0.1, 1.0);
uniform vec4 deep : source_color = vec4(0.43, 0.09, 0.1, 1.0);
uniform vec4 core : source_color = vec4(0.95, 0.85, 0.85, 1.0);
uniform float t = 0.0;
uniform float sigil = 0.0;        // jasność znaku
uniform float sweep = 0.0;        // ile znaku narysowane (0..1 obrotu)
uniform float heat = 1.0;         // 1 = żar (mantle/core), 0 = stygnięcie (deep)
uniform float flash = 0.0;        // błysk uderzenia
uniform float shock_r = 0.0;      // promień fali (0..1.2)
uniform float shock = 0.0;        // jasność fali
uniform float burn = 0.0;         // wypalony ślad (przyciemnienie kamienia wzdłuż kreski)
// rzut posadzki (px prostokąta): środek znaku, promień w osi X, horyzont nad środkiem, skrót głębi
uniform vec2 rect_px = vec2(420.0, 170.0);
uniform vec2 center_px = vec2(210.0, 77.0);
uniform float radius = 190.0;
uniform float horizon = 900.0;
uniform float aspect = 0.44;
uniform float floor_top = -1e4;   // y (px prostokąta) styku ściany z posadzką – wyżej nic
// tło posadzki: px prostokąta → UV tekstury tła
uniform sampler2D bg_tex : filter_linear, repeat_disable;
uniform vec2 bg_off = vec2(0.0);
uniform vec2 bg_size = vec2(1548.0, 1080.0);
uniform float use_bg = 0.0;
// znak w kręgu: 0 pentagram odwrócony (Wyrok), 1 cierniowy wieniec z krzyżem (Pokuta), 2 waga (Próba, wdrożona),
// 3 trzy pierścienie, 4 rozeta (stare warianty Pokuty), 5–6 warianty wagi do porównania
uniform int sign_kind = 0;

float hash(float n) { return fract(sin(n * 12.9898) * 43758.5453); }

float hash2(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash2(i), hash2(i + vec2(1.0, 0.0)), u.x), mix(hash2(i + vec2(0.0, 1.0)), hash2(i + vec2(1.0, 1.0)), u.x), u.y);
}

float seg(vec2 p, vec2 a, vec2 b) {
	vec2 pa = p - a;
	vec2 ba = b - a;
	float h = clamp(dot(pa, ba) / dot(ba, ba), 0.0, 1.0);
	return length(pa - ba * h);
}

float circ(vec2 p, vec2 c, float r) { return abs(length(p - c) - r); }

// łuk szali: półokrąg po stronie +y (ku graczowi) od środka c
float bowl(vec2 p, vec2 c, float r) {
	vec2 q = p - c;
	float d = abs(length(q) - r);
	return q.y >= 0.0 ? d : min(length(q - vec2(-r, 0.0)), length(q - vec2(r, 0.0)));
}

// waga: belka na y = by od −bw do bw, szale (łuki) promienia br pod końcami w odległości drop, słup od top do foot,
// podstawa szer. fw; tri – szale zawieszone na trójkątach (dwie kreski z końca belki), inaczej łuk wprost pod belką
float scales(vec2 p, float by, float bw, float br, float drop, float top, float foot, float fw, bool tri) {
	float d = seg(p, vec2(-bw, by), vec2(bw, by));
	d = min(d, seg(p, vec2(0.0, top), vec2(0.0, foot)));
	d = min(d, seg(p, vec2(-fw, foot), vec2(fw, foot)));
	d = min(d, circ(p, vec2(0.0, top - 0.045), 0.045));
	for (int i = 0; i < 2; i++) {
		float sx = i == 0 ? -bw : bw;
		vec2 c = vec2(sx, by + drop);
		if (tri) {
			d = min(d, seg(p, vec2(sx, by), c + vec2(-br, 0.0)));
			d = min(d, seg(p, vec2(sx, by), c + vec2(br, 0.0)));
		} else {
			d = min(d, seg(p, vec2(sx, by), c));
		}
		d = min(d, seg(p, c + vec2(-br, 0.0), c + vec2(br, 0.0)));
		d = min(d, bowl(p, c, br));
	}
	return d;
}

// odległość do kreski znaku (rzut posadzki −1..1; y < 0 = tył posadzki, y > 0 = ku graczowi)
float sign_d(vec2 p) {
	float d = 1e3;
	if (sign_kind == 0) {
		// pentagram odwrócony: wierzchołek ku graczowi
		for (int i = 0; i < 5; i++) {
			float a0 = float(i) * 1.25664 + 1.5708;
			float a1 = a0 + 2.51327;
			d = min(d, seg(p, vec2(cos(a0), sin(a0)) * 0.68, vec2(cos(a1), sin(a1)) * 0.68));
		}
	} else if (sign_kind == 1) {
		float r = length(p);
		float a = atan(p.y, p.x);
		d = min(abs(r - (0.52 + 0.035 * sin(a * 9.0))), abs(r - (0.52 - 0.035 * sin(a * 9.0))));
		for (int i = 0; i < 18; i++) {
			float ai = float(i) * 0.349066 + 0.17;
			float dir = (i % 2 == 0) ? 1.0 : -1.0;
			vec2 b0 = vec2(cos(ai), sin(ai)) * 0.52;
			vec2 b1 = vec2(cos(ai + 0.09), sin(ai + 0.09)) * (0.52 + 0.085 * dir);
			d = min(d, seg(p, b0, b1));
		}
		d = min(d, seg(p, vec2(-0.3, 0.0), vec2(0.3, 0.0)));
		d = min(d, seg(p, vec2(0.0, -0.3), vec2(0.0, 0.3)));
		d = min(d, seg(p, vec2(-0.3, -0.07), vec2(-0.3, 0.07)));
		d = min(d, seg(p, vec2(0.3, -0.07), vec2(0.3, 0.07)));
		d = min(d, seg(p, vec2(-0.07, -0.3), vec2(0.07, -0.3)));
		d = min(d, seg(p, vec2(-0.07, 0.3), vec2(0.07, 0.3)));
	} else if (sign_kind == 2) {
		// waga A (wdrożona): belka przez środek kręgu (wystaje spod Maszyny na boki), szale na trójkątach ku graczowi,
		// krótki słup do podstawy z przodu – duże kształty w przedniej połowie, której Maszyna nie zasłania
		d = scales(p, -0.06, 0.42, 0.16, 0.26, -0.3, 0.5, 0.2, true);
	} else if (sign_kind == 3) {
		for (int i = 0; i < 3; i++) {
			float a = float(i) * 2.0944 - 1.5708;
			d = min(d, circ(p, vec2(cos(a), sin(a)) * 0.2, 0.3));
		}
		d = min(d, circ(p, vec2(0.0), 0.07));
	} else if (sign_kind == 4) {
		d = circ(p, vec2(0.0), 0.34);
		for (int i = 0; i < 6; i++) {
			float a = float(i) * 1.0472 - 1.5708;
			vec2 c = vec2(cos(a), sin(a)) * 0.34;
			d = min(d, max(circ(p, c, 0.34), length(p) - 0.69));
		}
	} else if (sign_kind == 5) {
		// waga B: klasyczna, cała w kręgu – belka z tyłu, szale łukami wprost pod końcami
		d = scales(p, -0.34, 0.46, 0.19, 0.2, -0.5, 0.42, 0.22, false);
	} else {
		// waga C: przesunięta ku graczowi, większe szale łukami wprost pod belką, krótki słup za belką
		d = scales(p, 0.0, 0.46, 0.18, 0.12, -0.2, 0.5, 0.22, false);
	}
	return d;
}

void fragment() {
	vec2 px = UV * rect_px - center_px;
	// odwrotny rzut: skala wiersza względem środka, X i głębokość na posadzce
	float s = max(1.0 + px.y / horizon, 0.05);
	vec2 p = vec2(px.x / s, -(horizon / aspect) * (1.0 / s - 1.0)) / radius;
	float r = length(p);
	float ang = atan(p.y, p.x);
	// rysowanie łukiem od przodu (ku graczowi) zgodnie z ruchem wskazówek
	float a01 = fract((ang - 1.5708) / 6.28318 + 1.0);
	float drawn = sweep >= 0.999 ? 1.0 : smoothstep(sweep + 0.002, sweep - 0.02, a01);
	float rot = t * 0.6;
	// kamień: jasność tła względem otoczenia (fugi ciemniejsze) + nierówności w rzucie posadzki
	float stone = 1.0;
	if (use_bg > 0.5) {
		vec2 sp = UV * rect_px - bg_off;
		vec3 w = vec3(0.299, 0.587, 0.114);
		float l0 = dot(texture(bg_tex, sp / bg_size).rgb, w);
		float la = 0.0;
		for (int i = 0; i < 6; i++) {
			float a = float(i) * 1.0472;
			la += dot(texture(bg_tex, (sp + vec2(cos(a) * 14.0, sin(a) * 6.0)) / bg_size).rgb, w);
		}
		la = la / 6.0 + 0.004;
		stone = smoothstep(0.55, 1.06, l0 / la);
	}
	float grit = vnoise(p * vec2(16.0, 16.0)) * 0.6 + vnoise(p * vec2(43.0, 43.0)) * 0.4;
	float lit = mix(0.38, 1.0, stone) * mix(0.72, 1.12, grit);
	// kręgi
	float ring = exp(-pow((r - 0.86) * 55.0, 2.0)) + 0.8 * exp(-pow((r - 0.70) * 65.0, 2.0));
	float ring_soft = exp(-pow((r - 0.86) * 11.0, 2.0)) + 0.7 * exp(-pow((r - 0.70) * 13.0, 2.0));
	// runy między kręgami: kreski o losowej długości w 28 sektorach
	float sec = floor(fract((ang + rot) / 6.28318) * 28.0);
	float fs = fract(fract((ang + rot) / 6.28318) * 28.0);
	float rune_on = step(0.35, hash(sec + 1.0));
	float rune = rune_on * smoothstep(0.2, 0.09, abs(fs - 0.5)) * smoothstep(0.06, 0.0, abs(r - 0.78) - 0.035 * hash(sec + 7.0) - 0.01);
	// znak rodzaju Maszyny wpisany w wewnętrzny krąg (waga grubszą kreską)
	float sd = sign_d(p);
	if (sign_kind == 2 || sign_kind >= 5) {
		sd = max(sd - 0.012, 0.0);
	}
	float star_hot = exp(-sd * sd * 1500.0);
	float star_soft = exp(-sd * sd * 70.0);
	// gorąca kreska (przerywana na fugach) + miękka poświata „wsiąkająca” w kamień
	float line = (ring + rune + star_hot * 0.95) * drawn;
	float soak = (ring_soft * 0.22 + star_soft * 0.3) * drawn;
	float edge = smoothstep(1.0, 0.93, r);
	float inner = exp(-r * r * 3.0) * 0.3;
	vec3 hot = mix(mantle.rgb, core.rgb, 0.35);
	vec3 sig_col = mix(deep.rgb, hot, heat);
	vec3 white = mix(sig_col, core.rgb, 0.55 * heat);
	vec3 col = (white * line * lit + sig_col * soak * mix(0.55, 1.0, stone) + sig_col * inner * heat * lit) * sigil * edge;
	float edge_fade = smoothstep(1.0, 0.75, r);
	col += mix(mantle.rgb, core.rgb, 0.7) * exp(-r * r * 2.5) * flash * edge_fade * mix(0.6, 1.0, stone);
	col += mantle.rgb * exp(-pow((r - shock_r) * 14.0, 2.0)) * shock * edge_fade * lit;
	col += core.rgb * exp(-pow((r - shock_r) * 40.0, 2.0)) * shock * 0.6 * edge_fade * lit;
	// wypalony ślad: zwęglony kamień wzdłuż kreski i plama z szumem pod środkiem
	float char_line = (exp(-sd * sd * 400.0) + exp(-pow((r - 0.86) * 30.0, 2.0)) + 0.8 * exp(-pow((r - 0.70) * 34.0, 2.0)));
	float blot = smoothstep(0.75, 0.1, r + (grit - 0.5) * 0.5);
	float dark = burn * clamp(char_line * 0.55 * (0.6 + 0.4 * grit) + blot * 0.35, 0.0, 0.8) * edge;
	// ściana: nic nad styczną posadzki
	float on_floor = smoothstep(floor_top - 2.0, floor_top + 10.0, UV.y * rect_px.y);
	col *= on_floor;
	dark *= on_floor;
	COLOR = vec4(col, dark);
}
