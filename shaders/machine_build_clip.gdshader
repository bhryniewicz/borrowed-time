// Maszyna wyjeżdżająca z gniazda (machine_build_fx.gd): część bryły, która jest jeszcze pod posadzką, widać tylko przez
// otwór – przednia krawędź otworu ją ucina; w głębi szybu jest ciemniej. `flash` zalewa sylwetkę barwą błysku.
// Współrzędne lokalne węzła (VERTEX), więc działa też z klatkami AtlasTexture.
shader_type canvas_item;

uniform vec2 foot = vec2(0.0);      // punkt podstawy Maszyny w układzie węzła
uniform float sink = 0.0;           // o ile podstawa jest pod posadzką (px)
uniform vec2 hole = vec2(66.0, 33.0);  // półosie otworu
uniform vec2 centre = vec2(0.0);    // środek otworu względem punktu podstawy
uniform float depth = 100.0;        // głębokość pełnego zaciemnienia (px)
uniform float dim = 0.0;
uniform vec4 shade : source_color = vec4(0.1, 0.1, 0.1, 1.0);
uniform vec4 light : source_color = vec4(1.0);
uniform float flash = 0.0;

varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 p = local - foot;
	float under = p.y + sink;  // > 0: ten punkt bryły jest pod posadzką
	vec2 q = p + vec2(0.0, sink) - centre;
	float u = clamp(abs(q.x) / hole.x, 0.0, 1.0);
	float cut = q.y - hole.y * sqrt(1.0 - u * u);
	COLOR.a *= mix(1.0, clamp(0.5 - cut, 0.0, 1.0), clamp(under, 0.0, 1.0) * step(0.01, sink));
	COLOR.rgb = mix(COLOR.rgb, shade.rgb, dim * clamp(under / depth, 0.0, 1.0));
	COLOR.rgb = mix(COLOR.rgb, light.rgb, flash);
}
