// Rozmyte biuro pod rozmowa z Kadrami (samouczek, 26.12.2026): dysk Vogela z waga Gaussa, potem przyciemnienie do
// `tint`. Kolor i sile podaje skrypt; liczone raz do SubViewportu (call_screen.gd), nie co klatke.
shader_type canvas_item;

uniform float radius = 22.0; // px pliku
uniform float dim : hint_range(0.0, 1.0) = 0.32;
uniform vec4 tint : source_color = vec4(0.0, 0.0, 0.0, 1.0);

const int TAPS = 96;
const float GOLDEN = 2.39996323;

void fragment() {
	vec3 sum = texture(TEXTURE, UV).rgb;
	float total = 1.0;
	for (int i = 1; i < TAPS; i++) {
		float r = sqrt(float(i) / float(TAPS));
		float a = float(i) * GOLDEN;
		float w = exp(-2.0 * r * r);
		vec2 at = clamp(UV + vec2(cos(a), sin(a)) * r * radius * TEXTURE_PIXEL_SIZE, vec2(0.002), vec2(0.998));
		sum += texture(TEXTURE, at).rgb * w;
		total += w;
	}
	COLOR = vec4(mix(sum / total, tint.rgb, dim), COLOR.a);
}
