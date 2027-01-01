// Wycinek postaci ożywionej ilustracji (scripts/ui/living_art.gd): siatka w px ilustracji, zginana w stawach.
// `hinge` mówi, jak bardzo wierzchołek idzie za wycinkiem, więc miękki koniec zostaje zszyty z obrazem pod spodem.
// Oddech i paralaksa u nasady są te same co w living_art.gdshader.
shader_type canvas_item;

uniform sampler2D depth_map : filter_linear, repeat_disable;
uniform sampler2D move_map : filter_linear, repeat_disable;
uniform sampler2D rig_map : filter_nearest, repeat_disable; // `piece`: R nr części (·40), G luz w stawie 0, B w dalszych
uniform vec2 art_px = vec2(1672.0, 941.0);
uniform vec4 box; // miejsce wycinka na ilustracji
uniform vec4 hinge = vec4(0.0); // od punktu xy (zszyty z obrazem) do zw (idzie cały); zero = cały wycinek
uniform mat3 own = mat3(1.0); // ruch własny
uniform mat3 carry = mat3(1.0); // ruch rodzica
uniform vec2 breath_at = vec2(-1.0); // oddech całego wycinka jak w tym punkcie; < 0 = z mapy, piksel po pikselu
uniform float depth = 0.5;
uniform vec2 look = vec2(0.0);
uniform float push = 0.0;
uniform float breath_px = 0.0;
uniform float breath_s = 5.0;
uniform float loop = 0.0;
uniform float loop_s = 60.0;
uniform float sway_px = 0.0;
uniform float sway_s = 10.0;
uniform float amount = 0.0;
uniform int piece = -1; // np. dłoń: każdy palec (z przyległą dłonią) to osobna siatka; -1 = cały wycinek
uniform vec4 bones[4]; // staw xy, kierunek kości zw
uniform int bone_count = 0;
uniform vec4 bend = vec4(0.0); // zgięcie w stawach (rad)
uniform vec2 soft = vec2(-9.0, 11.0); // px wzdłuż kości, na których staw się zgina
uniform vec4 cloth_pin; // materiał, ogon, łańcuch: od punktu przypięcia xy do wolnego końca zw
uniform vec4 cloth = vec4(0.0); // wychylenie końca xy (px), okres (s), ile fal na długości
uniform float alpha = 1.0;
uniform float bright = 0.0;
uniform vec2 air_at = vec2(0.0);
uniform sampler2D plate : filter_linear, repeat_disable;
uniform vec4 eyes[4]; // x, y, pół szerokości, pół wysokości
uniform float eye_glow = 0.6;
uniform float flare = 0.0;
uniform float blink_s = 10.0;
uniform float flash = 0.0;
uniform vec4 eye_tint = vec4(0.0); // rgb, a = 1: własna barwa żaru zamiast barwy pary
uniform vec4 lights[4]; // x, y, promień, moc w tej chwili
uniform vec4 light_tint[4]; // rgb, a: 0 = barwa pary, 1 = własna, 2 = z obrazu
uniform vec2 light_kind[4]; // siła poświaty, 1 = światło jedzie z wycinkiem

const float ZERO = 128.0 / 255.0;
const float BLINK = 0.28; // s

varying vec2 exact;
varying vec2 snapped;
varying vec2 here;

float turns(float every) {
	return max(1.0, round(loop_s / every));
}

float wave(float every, float phase) {
	return sin(TAU * (loop * turns(every) + phase));
}

vec2 spin(vec2 p, vec2 at, float a) {
	p -= at;
	return at + vec2(p.x * cos(a) - p.y * sin(a), p.x * sin(a) + p.y * cos(a));
}

