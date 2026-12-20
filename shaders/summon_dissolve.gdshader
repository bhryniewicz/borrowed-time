// Przywołanie Maszyny – materializacja ilustracji (MachineSummonFx ustawia ten materiał na grafice MachineView na czas
// efektu). Sylwetka = maska alfy tekstury wypełniona światłem (`light`), od dołu do góry „zastyga” w ilustrację:
// próg z szumem, żarząca się krawędź (`edge`), po zastygnięciu krótki powidok (`after`). Współrzędne lokalne węzła
// (VERTEX) – działa też z klatkami AtlasTexture.
shader_type canvas_item;

uniform vec4 light : source_color = vec4(0.95, 0.85, 0.85, 1.0);
uniform vec4 edge : source_color = vec4(0.94, 0.1, 0.1, 1.0);
uniform vec2 body_y = vec2(0.0, 128.0);  // górna i dolna krawędź bryły (px lokalne, bez pustego marginesu)
uniform float progress = 0.0;     // 0 = nic nie zastygło, 1 = cała ilustracja
uniform float sil = 0.0;          // jasność sylwetki ze światła (część jeszcze nie zastygła)
uniform float after = 0.0;        // powidok na zastygłej części (barwa krawędzi)
uniform float fade = 1.0;         // mnożnik alfy (Ogranicz ruch – sam zanik)
uniform float t = 0.0;

varying vec2 local;

float hash(vec2 p) {
	p = fract(p * vec2(123.34, 456.21));
	p += dot(p, p + 45.32);
	return fract(p.x * p.y);
}

float vnoise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	vec2 u = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), u.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), u.x), u.y);
}

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec4 tex = texture(TEXTURE, UV);
	float h = (body_y.y - local.y) / max(body_y.y - body_y.x, 1.0);
	float n = vnoise(local / 14.0) * 0.65 + vnoise(local / 5.0) * 0.35;
	float thr = progress * 1.3 - 0.15;
	float d = h + (n - 0.5) * 0.3;
	float solid = smoothstep(thr + 0.01, thr - 0.03, d);
	float edge_g = smoothstep(0.08, 0.0, abs(d - thr)) * step(0.001, progress) * step(progress, 0.999);
	float flick = 0.8 + 0.2 * sin(t * 37.0 + n * 12.0);
	vec3 sil_col = mix(edge.rgb, light.rgb, 0.55 + 0.45 * n) * flick;
	vec3 real = tex.rgb + edge.rgb * after * (0.5 + 0.5 * n);
	vec3 rgb = mix(sil_col, real, solid);
	rgb = mix(rgb, mix(edge.rgb, light.rgb, 0.4), edge_g);
	float a = tex.a * clamp(max(solid, max(sil * (0.75 + 0.25 * n), edge_g)), 0.0, 1.0) * fade;
	COLOR = vec4(min(rgb, vec3(1.0)), a);
}
