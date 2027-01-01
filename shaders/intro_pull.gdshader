shader_type canvas_item;
// Intro: postać wciągana do lejka. Wierzchołki siatki jadą wzdłuż osi do `mouth`, im bliżej, tym szybciej i węziej.
uniform vec2 mouth;
uniform vec2 axis = vec2(1.0, 0.0);
uniform float reach = 700.0;
uniform float pull = 0.0;
uniform float clock = 0.0;
uniform float green = 0.0;
uniform vec4 tint : source_color;
varying float ahead;

void vertex() {
	vec2 r = VERTEX - mouth, side = vec2(-axis.y, axis.x);
	float a = dot(r, axis) / reach, b = dot(r, side) / reach;
	float near = exp(-max(0.0, a - 0.45) * 1.7);
	float a1 = a - pull * 1.75 * (0.30 + 0.85 * near);
	float squeeze = smoothstep(0.0, 0.45, pull);
	float w = mix(1.0, clamp(0.07 + 1.05 * max(a1, 0.0), 0.07, 1.0), squeeze * (0.35 + 0.65 * near));
	b = b * w + 0.035 * squeeze * min(max(a1, 0.0), 0.7) * sin(a1 * 9.0 + clock * 19.0);
	ahead = a1;
	VERTEX = mouth + (axis * a1 + side * b) * reach;
}

void fragment() {
	if (ahead < 0.0) {
		discard;
	}
	vec4 c = texture(TEXTURE, UV);
	float lum = dot(c.rgb, vec3(0.3, 0.59, 0.11));
	float k = green * smoothstep(0.9, 0.1, ahead);
	c.rgb = mix(c.rgb, tint.rgb * (0.30 + 1.6 * lum), k);
	COLOR = c;
}
