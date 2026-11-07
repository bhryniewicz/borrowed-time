// Holo rzadkości 7 (kamień M8 §9, D108) – „holo w paletach”: piksele ramki w tokenach `bone` / `alarm` / `blood`
// przesuwają się po tej samej trójce tokenów ukośnymi pasami, skokowo (floor(TIME * fps)) – bez nowych kolorów,
// bez alfy, bez interpolacji. Pozostałe piksele (void, void-2, ilustracja) bez zmian.
// Kwantyzacja do pikseli tekstury (karta 120×172 ×2 → pas co `band` px grafiki).
// `frozen` (Ogranicz ruch) = klatka 0 – holo statyczne. Kolory podaje skrypt z Pal (FateCard).
shader_type canvas_item;
render_mode unshaded;

uniform vec4 c_bone : source_color;
uniform vec4 c_alarm : source_color;
uniform vec4 c_blood : source_color;
uniform float fps = 6.0;
uniform float band = 6.0;
uniform bool frozen = false;

bool same(vec3 a, vec3 b) {
	return distance(a, b) < 0.01;
}

void fragment() {
	vec4 col = texture(TEXTURE, UV);
	int idx = -1;
	if (same(col.rgb, c_bone.rgb)) { idx = 0; }
	else if (same(col.rgb, c_alarm.rgb)) { idx = 1; }
	else if (same(col.rgb, c_blood.rgb)) { idx = 2; }
	if (idx >= 0 && col.a > 0.5) {
		vec2 tp = floor(UV / TEXTURE_PIXEL_SIZE);
		float t = frozen ? 0.0 : floor(TIME * fps);
		float d = floor((tp.x + tp.y + t * 2.0) / band);
		int k = (idx + int(mod(d, 3.0))) % 3;
		col.rgb = k == 0 ? c_bone.rgb : (k == 1 ? c_alarm.rgb : c_blood.rgb);
	}
	COLOR = col;
}
