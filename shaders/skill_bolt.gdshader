// Wyładowania umiejętności „Burza”: taśma niesie samą jasność (gamma 2), tu dostaje barwę – biały rdzeń i zimna
// poświata, tym bardziej nasycona, im słabsza. Dodawane do obrazu; siła = alfa rysowania (może być > 1).
shader_type canvas_item;
render_mode blend_add, unshaded;

uniform vec4 c_core : source_color;
uniform vec4 c_halo : source_color;
uniform float sat = 3.2;  // nasycenie poświaty (potęga barwy tokenu)
varying float power;

void vertex() {
	power = COLOR.a;
}

void fragment() {
	float v = texture(TEXTURE, UV).r;
	v *= v;
	vec3 h = pow(c_halo.rgb / max(c_halo.r, max(c_halo.g, c_halo.b)), vec3(sat));
	vec3 col = h * v * 1.15 + c_core.rgb * smoothstep(0.30, 0.95, v);
	COLOR = vec4(col * power, 1.0);
}
