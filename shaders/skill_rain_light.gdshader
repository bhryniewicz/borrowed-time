// „Krwawy deszcz” na całej scenie: czyta gotowy obraz, zalewa go czerwienią, pod sklepieniem wiszą skrzepłe chmury,
// z których cieknie; na tym trzy warstwy skośnych kropli (daleka, środkowa, bliska) i mokry połysk na wypukłościach.
// ash = 1: ta sama scena w szarości, zamiast krwi wolno opada czarny popiół.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_linear;
uniform vec2 rect_px = vec2(1920.0, 1080.0);
uniform float panel_x = 1401.0;      // lewa krawędź automatu
uniform float dim_field = 1.0;       // jasność pola gry
uniform float dim_panel = 1.0;       // jasność automatu
uniform float time_s = 0.0;
uniform vec2 shake = vec2(0.0);
uniform float amount = 0.0;          // 0…1: zabarwienie sceny
uniform float cloud = 0.0;           // gęstość chmur
uniform float rain = 0.0;            // gęstość deszczu
uniform float wet = 0.0;             // połysk mokrych powierzchni
uniform float glare = 0.0;           // błysk wyrzutu (mnoży obraz)
uniform float ash = 0.0;
uniform vec4 c_deep : source_color;
uniform vec4 c_blood : source_color;
uniform vec4 c_hot : source_color;
uniform vec4 c_bone : source_color;
uniform vec4 c_soot : source_color;
uniform vec4 c_grey : source_color;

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

// krople: x = krycie, y = światło 0…1, z = blik
vec3 drops(vec2 p, vec2 cell, float speed, float width, float dens, float soft, float seed) {
	p.x += p.y * 0.21;
	float c = floor(p.x / cell.x);
	float h = hash(vec2(c, seed));
	float y = p.y / cell.y - time_s * speed * (0.85 + 0.3 * h) / cell.y - h * 17.0;
	float r = floor(y);
	if (hash(vec2(c + 3.1, r + seed)) > dens) {
		return vec3(0.0);
	}
	float len = mix(0.30, 0.85, hash(vec2(c + 7.7, r)));
	float a = (fract(y) - (1.0 - len)) / len;  // 0 ogon … 1 główka
	float dx = (fract(p.x / cell.x) - 0.2 - 0.6 * hash(vec2(c, r + 1.7))) * cell.x;
	float w = width * (0.6 + 0.8 * hash(vec2(r, c))) * pow(max(a, 0.0), 0.75) * sqrt(clamp((1.0 - a) * cell.y * len / (width * 2.0), 0.0, 1.0));
	float m = step(0.0, a) * smoothstep(w + soft, w - soft * 0.4, abs(dx)) * step(0.05, w);
	float side = clamp(0.5 - dx / max(w, 0.5) * 0.5, 0.0, 1.0);  // światło z lewej
	return vec3(m, mix(0.15, 1.0, side * a), smoothstep(0.55, 0.95, a) * exp(-pow((dx / max(w, 0.5) + 0.35) * 3.5, 2.0)));
}

