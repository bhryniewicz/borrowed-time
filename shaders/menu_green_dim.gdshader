// Tło menu (MenuBackdrop): przygasza TYLKO zielone piksele w elipsie za znakiem „UNDEVIL INC.” – reszta tła bez zmian.
// Położenie liczone z wierzchołka, nie z UV (klatki pętli to wycinki atlasu). Do usunięcia przy wymianie grafiki tła.
shader_type canvas_item;

uniform vec2 box = vec2(1920.0, 1080.0);       // rozmiar kadru (px)
uniform vec2 center = vec2(0.672, 0.176);      // środek elipsy (ułamek kadru)
uniform vec2 radius = vec2(0.14, 0.2);         // pełne przygaszenie do tej granicy, dalej zanika
uniform vec4 shade : source_color;             // kolor chmur, w który schodzi zieleń
uniform float amount : hint_range(0.0, 1.0) = 0.88;

varying vec2 at;

void vertex() {
	at = VERTEX / box;
}

void fragment() {
	vec4 c = COLOR;  // tekstura × modulate
	float green = smoothstep(0.02, 0.1, c.g - max(c.r, c.b));
	float m = 1.0 - smoothstep(1.0, 1.4, length((at - center) / radius));
	COLOR.rgb = mix(c.rgb, shade.rgb, green * m * amount);
}
