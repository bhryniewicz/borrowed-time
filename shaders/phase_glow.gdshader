// Poświata trybu (walka – czerwień, przygotowanie – zieleń) wzdłuż brzegów pola gry (PhaseHud): jednolite kolory z palety, spadek w stopniach
// z ditheru 4×4 na siatce `cell` px, więc bez gładkiego gradientu. Amount = siła 0…1.
shader_type canvas_item;

uniform vec4 inner : source_color;
uniform vec4 outer : source_color;
uniform vec2 rect_px = vec2(1400.0, 1080.0);
uniform float reach_px = 120.0;
uniform float rim_px = 16.0;
uniform float cell = 4.0;
uniform float steps = 40.0;
uniform float amount : hint_range(0.0, 1.0) = 0.0;

float bayer2(vec2 p) {
	p = floor(p);
	return fract(p.x * 0.5 + p.y * p.y * 0.75);
}

float edge(vec2 p, float w) {
	vec4 d = clamp(vec4(p.x, p.y, rect_px.x - p.x, rect_px.y - p.y) / w, 0.0, 1.0);
	vec4 k = 1.0 - (1.0 - d) * (1.0 - d);
	return 1.0 - k.x * k.y * k.z * k.w;
}

void fragment() {
	vec2 c = floor(UV * rect_px / cell);
	float dither = bayer2(c * 0.5) * 0.25 + bayer2(c);
	vec2 p = (c + 0.5) * cell;
	float a = floor(edge(p, reach_px) * amount * steps + dither) / steps;
	float rim = floor(edge(p, rim_px) * 3.0 + dither) / 3.0;
	COLOR = vec4(mix(inner.rgb, outer.rgb, clamp(rim, 0.0, 1.0) * 0.6), clamp(a, 0.0, 1.0));
}
