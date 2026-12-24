// Ikona jeszcze nieodblokowanej rzeczy jako rysunek piórem na papierze: sam kontur jednym atramentem i lekkie
// kreskowanie ciemnych miejsc, bez wypełnienia. `fill` 0…1 – prawdziwa ikona wsiąka od dołu (moment odblokowania).
shader_type canvas_item;

uniform vec4 ink : source_color = vec4(0.4, 0.3, 0.3, 1.0);
uniform float fill : hint_range(0.0, 1.0) = 0.0;
uniform vec2 px = vec2(0.0078); // jeden piksel ekranu w UV ikony
uniform float pen = 1.3; // grubość kreski (px ekranu)
uniform float hatch = 0.42;

// Ikona położona na białym papierze: barwa, a obok krycie.
vec4 tone(vec4 c, vec2 uv) {
	float on = c.a * step(0.0, uv.x) * step(uv.x, 1.0) * step(0.0, uv.y) * step(uv.y, 1.0);
	return vec4(mix(vec3(1.0), c.rgb, on), on);
}

void fragment() {
	vec2 at = UV / px;
	vec2 uv = UV + px * 0.9 * vec2(sin(at.y * 0.13) + sin(at.y * 0.31), sin(at.x * 0.11 + 2.0) + sin(at.x * 0.29)) * 0.6;
	vec2 d = px * pen;
	vec4 l = tone(texture(TEXTURE, uv - vec2(d.x, 0.0)), uv - vec2(d.x, 0.0));
	vec4 r = tone(texture(TEXTURE, uv + vec2(d.x, 0.0)), uv + vec2(d.x, 0.0));
	vec4 u = tone(texture(TEXTURE, uv - vec2(0.0, d.y)), uv - vec2(0.0, d.y));
	vec4 b = tone(texture(TEXTURE, uv + vec2(0.0, d.y)), uv + vec2(0.0, d.y));
	vec4 m = tone(texture(TEXTURE, uv), uv);
	// kontrast względem jasności miejsca – szczegóły ciemnych ikon też mają kreskę
	float lum = dot(l.rgb + r.rgb + u.rgb + b.rgb, vec3(0.0833));
	float inner = length(vec2(distance(r.rgb, l.rgb), distance(b.rgb, u.rgb))) / (0.25 + lum);
	float rim = length(vec2(r.a - l.a, b.a - u.a));
	float line = max(smoothstep(0.25, 0.7, inner) * 0.7, smoothstep(0.3, 0.7, rim));
	float dark = smoothstep(0.42, 0.18, dot(m.rgb, vec3(0.35, 0.45, 0.2))) * m.a;
	float stroke = smoothstep(1.7, 0.9, mod(at.x + at.y + sin(at.x * 0.2) * 0.8, 7.0));
	vec4 drawn = vec4(ink.rgb, ink.a * max(line, dark * stroke * hatch));
	float edge = 1.0 - UV.y + 0.05 * sin(UV.x * 17.0) + 0.03 * sin(UV.x * 41.0);
	COLOR = mix(drawn, texture(TEXTURE, UV), smoothstep(0.0, 0.08, fill * 1.2 - edge));
}
