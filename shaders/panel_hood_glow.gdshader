shader_type canvas_item;
render_mode blend_add, unshaded;
// Poświata kaptura (PanelHood): mapa R = pustka twarzy, G = podszewka i rąbek, B = krawędź z aureolą.
// `level` 0…1.6. Do ~0.55 światło siedzi w głębi pustki (ładowanie, „prawie trafione”); wylewa się na rąbek,
// tkaninę i kamień dopiero wyżej – to odróżnia moc gotową. `style`: efekt w środku, inny dla każdej barwy klasy.

uniform vec3 deep : source_color;
uniform vec3 mid : source_color;
uniform vec3 hot : source_color;
uniform int style = 0;  // 0 czerwona – ogień, 1 biała – równe światło i blade promienie, 2 zielona i 3 niebieska – wijące się opary
uniform float level = 0.0;
uniform float time_s = 0.0;
uniform float cell = 0.0;  // > 0: siatka tylu px panelu i skokowe stopnie (wariant B)
uniform vec2 size_px = vec2(200.0, 160.0);

float hash(vec2 p) {
	return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453);
}

float noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

// ogień: szybkie kłęby lecące w górę
float fire(vec2 p) {
	vec2 q = p * vec2(0.075, 0.055) + vec2(0.0, time_s * 0.55);
	float smoke = noise(q + noise(q * 1.7 + time_s * 0.2) * 1.3) * 0.65 + noise(q * 2.6 + 7.0) * 0.35;
	return mix(1.0, 0.25 + 1.15 * smoke, 0.8);
}

// równe, zimne światło: jednolita mgła, w niej kilka szerokich, miękkich smug spod szczytu kaptura, prawie nieruchomych
float rays(vec2 p) {
	vec2 d = p - vec2(100.0, 6.0);
	float a = atan(d.x, max(d.y, 1.0));
	float r = noise(vec2(a * 8.0 + time_s * 0.12, 3.0)) * 0.7 + noise(vec2(a * 17.0 - time_s * 0.17, 9.0)) * 0.3;
	float mist = noise(p * 0.045 + vec2(time_s * 0.12, -time_s * 0.05));
	return 0.52 + 0.55 * smoothstep(0.05, 0.95, r) + 0.42 * (mist - 0.5);
}

// opary trucizny: cienkie, wijące się smugi z ciemnymi przerwami, powoli w górę
float fumes(vec2 p) {
	vec2 q = p * vec2(0.050, 0.030) + vec2(0.0, time_s * 0.16);
	vec2 w = vec2(noise(q * 1.3 + time_s * 0.07), noise(q * 1.3 + 11.0 - time_s * 0.05)) - 0.5;
	q += w * 2.6;
	float a = 1.0 - abs(2.0 * noise(q) - 1.0);
	float b = 1.0 - abs(2.0 * noise(q * 2.1 + 5.0) - 1.0);
	return 0.16 + 1.05 * a * a * a + 0.42 * b * b * b;
}

void fragment() {
	vec2 p = UV * size_px;
	if (cell > 0.0) {
		p = (floor(p / cell) + 0.5) * cell;
	}
	vec3 m = texture(TEXTURE, p / size_px).rgb;
	float l = min(level, 1.0);
	float spill = smoothstep(0.55, 0.90, level) * level;
	float body = pow(m.r, mix(3.2, 0.9, l));
	float rim = m.g * 0.55;
	float halo = m.b * 0.42;
	if (style == 1) {
		body = pow(m.r, mix(2.6, 0.70, l)) * rays(p) * mix(1.25, 1.0, l);  // słaba biel ginie w szarości – mocniej
	} else if (style >= 2) {
		float f = fumes(p);
		body *= f * 1.12;
		rim *= 0.45 + 0.75 * f;  // dym liże rąbek i snuje się po barkach
		halo *= 0.35 + 0.95 * fumes(p * 0.8 + 40.0);
	} else {
		body *= fire(p);
	}
	float i = body * level * 1.05 + (rim + halo) * spill;
	if (cell > 0.0) {
		i = floor(i * 9.0 + 0.5) / 9.0;
	}
	vec3 c = i < 0.4 ? deep * i / 0.4 : mix(deep, mid, clamp((i - 0.4) / 0.3, 0.0, 1.0));
	c = mix(c, hot, smoothstep(0.8, 1.6, i));
	COLOR = vec4(c * COLOR.a, 1.0);
}
