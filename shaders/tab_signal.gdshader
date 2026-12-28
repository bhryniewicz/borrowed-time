// Sygnał na IKONIE zakładki prawego panelu (TabSignal): szarości ikony przechodzą w rampę koloru sygnału
// (low → mid → high → top), wokół sylwetki poświata w trzech równych stopniach co 2 px (bez rozmycia – pixel art).
// Ruch (TabSignal.motion): obrót wokół `pivot` – każdy piksel ekranu
// szuka swojego piksela ikony (Nearest), więc krawędzie zostają twarde, a poświata idzie za sylwetką.
// Prostokąt jest większy od tekstury o `pad` px z każdej strony. Tło łuku zostaje nietknięte.
shader_type canvas_item;

// własny uniform: wbudowanego TEXTURE nie wolno podawać funkcjom (błąd kompilatora shaderów Godota)
uniform sampler2D icon_tex : filter_nearest, repeat_disable;
uniform vec4 low : source_color = vec4(0.0, 0.0, 0.0, 1.0);
uniform vec4 mid : source_color = vec4(0.5, 0.5, 0.5, 1.0);
uniform vec4 high : source_color = vec4(1.0);
uniform vec4 top : source_color = vec4(1.0);
uniform vec4 halo : source_color = vec4(1.0);
uniform float amount : hint_range(0.0, 1.0) = 1.0;  // siła koloru
uniform float glow : hint_range(0.0, 1.0) = 1.0;    // siła poświaty
uniform float flash : hint_range(0.0, 1.0) = 0.0;   // błysk: ikona zalana kolorem `top`
uniform vec2 px_size = vec2(88.0, 96.0);
uniform float pad = 12.0;
uniform vec2 pivot = vec2(32.0, 68.0);  // px płótna ikony
uniform float angle = 0.0;

vec4 texel(vec2 q) {
	vec2 uv = (floor(q) + 0.5) / (px_size - 2.0 * pad);
	if (uv.x < 0.0 || uv.y < 0.0 || uv.x > 1.0 || uv.y > 1.0) return vec4(0.0);
	return texture(icon_tex, uv);
}

vec4 icon(vec2 p) {
	vec2 q = floor(p) + 0.5 - pad;
	vec2 d = q - pivot;
	d = vec2(cos(angle) * d.x + sin(angle) * d.y, cos(angle) * d.y - sin(angle) * d.x);
	return texel(pivot + d);
}

float ring(vec2 p, float r) {
	float a = 0.0;
	for (int i = 0; i < 16; i++) {
		float k = float(i) * 0.39269908;
		a = max(a, icon(p + vec2(cos(k), sin(k)) * r).a);
	}
	return step(0.5, a);
}

void fragment() {
	vec2 p = floor(UV * px_size / 2.0) * 2.0 + 0.5;  // poświata na siatce 2 px
	vec4 t = icon(UV * px_size);
	float l = dot(t.rgb, vec3(0.3, 0.59, 0.11));
	vec3 c = l < 0.14 ? low.rgb : (l < 0.25 ? mid.rgb : (l < 0.5 ? high.rgb : top.rgb));
	c = mix(mix(t.rgb, c, amount), top.rgb, l < 0.14 ? flash * 0.6 : flash);
	float h = max(ring(p, 3.0) * 0.55, max(ring(p, 6.0) * 0.28, ring(p, 10.0) * 0.13));
	h *= max(glow, flash);
	COLOR = t.a > 0.5 ? vec4(c, 1.0) : vec4(halo.rgb, h);
}
