// E5b (wzorzec v3 `full/upgradetree`): napęd drzewka Maszyny w kolorze kości – przemalowanie ciemnej zębatki v3
// (`cog_hub` i taśma `cog_hub_spin`) wg jasności: linie `ink`, cień `flesh-dark`, środek `bone-shade`, blik `bone`.
// Środek (klepsydra na tarczy, promień `keep_r` ułamka kadru) zostaje bez zmian. Kolory podaje skrypt z `Pal`.
// Promień liczony we współrzędnych węzła (VERTEX), więc działa też dla klatek taśmy z atlasu.
shader_type canvas_item;

uniform vec4 col_line : source_color;
uniform vec4 col_dark : source_color;
uniform vec4 col_mid : source_color;
uniform vec4 col_light : source_color;
uniform vec2 box_size = vec2(180.0, 180.0);
uniform float keep_r = 0.30;
uniform float line_l = 0.07;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec4 t = texture(TEXTURE, UV);
	float r = length(local / box_size - vec2(0.5));
	float l = dot(t.rgb, vec3(0.299, 0.587, 0.114));
	vec3 c = l < line_l ? col_line.rgb : (l < 0.16 ? mix(col_dark.rgb, col_mid.rgb, smoothstep(line_l, 0.16, l))
		: mix(col_mid.rgb, col_light.rgb, smoothstep(0.16, 0.34, l)));
	float keep = 1.0 - smoothstep(keep_r - 0.01, keep_r + 0.01, r);
	COLOR = vec4(mix(c, t.rgb, keep), t.a);
}
