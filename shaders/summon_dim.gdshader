// Przywołanie Maszyny – lokalne przygaszenie otoczenia i wypalony ślad (MachineSummonFx). Mieszanie zwykłe: barwa
// `shade` (token Pal) z alfą = miękka elipsa przygaszenia + plama wypalenia z szumem przy dolnej krawędzi środka.
shader_type canvas_item;

uniform vec4 shade : source_color = vec4(0.05, 0.05, 0.06, 1.0);
uniform float dim = 0.0;          // przygaszenie otoczenia (alfa w środku)
uniform float scorch = 0.0;       // wypalony ślad
uniform vec2 scorch_at = vec2(0.5, 0.8);   // środek śladu (UV)
uniform vec2 scorch_r = vec2(0.12, 0.035); // półosie śladu (UV)
uniform vec2 hole_at = vec2(0.5, 0.8);    // Maszyna – bez przygaszenia (UV)
uniform vec2 hole_r = vec2(0.08, 0.1);
uniform float hole_k = 0.0;       // jak bardzo Maszyna wyjęta z przygaszenia (rośnie z materializacją)
// znak na posadzce leży pod przygaszeniem (warstwa pod Maszynami) – jego elipsa przygasa słabiej, póki świeci
uniform vec2 sign_at = vec2(0.5, 0.8);
uniform vec2 sign_r = vec2(0.2, 0.08);
uniform float sign_k = 0.0;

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

void fragment() {
	vec2 c = (UV - vec2(0.5, 0.62)) * vec2(2.0, 1.7);
	float d = smoothstep(1.0, 0.15, length(c)) * dim;
	d *= mix(1.0, smoothstep(0.7, 1.3, length((UV - hole_at) / hole_r)), hole_k);
	d *= mix(1.0, smoothstep(0.75, 1.15, length((UV - sign_at) / sign_r)), sign_k);
	vec2 q = (UV - scorch_at) / scorch_r;
	float n = vnoise(UV * vec2(60.0, 30.0)) * 0.5 + vnoise(UV * vec2(150.0, 70.0)) * 0.5;
	float s = smoothstep(1.0, 0.3, length(q) + (n - 0.5) * 0.6) * scorch;
	COLOR = vec4(shade.rgb, clamp(max(d, s * 0.75), 0.0, 1.0));
}
