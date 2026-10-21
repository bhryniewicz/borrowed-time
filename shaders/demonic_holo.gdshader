// Karta Losu rzadkosci 7 (Demonic): tlo w ukosne paski przesuwajace sie po przekatnej.
// Nakladaj na wezel TLA karty (ColorRect/TextureRect pod ilustracja i tekstem), nie na cala karte.
// Kolory i proporcje z planszy 05: VOID 6 px, VOID-2 2 px, SCAB 1 px, kat 135 stopni.
shader_type canvas_item;

uniform vec4 c_void : source_color = vec4(0.106, 0.102, 0.114, 1.0);   // #1b1a1d
uniform vec4 c_void2 : source_color = vec4(0.141, 0.137, 0.165, 1.0);  // #24232a
uniform vec4 c_scab : source_color = vec4(0.431, 0.090, 0.098, 1.0);   // #6e1719
// szerokosc pelnego wzoru w pikselach gry (6+2+1 z planszy przy skali x2 = ok. 5 px w grze)
uniform float period_px = 9.0;
// piksele na sekunde; 0 = stoi (opcja "ogranicz ruch")
uniform float speed = 6.0;
// rozmiar wezla w pikselach gry (ustaw ze skryptu: size)
uniform vec2 node_size = vec2(64.0, 96.0);

void fragment() {
	vec2 px = floor(UV * node_size);              // kwantyzacja do pikseli gry
	float d = mod(px.x + px.y + floor(TIME * speed), period_px);
	vec4 col = c_void;
	if (d >= 6.0) col = c_void2;
	if (d >= 8.0) col = c_scab;
	COLOR = vec4(col.rgb, texture(TEXTURE, UV).a * col.a);
}
