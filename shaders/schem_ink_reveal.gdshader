// Rysunek Maszyny tuszem na pergaminie zwoju schematu (ReelBonusPrize, 20.12.2026): mnożenie (tusz wsiąka w
// pergamin, nie jest wklejony) + odsłanianie od podstawy w górę z ciemniejszym, „mokrym” brzegiem pióra.
// `reveal` 0…1 – część wysokości odsłonięta od dołu, `edge` – wysokość mokrego brzegu (część UV), `wet` – jego siła.
// Barwy wyłącznie z tekstury (ilustracja `filter: linear`), alfa całości = modulate.
shader_type canvas_item;
render_mode blend_mul;

uniform float reveal = 1.0;
uniform float edge = 0.06;
uniform float wet = 0.45;
uniform float v0 = 0.0;  // zakres UV.y rysunku w atlasie (region): góra, dół
uniform float v1 = 1.0;
uniform float cells = 0.0;  // > 0: gruby piksel – tyle komórek na wysokość rysunku (arkusz pokazu wygranej)

varying float tint_a;

void vertex() {
	tint_a = COLOR.a;
}

void fragment() {
	vec4 t = COLOR;  // tekstura × modulate (alfa całości)
	vec2 uv = UV;
	if (cells > 0.0) {
		uv = (floor(UV * cells) + 0.5) / cells;
		vec4 s = vec4(0.0);
		for (int i = 0; i < 9; i++) {
			vec4 q = textureLod(TEXTURE, uv + (vec2(float(i % 3), float(i / 3)) - 1.0) / (cells * 3.0), 0.0);
			s += vec4(q.rgb * q.a, q.a);
		}
		float k = step(3.4, s.a);
		t = vec4(floor(s.rgb / max(s.a, 0.001) * 4.0 + 0.5) / 4.0, k * tint_a);
	}
	float y = 1.0 - (uv.y - v0) / max(v1 - v0, 1e-5);  // 0 – podstawa, 1 – szczyt
	float on = step(y, reveal);
	float band = on * smoothstep(reveal - edge, reveal, y) * step(reveal, 0.999);
	float a = t.a * on;
	vec3 ink = t.rgb * (1.0 - wet * band);
	COLOR = vec4(mix(vec3(1.0), ink, a), 1.0);
}
