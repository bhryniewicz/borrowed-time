// M10 (Grafik): piasek płynący w rurze drzewka Maszyny (README systemu: „kupione rury wypełnia piasek `flesh`
// z ziarnami `bone`”). Wzór pikseli przesuwa się skokowo (krok co 1/steps_per_s s – bez interpolacji) w kierunku
// `dir` (od napędu, BFS `run.upgrades.flow`). `progress` 0–1 = jak daleko od wlotu rura jest wypełniona (UI kwantyzuje
// do 5 kroków przy instalacji); reszta to puste wnętrze `col_empty`. Kolory podaje skrypt z `Pal` (tylko tokeny,
// bez alfy). `frozen` = „Ogranicz ruch” / pauza – wzór stoi.
shader_type canvas_item;

uniform vec4 col_empty : source_color;
uniform vec4 col_sand : source_color;
uniform vec4 col_grain : source_color;
uniform vec4 col_dark : source_color;
uniform vec2 size_px = vec2(16.0, 4.0);  // rozmiar wnętrza rury w pikselach rysunku
uniform vec2 dir = vec2(1.0, 0.0);       // (±1, 0) albo (0, ±1)
uniform float progress = 1.0;
uniform float steps_per_s = 8.0;
uniform bool frozen = false;

void fragment() {
	vec2 p = floor(UV * size_px);
	float len = abs(dir.x) > 0.5 ? size_px.x : size_px.y;
	float along = abs(dir.x) > 0.5 ? p.x : p.y;
	float across = abs(dir.x) > 0.5 ? p.y : p.x;
	float s = (dir.x + dir.y) > 0.0 ? along : (len - 1.0 - along);
	if (s >= floor(progress * len + 0.5)) {
		COLOR = col_empty;
	} else {
		float t = frozen ? 0.0 : floor(TIME * steps_per_s);
		float k = mod(s - t + across * 3.0, 7.0);
		COLOR = k < 1.0 ? col_grain : (k > 5.0 ? col_dark : col_sand);
	}
}
