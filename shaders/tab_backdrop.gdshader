// Tło zakładki (TabBackdrop): kadr ilustracji Piwnicy cofnięty w głąb – miękkie rozmycie (12 próbek, `blur_px`
// w px tekstury), przyciemnienie, odbarwienie, ton pomieszczenia (`tint_color` z tokenów Pal), mgła od podłogi
// (`fog_*`, kolor `vignette_color`) i winieta. Kolory podaje skrypt z `Pal` – tu tylko proporcje.
shader_type canvas_item;

uniform float blur_px = 1.5;
uniform float darken : hint_range(0.0, 1.0) = 0.4;
uniform float desat : hint_range(0.0, 1.0) = 0.2;
uniform vec4 tint_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float tint_amount : hint_range(0.0, 1.0) = 0.2;
uniform vec4 vignette_color : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform float vignette_strength : hint_range(0.0, 1.0) = 0.8;
uniform float vignette_inner = 0.35;
uniform float vignette_outer = 0.95;
uniform float fog_from = 0.72;
uniform float fog_amount : hint_range(0.0, 1.0) = 0.55;
uniform vec2 rect_size = vec2(1507.0, 1080.0);

varying vec2 local_px;

const vec2 TAPS[12] = vec2[](
	vec2(1.0, 0.0), vec2(-1.0, 0.0), vec2(0.0, 1.0), vec2(0.0, -1.0),
	vec2(0.7, 0.7), vec2(-0.7, 0.7), vec2(0.7, -0.7), vec2(-0.7, -0.7),
	vec2(2.0, 0.6), vec2(-2.0, -0.6), vec2(0.6, -2.0), vec2(-0.6, 2.0));

void vertex() {
	local_px = VERTEX;
}

void fragment() {
	vec4 c = texture(TEXTURE, UV);
	if (blur_px > 0.0) {
		for (int i = 0; i < 12; i++) {
			c += texture(TEXTURE, UV + TAPS[i] * blur_px * TEXTURE_PIXEL_SIZE);
		}
		c /= 13.0;
	}
	vec3 rgb = c.rgb;
	float l = dot(rgb, vec3(0.299, 0.587, 0.114));
	rgb = mix(rgb, vec3(l), desat);
	rgb = mix(rgb, rgb * tint_color.rgb * 2.0, tint_amount);
	rgb *= 1.0 - darken;
	vec2 p = local_px / max(rect_size, vec2(1.0));
	float fog = smoothstep(fog_from, 1.0, p.y) * fog_amount;
	rgb = mix(rgb, vignette_color.rgb, fog);
	vec2 q = (p - 0.5) * vec2(rect_size.x / max(rect_size.y, 1.0), 1.0);
	float v = smoothstep(vignette_inner, vignette_outer, length(q) * 1.15);
	rgb = mix(rgb, vignette_color.rgb, v * vignette_strength);
	COLOR = vec4(rgb, 1.0);
}
