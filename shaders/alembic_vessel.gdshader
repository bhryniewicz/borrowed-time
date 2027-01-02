// Naczynie Alembiku z arkusza klatek (AlembicSlot): płynnie przechodzi między klatkami mgły i między wierszami (poziom
// mgły przy warzeniu, stopień po ponownej destylacji). Cały arkusz w jednym prostokącie, UV 0…1 = jedna komórka.
shader_type canvas_item;

uniform vec2 cells = vec2(6.0, 11.0);  // kolumny (klatki), wiersze (stany)
uniform float row_a = 0.0;
uniform float row_b = 0.0;
uniform float row_k : hint_range(0.0, 1.0) = 0.0;
uniform float lift = 1.0;  // rozjaśnia samo żelazo, bez zielonej mgły
uniform float frame = 0.0;  // z ułamkiem – dwie sąsiednie klatki się przenikają

vec4 premul(vec4 c) {
	return vec4(c.rgb * c.a, c.a);
}

void fragment() {
	vec2 half_px = TEXTURE_PIXEL_SIZE * cells * 0.5;
	vec2 uv = clamp(UV, half_px, 1.0 - half_px);
	float f0 = floor(frame);
	float f1 = mod(f0 + 1.0, cells.x);
	float fk = frame - f0;
	vec4 a = mix(premul(texture(TEXTURE, (uv + vec2(f0, row_a)) / cells)), premul(texture(TEXTURE, (uv + vec2(f1, row_a)) / cells)), fk);
	vec4 b = mix(premul(texture(TEXTURE, (uv + vec2(f0, row_b)) / cells)), premul(texture(TEXTURE, (uv + vec2(f1, row_b)) / cells)), fk);
	vec4 c = mix(a, b, row_k);
	c.rgb *= mix(lift, 1.0, smoothstep(0.02, 0.12, c.g - max(c.r, c.b)));
	COLOR = vec4(c.rgb / max(c.a, 0.001), c.a);
}
