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

void fragment() {
	vec4 t = COLOR;  // tekstura × modulate (alfa całości)
	float y = 1.0 - (UV.y - v0) / max(v1 - v0, 1e-5);  // 0 – podstawa, 1 – szczyt
	float on = step(y, reveal);
	float band = on * smoothstep(reveal - edge, reveal, y) * step(reveal, 0.999);
	float a = t.a * on;
	vec3 ink = t.rgb * (1.0 - wet * band);
	COLOR = vec4(mix(vec3(1.0), ink, a), 1.0);
}
