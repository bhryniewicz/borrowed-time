// Wycinek postaci ożywionej ilustracji (scripts/ui/living_art.gd): siatka w px ilustracji, zginana w stawach.
// `rig_map` mówi, jak bardzo wierzchołek idzie za wycinkiem, więc miękki koniec zostaje zszyty z obrazem pod spodem.
// Oddech i paralaksa u nasady są te same co w living_art.gdshader.
shader_type canvas_item;

uniform sampler2D depth_map : filter_linear, repeat_disable;
uniform sampler2D move_map : filter_linear, repeat_disable;
uniform sampler2D rig_map : filter_nearest, repeat_disable; // lewa połowa: palec, luz w stawach; prawa: łapa, ramię, głowa
uniform vec2 art_px = vec2(1672.0, 941.0);
uniform vec4 box; // miejsce wycinka na ilustracji
uniform vec3 follow = vec3(1.0, 0.0, 0.0); // który kanał prawej połowy rig_map
uniform mat3 pose = mat3(1.0);
uniform float depth = 0.5;
uniform vec2 look = vec2(0.0);
uniform float push = 0.0;
uniform float breath_px = 0.0;
uniform float breath_s = 5.0;
uniform float loop = 0.0;
uniform float loop_s = 60.0;
uniform float amount = 0.0;
uniform int finger = -1; // łapa: każdy palec (z przyległą dłonią) to osobna siatka; -1 = wycinek bez palców
uniform vec4 joints; // nasada palca, dalsze kolanko
uniform vec2 tip;
uniform vec2 curl = vec2(0.0); // zgięcie w nich (rad)
uniform vec2 air_at = vec2(0.0);
uniform sampler2D plate : filter_linear, repeat_disable;
uniform vec4 eyes[4]; // x, y, pół szerokości, pół wysokości
uniform float eye_glow = 0.6;
uniform float flare = 0.0;
uniform float blink_s = 10.0;
uniform float flash = 0.0;

const float ZERO = 128.0 / 255.0;
const float BLINK = 0.28; // s
const vec2 BEND = vec2(-9.0, 11.0); // px wzdłuż palca, na których staw się zgina

varying vec2 exact;
varying vec2 snapped;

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
	vec3 bones = textureLod(rig_map, vec2(uv.x * 0.5, uv.y), 0.0).rgb;
	float w = dot(textureLod(rig_map, vec2(uv.x * 0.5 + 0.5, uv.y), 0.0).rgb, follow);
	vec3 dm = textureLod(depth_map, uv, 0.0).rgb;
	vec3 mm = textureLod(move_map, uv, 0.0).rgb;
	vec2 p = px;
	if (finger >= 0) {
		vec2 near = normalize(joints.zw - joints.xy);
		vec2 bow = normalize(near + normalize(tip - joints.zw));
		float root = smoothstep(BEND.x, BEND.y, dot(px - joints.xy, near)) * bones.g;
		float knee = min(smoothstep(BEND.x, BEND.y, dot(px - joints.zw, bow)) * bones.b, root);
		p = spin(p, joints.zw, curl.y * knee);
		p = spin(p, joints.xy, curl.x * root);
	}
	p = mix(p, (pose * vec3(p, 1.0)).xy, w);
	float d = mix(dm.r, depth, w);
	p += (look * (d - 0.4) + (px - art_px * 0.5) * push * d) * amount;
	p += (mm.rg - ZERO) * 2.0 * breath_px * (0.5 + 0.5 * wave(breath_s, -mm.b)) * amount;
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
	float light = 0.0;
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
			float lit = in_eye * clamp((art.g - skin.g) * 5.0, 0.0, 1.0); // sama źrenica, bez powieki
			vec2 wide = (src - e.xy) / (e.z * vec2(1.0, 0.8));
			float halo = exp(-length(wide) * 0.75) * (0.3 + 0.5 * flare);
			col += (air * halo + (art.rgb + air * 0.8) * lit) * eye_glow * ember * (1.0 - lid) * amount;
			col = mix(col, skin, shut * amount);
		}
	}
	col += air * flash * 0.07;
	float own = 1.0;
	if (finger >= 0) {
		vec2 part = textureLod(rig_map, src / art_px * vec2(0.5, 1.0), 0.0).rg;
		own = max(step(abs(part.r * 255.0 / 40.0 - float(finger)), 0.5), step(part.g, 0.06)); // szew dłoni na zakładkę
	}
	COLOR = vec4(col, art.a * own);
}
