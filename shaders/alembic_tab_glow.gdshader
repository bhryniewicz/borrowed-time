// Zielony rozbłysk ikony zakładki: szarości ikony przechodzą w zieleń palety (void → grace-dark → grace → bone),
// po ikonie od dołu do góry biegnie jaśniejszy pas (jak płyn w kolbie). Kontur zostaje ciemny.
shader_type canvas_item;

uniform vec4 low : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 mid : source_color = vec4(0.0, 0.5, 0.0, 1.0);
uniform vec4 high : source_color = vec4(0.0, 1.0, 0.0, 1.0);
uniform vec4 top : source_color = vec4(1.0);
uniform float amount : hint_range(0.0, 1.0) = 0.0;
uniform float sweep = -1.0;  // 0 – dół ikony, 1 – góra; poza zakresem – brak pasa

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float l = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	float band = step(abs((1.0 - UV.y) - sweep), 0.10);
	float g = l + band * 0.22 * step(0.14, l);
	vec3 c = g < 0.14 ? low.rgb : (g < 0.27 ? mid.rgb : (g < 0.62 ? high.rgb : top.rgb));
	COLOR = vec4(mix(t.rgb, c, amount), t.a);
}
