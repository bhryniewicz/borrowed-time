// Nikłe światło na kamieniach wokół naczynia Alembiku (AlembicSlot): dodaje do tła jego własny rysunek z większym
// kontrastem, w miękkiej plamie – widać krawędzie stopni, a sama ilustracja zostaje bez zmian.
shader_type canvas_item;
render_mode blend_add;

uniform vec4 region = vec4(0.0, 0.0, 1.0, 1.0); // wycinek ilustracji pod prostokątem (UV: x, y, szer., wys.)
uniform vec4 tint : source_color = vec4(1.0);   // zimna barwa żelaza; a = ile jej wszędzie w plamie
uniform float dark = 0.095; // poniżej tej jasności nic nie dodaje
uniform float gain = 2.2;

void fragment() {
	vec3 art = texture(TEXTURE, region.xy + UV * region.zw).rgb;
	float spot = 1.0 - smoothstep(0.0, 1.0, length(UV * 2.0 - 1.0));
	COLOR = vec4(max(art - dark, 0.0) * gain + tint.rgb * tint.a, spot);
}
