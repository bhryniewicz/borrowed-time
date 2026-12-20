// Wybór postaci „Szereg skazańców” (18.12.2026): postać w szeregu – półmrok, sylwetka, obwódka światła z góry
// (rim light w kolorze snopu) i zimny kontur sylwetki zablokowanej. Ilustracja (filtr liniowy) – miękko.
// Kolory podaje skrypt z Pal (ink, rim_col, edge_col); `shade` – mnożnik jasności i krycie (nie kolor palety).
shader_type canvas_item;

uniform vec4 shade = vec4(1.0, 1.0, 1.0, 1.0);
uniform float silhouette : hint_range(0.0, 1.0) = 0.0;
uniform vec4 ink : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 rim_col : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float rim = 0.0;
uniform float rim_px = 4.0;
uniform vec4 edge_col : source_color = vec4(1.0, 1.0, 1.0, 1.0);
uniform float edge = 0.0;
uniform float edge_px = 2.0;

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	vec2 px = TEXTURE_PIXEL_SIZE;
	vec3 rgb = mix(t.rgb, ink.rgb, silhouette) * shade.rgb;
	float a = t.a;
	if (rim > 0.0) {
		float up = 0.0;
		up += texture(TEXTURE, UV - vec2(0.0, px.y * rim_px)).a;
		up += texture(TEXTURE, UV - vec2(px.x, px.y * rim_px * 0.6)).a;
		up += texture(TEXTURE, UV - vec2(-px.x, px.y * rim_px * 0.6)).a;
		float r = clamp(a - up / 3.0, 0.0, 1.0) * rim;
		rgb += rim_col.rgb * r;
	}
	vec4 base = vec4(rgb, a * shade.a);
	if (edge > 0.0) {
		float m = 0.0;
		for (int i = 0; i < 8; i++) {
			float ang = float(i) * 0.785398;
			m = max(m, texture(TEXTURE, UV + vec2(cos(ang), sin(ang)) * px * edge_px).a);
		}
		float e = clamp(m - a, 0.0, 1.0) * edge * shade.a;
		float oa = base.a + e * (1.0 - base.a);
		vec3 oc = oa > 0.0 ? (base.rgb * base.a + edge_col.rgb * e * (1.0 - base.a)) / oa : base.rgb;
		base = vec4(oc, oa);
	}
	COLOR = base;
}
