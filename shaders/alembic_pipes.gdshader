// Neonowy płyn w rurach maszyny destylacji (AlembicDistillPipes) i jego poświata na murze. Mapa `pipes_flow`
// (pack_panel.py): R, G = droga wzdłuż rury (px, 16 bitów), B = w poprzek, A = 1 w rurze, poza nią zanikanie poświaty.
// Płyn – schodki tokenów, przesuwane całymi kratkami; poświata dodaje światło (premul, alfa 0).
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform sampler2D flow_map : filter_nearest, repeat_disable;
uniform vec4 deep : source_color = vec4(0.05, 0.05, 0.06, 1.0);  // Pal.VOID_DEEP
uniform vec4 dark : source_color = vec4(0.31, 0.47, 0.32, 1.0);  // Pal.GRACE_DARK
uniform vec4 light : source_color = vec4(0.44, 0.69, 0.44, 1.0);  // Pal.GRACE
uniform vec4 pale : source_color = vec4(0.95, 0.85, 0.85, 1.0);  // Pal.BONE
uniform float flow = 0.0;    // przesunięcie wzoru (px)
uniform float power = 1.0;   // 0 – rury zgasły
uniform float heat = 0.0;    // błysk wygranej / pęd bębna
uniform float pulse = -999.0;  // czoło impulsu (droga, px)

const float CELL = 2.0;
const float SLUG = 132.0;  // co tyle px jaśniejsza fala
const float PULSE_W = 150.0;

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0, 1.0)), f.x), f.y);
}

// jasność fali w miejscu q: ostre czoło, długi ogon
float slug(float q) {
	float t = fract(q / SLUG);
	return t * t * t * smoothstep(1.0, 0.94, t);
}

void fragment() {
	vec4 m = texture(flow_map, UV);
	if (m.a <= 0.0) {
		discard;
	}
	float s = floor(m.r * 255.0 + 0.5) * 256.0 + floor(m.g * 255.0 + 0.5);
	float front = s > pulse ? 0.0 : clamp(1.0 - (pulse - s) / PULSE_W, 0.0, 1.0);
	if (m.b > 0.0) {
		float a = (m.b * 255.0 - 128.0) / 120.0;
		float q = floor((s - floor(flow)) / CELL) * CELL;
		float side = UV.x < 0.54 ? 0.0 : 37.0;  // nitki nie są lustrem; granica omija bańkę w łuku
		float n = noise(vec2(q / 30.0, a * 1.7 + 5.0 + side)) * 0.65 + noise(vec2(q / 11.0, a * 2.6 + 19.0 + side)) * 0.35;
		float v = n * 0.62 + slug(q) * 0.55 + 0.12 - a * a * 0.30 + heat * 0.32 + front * 0.55;
		v = mix(-0.2, v, power);
		vec3 c = mix(deep.rgb, dark.rgb, 0.35 * power);
		c = v > 0.10 ? mix(deep.rgb, dark.rgb, 0.7) : c;
		c = v > 0.26 ? dark.rgb : c;
		c = v > 0.40 ? mix(dark.rgb, light.rgb, 0.55) : c;
		c = v > 0.52 ? light.rgb : c;
		c = v > 0.76 ? mix(light.rgb, pale.rgb, 0.45) : c;
		c = v > 0.98 ? mix(light.rgb, pale.rgb, 0.8) : c;
		if (a > 0.42 && a < 0.62) {  // blik na szkle
			c = mix(c, pale.rgb, 0.10 + 0.22 * power);
		}
		COLOR = vec4(c, 1.0);
	} else {
		float soft = max(front, clamp(1.0 - (s - pulse) / 40.0, 0.0, 1.0) * step(pulse, s));  // bez ostrej krawędzi na murze
		float fall = m.a * 255.0 / 200.0;
		float g = fall * power * (0.17 + 0.13 * (0.5 + 0.5 * sin((s - flow) / SLUG * TAU - 0.9)) + 0.20 * heat + 0.42 * soft);
		COLOR = vec4(light.rgb * vec3(0.72, 1.12, 0.74) * g, 0.0);
	}
}
