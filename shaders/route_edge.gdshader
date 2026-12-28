// Pasek trasy dłuższy niż okno (scripts/ui/route/route_bar.gd): brzeg, za którym trasa ma ciąg dalszy, blaknie.
shader_type canvas_item;

uniform float width = 1000.0;      // okno paska (px paska)
uniform vec2 edge = vec2(32.0, 22.0);  // szerokość blaknięcia z lewej i z prawej
uniform vec2 more = vec2(0.0);     // 0–1: ile trasy jest schowane z lewej i z prawej

varying float at;

void vertex() {
	at = VERTEX.x;
}

void fragment() {
	vec2 k = clamp(vec2(at, width - at) / edge, 0.0, 1.0);
	vec2 a = mix(vec2(step(0.0, at), step(at, width)), k * k * (3.0 - 2.0 * k), more);
	COLOR.a *= a.x * a.y;
}
