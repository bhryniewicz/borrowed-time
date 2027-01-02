// Portal wejścia stworów (02.01.2027, scripts/ui/roads/road_portal.gd). TEXTURE ma trzy pola obok siebie (węzeł
// rysuje pierwsze): 0 kamień, 1 współrzędne mgły (R, G) i odległość od brzegu otworu (B), 2 maska mgły (R), światło
// mgły na kamieniu (G), łuna na posadzce (B). `power` 0 – zgasły i pusty, 1 – stwory wychodzą; `clock` stoi przy
// „Ogranicz ruch”; `swirl` – 1 wir (krąg w posadzce), mniej – kłęby idące w górę.
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform vec4 deep : source_color;
uniform vec4 low : source_color;
uniform vec4 mid : source_color;
uniform vec4 high : source_color;
uniform float clock = 0.0;
uniform float power = 0.0;
uniform float pulse = 0.0;  // ktoś wychodzi: mgła pęcznieje od środka i rozbłyska
uniform float swirl = 0.3;
uniform float stone_light = 0.8;
uniform float floor_light = 0.5;

float hash(vec2 p) {
	vec3 q = fract(vec3(p.xyx) * 0.1031);
	q += dot(q, q.yzx + 33.33);
	return fract((q.x + q.y) * q.z);
}

float soft_noise(vec2 p) {
	vec2 i = floor(p);
	vec2 f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(hash(i), hash(i + vec2(1.0, 0.0)), f.x), mix(hash(i + vec2(0.0, 1.0)), hash(i + vec2(1.0)), f.x), f.y);
}

float cloud(vec2 p) {
	return soft_noise(p) * 0.6 + soft_noise(p * 2.1 + 7.3) * 0.3 + soft_noise(p * 4.3 + 3.1) * 0.1;
}

// kłęby: skręcone wokół środka otworu, zawinięte drugą chmurą
float mist_at(vec2 q) {
	float r = length(q);
	float a = swirl * (2.6 * exp(-r * 5.0) * 2.0 + clock * 0.35);
	vec2 p = mat2(vec2(cos(a), sin(a)), vec2(-sin(a), cos(a))) * q * 6.5;
	p.y -= clock * 0.45 * (1.0 - swirl);
	vec2 roll = vec2(cloud(p * 0.7 + vec2(0.0, clock * 0.16)), cloud(p * 0.7 + vec2(5.2, 1.7 - clock * 0.13)));
	return smoothstep(0.25, 0.78, cloud(p + roll * 1.35));
}

vec3 tone(float k) {
	k = clamp(k, 0.0, 3.0);
	if (k < 1.0) {
		return mix(deep.rgb, low.rgb, k);
	}
	return k < 2.0 ? mix(low.rgb, mid.rgb, k - 1.0) : mix(mid.rgb, high.rgb, k - 2.0);
}

void fragment() {
	vec2 cell = vec2(1.0 / 3.0, 0.0);
	vec4 stone = texture(TEXTURE, UV);
	vec3 data = texture(TEXTURE, UV + cell).rgb;
	vec3 aux = texture(TEXTURE, UV + cell * 2.0).rgb;
	vec2 q = data.rg - 0.5;
	q *= 1.0 - pulse * 0.45 * exp(-dot(q, q) * 6.0);
	float n = mist_at(q);
	float rim = exp(-data.b * 9.0);
	float base = smoothstep(0.1, -0.35, q.y) * (1.0 - swirl);
	// zgasły portal: mgła opada do progu i przy brzegu, środek pusty
	float body = clamp(n * 1.25 + rim * 0.8 + base * 0.45 + pulse * 0.45 * exp(-dot(q, q) * 9.0), 0.0, 2.4);
	float fill = smoothstep(0.9 - power * 1.6, 2.1 - power * 1.3, body + 0.3);
	vec3 fog = tone(body * (0.3 + power * 1.0)) * fill * smoothstep(0.0, 0.75, power);
	vec3 rgb = mix(stone.rgb, stone.rgb * 0.5 + fog, aux.r);
	float breathe = 0.9 + 0.1 * sin(clock * 1.7);
	float shine = power * power * breathe + pulse * 0.55;
	rgb += mid.rgb * aux.g * stone_light * shine * (1.0 - aux.r);
	vec3 halo = mid.rgb * aux.b * floor_light * shine;
	COLOR = vec4(rgb * stone.a + halo, stone.a);
}
