// Zmiana bohatera z klatek three.js (CharEnter3D): klatka = przedmioty 3D + stara ilustracja (na lecących kawałkach,
// macierz ruchu każdego z `path`) × światło + nowa ilustracja × cień. Obie ilustracje są żywe – nie ma ich w taśmie.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D sheet : filter_linear, repeat_disable;
uniform sampler2D mask : filter_linear, repeat_disable;
uniform sampler2D path : filter_nearest, repeat_disable;
uniform sampler2D old_tex : source_color, filter_linear, repeat_disable;
uniform sampler2D new_tex : source_color, filter_linear, repeat_disable;
uniform vec2 grid = vec2(7.0);
uniform vec2 frame_px = vec2(960.0, 540.0);
uniform float frame = 0.0;
// Część klatki 16:9 widoczna w oknie (<= 1 na osi przyciętej), wstrząs (ułamek ekranu) i dojazd nowej ilustracji.
uniform vec2 cover = vec2(1.0);
uniform vec2 shake = vec2(0.0);
uniform float zoom = 1.0;

const int BLUR = 6;

vec2 cell(vec2 p) {
	vec2 q = clamp(p, 0.5 / frame_px, 1.0 - 0.5 / frame_px);
	return (vec2(mod(frame, grid.x), floor(frame / grid.x)) + q) / grid;
}

// Wiersz macierzy: kolumna `k` kawałka `id` na początku (s = 0) i końcu (s = 1) migawki.
vec3 column(int id, int k, float s) {
	int x = (id - 1) * 3;
	int y = int(frame) * 2;
	// 12 liczb kawałka leży w trzech pikselach RGBA: (c0.xyz c1.x)(c1.yz c2.xy)(c2.z …)
	vec4 a = mix(texelFetch(path, ivec2(x, y), 0), texelFetch(path, ivec2(x, y + 1), 0), s);
	vec4 b = mix(texelFetch(path, ivec2(x + 1, y), 0), texelFetch(path, ivec2(x + 1, y + 1), 0), s);
	vec4 c = mix(texelFetch(path, ivec2(x + 2, y), 0), texelFetch(path, ivec2(x + 2, y + 1), 0), s);
	return k == 0 ? a.xyz : (k == 1 ? vec3(a.w, b.xy) : vec3(b.zw, c.x));
}

// Stara ilustracja w miejscu `p` widziana przez kawałek `id`, rozmyta ruchem z czasu migawki.
vec3 old_at(int id, vec2 p) {
	if (id == 0 || id >= 255) {
		return texture(old_tex, p).rgb;
	}
	vec3 o = vec3(0.0);
	for (int i = 0; i < BLUR; i++) {
		float s = (float(i) + 0.5) / float(BLUR);
		vec3 q = mat3(column(id, 0, s), column(id, 1, s), column(id, 2, s)) * vec3(p, 1.0);
		o += texture(old_tex, clamp(q.xy / q.z, 0.0, 1.0)).rgb;
	}
	return o / float(BLUR);
}

int id_at(ivec2 t) {
	return int(texelFetch(mask, t, 0).g * 255.0 + 0.5);
}

void fragment() {
	vec2 p = (UV - 0.5) * cover + 0.5 - shake;
	vec2 at = cell(p);
	vec3 m = texture(mask, at).rgb;
	vec3 c = texture(sheet, at).rgb;
	c += texture(new_tex, (p - 0.5) / zoom + 0.5).rgb * m.b;
	if (m.r > 0.002) {
		// numeru kawałka nie wolno uśredniać – na styku dwóch kawałków miesza się ich obrazy (brzeg bez ząbków)
		vec2 g = at * vec2(textureSize(mask, 0)) - 0.5;
		ivec2 t = ivec2(floor(g));
		vec2 w = smoothstep(vec2(0.0), vec2(1.0), fract(g));
		int a = id_at(t);
		int b = id_at(t + ivec2(1, 0));
		int d = id_at(t + ivec2(0, 1));
		int e = id_at(t + ivec2(1, 1));
		vec3 o = old_at(a, p);
		if (a != b || a != d || a != e) {
			vec3 ob = b == a ? o : old_at(b, p);
			vec3 od = d == a ? o : (d == b ? ob : old_at(d, p));
			vec3 oe = e == b ? ob : (e == d ? od : old_at(e, p));
			o = mix(mix(o, ob, w.x), mix(od, oe, w.x), w.y);
		}
		c += o * m.r;
	}
	COLOR = vec4(c, 1.0);
}
