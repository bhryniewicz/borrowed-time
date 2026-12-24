// Wybuch spod stempla (taśma art/v3/three/bonus_entry/blast.js): R żar i promienie, G światło na dymie × krycie,
// B krycie dymu. Barwy tylko z palety: dym void-deep → wine → scab z fioletem w cieniu, żar scab → blood → alarm → bone.
// `frame`/`frame2`/`blend` – dwie sąsiednie klatki arkusza przenikają się, więc taśma 30/s jest płynna.
shader_type canvas_item;
render_mode blend_premul_alpha, unshaded;

uniform vec2 cell = vec2(0.1666, 0.1666);
uniform vec2 frame = vec2(0.0);
uniform vec2 frame2 = vec2(0.0);
uniform float blend = 0.0;
uniform float gain = 1.0;
uniform vec2 size_px = vec2(1600.0, 1200.0);  // taśma na ekranie
uniform vec2 box = vec2(430.0, 212.0);  // połowa odcisku (px): w środku dym opada od razu – tusz czytelny
uniform float tilt = 0.0;
uniform vec4 c_dark : source_color;
uniform vec4 c_violet : source_color;
uniform vec4 c_wine : source_color;
uniform vec4 c_scab : source_color;
uniform vec4 c_blood : source_color;
uniform vec4 c_alarm : source_color;
uniform vec4 c_bone : source_color;

vec2 at(vec2 f, vec2 uv) {
	return (f + clamp(uv, vec2(0.004), vec2(0.996))) * cell;
}

void fragment() {
	vec3 s = mix(texture(TEXTURE, at(frame, UV)).rgb, texture(TEXTURE, at(frame2, UV)).rgb, blend);
	float heat = s.r / 0.42 * gain;
	float a = s.b;
	float l = s.g / 0.55 / max(a, 0.05);
	vec3 smoke = mix(c_dark.rgb, c_violet.rgb, smoothstep(0.02, 0.22, l));
	smoke = mix(smoke, c_wine.rgb, smoothstep(0.16, 0.34, l));
	smoke = mix(smoke, c_scab.rgb, smoothstep(0.30, 0.75, l));
	vec3 fire = mix(c_scab.rgb * smoothstep(0.0, 0.16, heat), c_blood.rgb, smoothstep(0.12, 0.42, heat));
	fire = mix(fire, c_alarm.rgb, smoothstep(0.42, 0.85, heat));
	fire = mix(fire, c_bone.rgb, smoothstep(0.95, 1.7, heat));
	float fa = smoothstep(0.0, 0.55, heat);
	// żar świeci ponad dymem: dym przykrywa tło, ogień dokłada światło i w pełni zakrywa dopiero w jądrze
	vec3 col = smoke * a * (1.0 - fa) + fire * mix(0.9, 1.0, fa);
	float a_out = clamp(a * 0.92 * (1.0 - fa) + fa, 0.0, 1.0);
	vec2 p = (UV - 0.5) * size_px;
	vec2 q = abs(vec2(cos(tilt) * p.x + sin(tilt) * p.y, cos(tilt) * p.y - sin(tilt) * p.x)) - box;
	float d = length(max(q, vec2(0.0))) + min(max(q.x, q.y), 0.0);
	float ink = smoothstep(46.0, -14.0, d + (l - 0.3) * 40.0) * 0.94;
	col = mix(col, c_dark.rgb, ink);
	a_out = mix(a_out, 1.0, ink);
	COLOR = vec4(min(col, vec3(1.0)), a_out) * COLOR.a;
}
