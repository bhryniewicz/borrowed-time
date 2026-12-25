// Doświetlenie pułapek z arkuszy autora (25.12.2026): bryły są prawie tak ciemne jak posadzka. Kontur i szczeliny
// zostają czarne, środek bryły jaśnieje, żar, zieleń i sól prawie bez zmian; plik PNG nietknięty. `lift` 0 = oryginał.
shader_type canvas_item;

uniform float lift : hint_range(0.0, 1.0) = 1.0;
uniform float black : hint_range(0.0, 0.3) = 0.075;  // poniżej tej jasności nic nie jaśnieje
uniform float gain : hint_range(1.0, 4.0) = 2.9;
uniform float grey : hint_range(0.0, 1.0) = 0.4;  // ile fioletu mgły gaśnie w metalu

void fragment() {
	vec3 src = COLOR.rgb;
	float m = max(max(src.r, src.g), max(src.b, 0.004));
	float up = black * 0.7 + max(m - black, 0.0) * gain;
	up = max(mix(up, m, smoothstep(0.22, 0.75, m)), min(m, up));
	float sat = 1.0 - min(min(src.r, src.g), src.b) / m;
	up = mix(up, max(m, min(up, m * 1.2)), smoothstep(0.4, 0.62, sat));  // żar i sztandary nie różowieją
	vec3 c = src * (up / m);
	float l = dot(c, vec3(0.299, 0.587, 0.114));
	c = mix(c, vec3(l) * vec3(1.02, 0.97, 1.08), grey * (1.0 - smoothstep(0.5, 0.75, sat)));
	COLOR.rgb = mix(src, c, lift);
}
