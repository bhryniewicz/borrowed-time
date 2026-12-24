// Maszyna na nadgodzinach: ta sama bryła, zimniejsza i jaśniejsza, z przebiegającą po niej smugą światła.
// Kanały rysowania: R = położenie smugi 0…1, G = 1 płaska sylwetka (poświata), A = siła.
shader_type canvas_item;
render_mode unshaded;

uniform vec4 c_glow : source_color;
uniform vec4 c_shine : source_color;
varying vec4 k;
varying vec2 at_px;

void vertex() {
	k = COLOR;
	at_px = VERTEX;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	if (k.g > 0.5) {
		COLOR = vec4(c_glow.rgb, t.a * k.a);
	} else {
		vec2 q = floor(at_px / 3.0) * 3.0;
		float d = (q.x + q.y * 0.55 - mix(-60.0, 300.0, k.r)) / 17.0;
		float g = dot(t.rgb, vec3(0.299, 0.587, 0.114));
		vec3 c = mix(t.rgb, vec3(g) * c_shine.rgb, 0.45) * 1.45 + c_glow.rgb * 0.10;
		c += (g * 1.3 + 0.12) * c_shine.rgb * exp(-d * d);
		COLOR = vec4(c, t.a * k.a);
	}
}