// płatki popiołu: x = krycie, y = jasność
vec2 flakes(vec2 p, float cell, float speed, float size, float seed) {
	p.y -= time_s * speed;
	p.x += time_s * speed * 0.35 + sin(time_s * 1.3 + floor(p.y / cell) * 2.1 + seed) * cell * 0.18;
	vec2 id = floor(p / cell);
	vec2 f = (fract(p / cell) - 0.25 - 0.5 * vec2(hash(id + seed), hash(id + seed + 5.0))) * cell;
	float an = hash(id + 2.0) * 6.28 + time_s * (hash(id) - 0.5) * 5.0;
	f = mat2(vec2(cos(an), sin(an)), vec2(-sin(an), cos(an))) * f * vec2(1.0, 1.6 + sin(an * 1.7));
	float s = size * (0.35 + 0.9 * hash(id + 9.0)) * (0.7 + 0.6 * vn(f / size * 1.6 + id * 3.0));
	return vec2(smoothstep(s + 1.0, s - 1.0, length(f)) * step(hash(id + 4.0), rain), hash(id + 1.0));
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
	vec3 red = c_hot.rgb / c_hot.r;
	vec3 grade = mix(g * vec3(1.35, 0.42, 0.40) + src * vec3(0.35, 0.10, 0.10), vec3(g) * 1.15 + c_grey.rgb * 0.10, ash);
	vec3 col = mix(src, grade, amount * 0.72 * field) * mix(dim_panel, dim_field, field);
	// mokro: krawędzie zwrócone w górę łapią światło, drży od kropli
	float ridge = clamp(slope.y * 3.0 + slope.x * 1.5, 0.0, 1.0) * smoothstep(300.0, 460.0, p.y);
	float shiver = 0.55 + 0.9 * vn(p / vec2(26.0, 13.0) + vec2(0.0, time_s * 9.0));
	col += ridge * shiver * wet * field * (1.0 - ash) * mix(c_hot.rgb, c_bone.rgb, 0.45) * 0.55;
	col += (src * 0.8 + g * red * 0.9) * glare * mix(red, vec3(1.0), ash) * mix(0.35, 1.0, field);
	if (cloud > 0.0 && p.y < 460.0 && field > 0.0) {
		vec2 c = p / vec2(190.0, 105.0);
		float n = fbm(c + vec2(time_s * -0.16, fbm(c * 1.5 + time_s * 0.12) * 1.6));
		float hang = vn(vec2(p.x / 17.0, p.y / 260.0 - time_s * 0.9)) * vn(vec2(p.x / 61.0, 3.0));  // skapujące nitki
		float dens = smoothstep(0.34, 0.60, n + 0.52 + hang * 0.45 * (1.0 - ash) - p.y / 300.0) * cloud * field;
		float puff = smoothstep(0.34, 0.72, n) * (0.65 + 0.35 * smoothstep(0.0, 240.0, p.y));
		vec3 cc = mix(mix(c_deep.rgb * 0.40, c_blood.rgb * 0.50, puff * puff), mix(c_soot.rgb, c_grey.rgb * 0.8, puff), ash);
		col = mix(col, cc, clamp(dens * 0.94, 0.0, 1.0));
	}
	if (rain > 0.0 && field > 0.0) {
		if (ash > 0.5) {
			vec2 a = flakes(p, 46.0, 170.0, 4.0, 3.0);
			vec2 b = flakes(p + 31.0, 92.0, 260.0, 8.0, 11.0);
			vec2 d = flakes(p + 77.0, 210.0, 430.0, 15.0, 23.0);
			col = mix(col, mix(c_soot.rgb, c_grey.rgb, step(0.72, a.y)), a.x * 0.8 * field);
			col = mix(col, mix(c_soot.rgb, c_grey.rgb * 1.2, step(0.78, b.y)), b.x * 0.92 * field);
			col = mix(col, c_soot.rgb * 0.8, d.x * 0.92 * field);
		} else {
			vec3 a = drops(p, vec2(15.0, 210.0), 1500.0, 1.0, rain * 0.62, 0.9, 3.0);
			vec3 b = drops(p, vec2(34.0, 380.0), 2100.0, 2.0, rain * 0.55, 0.9, 11.0);
			vec3 d = drops(p, vec2(150.0, 900.0), 3100.0, 5.2, rain * 0.42, 2.6, 23.0);
			float haze = rain * 0.10 * (0.6 + 0.8 * vn(vec2((p.x + p.y * 0.21) / 60.0, p.y / 500.0 - time_s * 3.0)));
			col = mix(col, c_blood.rgb * 0.55, haze * field);
			col = mix(col, mix(c_deep.rgb, c_blood.rgb, a.y) * 0.9, a.x * 0.65 * field);
			col = mix(col, mix(c_deep.rgb, c_blood.rgb * 1.15, b.y) + c_bone.rgb * b.z * 0.35, b.x * 0.92 * field);
			col = mix(col, mix(c_deep.rgb * 0.8, c_blood.rgb, d.y) + c_bone.rgb * d.z * 0.5, d.x * 0.90 * field);
		}
	}
	COLOR = vec4(col, 1.0);
}