void vertex() {
	vec2 px = box.xy + UV * box.zw;
	vec2 uv = px / art_px;
	vec3 dm = textureLod(depth_map, uv, 0.0).rgb;
	vec3 mm = textureLod(move_map, uv, 0.0).rgb;
	float w = 1.0;
	if (hinge != vec4(0.0)) {
		vec2 way = hinge.zw - hinge.xy;
		w = smoothstep(0.0, 1.0, dot(px - hinge.xy, way) / dot(way, way));
	}
	if (breath_at.x >= 0.0) {
		mm = mix(mm, textureLod(move_map, breath_at / art_px, 0.0).rgb, w);
		dm.g = mix(dm.g, textureLod(depth_map, breath_at / art_px, 0.0).g, w);
	}
	vec2 p = px;
	if (cloth.z > 0.0) {
		vec2 way = cloth_pin.zw - cloth_pin.xy;
		float k = clamp(dot(px - cloth_pin.xy, way) / dot(way, way), 0.0, 1.3);
		float beat = 0.75 * wave(cloth.z, -k * cloth.w) + 0.25 * wave(cloth.z * 0.43, 0.3 - k * cloth.w * 1.7);
		p += cloth.xy * k * sqrt(k) * beat * amount;
	}
	vec2 loose = vec2(1.0);
	if (piece >= 0) {
		loose = textureLod(rig_map, uv, 0.0).gb;
	}
	float follow[4];
	float last = 1.0;
	for (int i = 0; i < bone_count; i++) {
		float k = smoothstep(soft.x, soft.y, dot(px - bones[i].xy, bones[i].zw)) * (i == 0 ? loose.x : loose.y);
		last = min(last, k);
		follow[i] = last;
	}
	for (int i = bone_count - 1; i >= 0; i--) {
		p = spin(p, bones[i].xy, bend[i] * follow[i]);
	}
	p = mix(p, (own * vec3(p, 1.0)).xy, w);
	p = (carry * vec3(p, 1.0)).xy;
	float d = mix(dm.r, depth, w);
	p += (look * (d - 0.4) + (px - art_px * 0.5) * push * d) * amount;
	float inhale = breath_px * (0.5 + 0.5 * wave(breath_s, -mm.b));
	float hose = 0.7 * wave(sway_s, -mm.b) + 0.3 * wave(sway_s * 0.55, mm.b);
	p += (mm.rg - ZERO) * 2.0 * mix(inhale, sway_px * hose, smoothstep(0.1, 0.4, dm.g)) * amount;
	here = p;
	VERTEX = p;
	// projekt przyciąga wierzchołki do pełnych pikseli; zgięta siatka drżałaby, więc UV dostaje z powrotem resztę
	exact = (MODEL_MATRIX * vec4(p, 0.0, 1.0)).xy;
	snapped = floor(exact + 0.5);
}

void fragment() {
	mat2 world = mat2(dFdx(snapped), dFdy(snapped));
	mat2 tex = mat2(dFdx(UV), dFdy(UV));
	vec2 uv = UV;
	if (abs(determinant(world)) > 0.0001) {
		uv += tex * (inverse(world) * (snapped - exact));
	}
	vec4 art = texture(TEXTURE, uv);
	vec3 col = art.rgb;
	vec3 air = textureLod(plate, air_at / art_px, 0.0).rgb;
	vec2 src = box.xy + uv * box.zw;
	vec3 ember_air = mix(air, eye_tint.rgb, eye_tint.a);
	for (int i = 0; i < 4; i++) {
		vec4 e = eyes[i];
		if (e.z > 0.0) {
			vec2 g = (src - e.xy) / e.zw;
			float d = dot(g, g);
			float in_eye = 1.0 - smoothstep(0.9, 1.6, d);
			float t = loop * turns(blink_s) + 0.35;
			float s_in = (fract(t) - 0.5) * loop_s / turns(blink_s);
			float lid = 1.0 - smoothstep(0.35, 1.0, abs(s_in) / (BLINK * 0.5));
			float shut = in_eye * smoothstep(-0.25, 0.25, lid * 3.0 - 1.5 - g.y);
			float ember = 0.6 + 0.28 * wave(3.1, 0.0) + 0.12 * wave(0.7, 0.2) + 1.6 * flare;
			vec3 skin = texture(TEXTURE, (e.xy + vec2(src.x - e.x, -e.w * 1.9) - box.xy) / box.zw).rgb;
			float lit = in_eye * clamp(max(max(art.r - skin.r, art.g - skin.g), art.b - skin.b) * 5.0, 0.0, 1.0); // sama źrenica, bez powieki
			vec2 wide = (src - e.xy) / (e.z * vec2(1.0, 0.8));
			float halo = exp(-length(wide) * 0.75) * (0.3 + 0.5 * flare);
			col += (ember_air * halo + (art.rgb + ember_air * 0.8) * lit) * eye_glow * ember * (1.0 - lid) * amount;
			col = mix(col, skin, shut * amount);
		}
	}
	col += air * flash * 0.07;
	for (int i = 0; i < 4; i++) {
		vec4 s = lights[i];
		if (s.z > 0.0) {
			vec4 tint = light_tint[i];
			vec3 hue = tint.a < 0.5 ? air : tint.a < 1.5 ? tint.rgb : textureLod(plate, s.xy / art_px, 0.0).rgb;
			float d = length((light_kind[i].y > 0.5 ? src : here) - s.xy) / s.z;
			col *= 1.0 + s.w * light_kind[i].y * (1.0 - smoothstep(0.9, 1.7, d));
			col += hue * max(s.w, 0.0) * light_kind[i].x * exp(-d * 0.9);
		}
	}
	col *= 1.0 + bright;
	float mine = 1.0;
	if (piece >= 0) {
		vec2 part = textureLod(rig_map, src / art_px, 0.0).rg;
		mine = max(step(abs(part.r * 255.0 / 40.0 - float(piece)), 0.5), step(part.g, 0.02)); // szew dłoni na zakładkę
	}
	COLOR = vec4(col, art.a * mine * alpha);
}
