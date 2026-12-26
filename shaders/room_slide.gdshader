// Przejście sal: obraz pola pod węzłem (świat stoi w miejscu) narysowany dwa razy – stara sala odjeżdża, nowa wjeżdża.
// Obie mają ten sam układ, więc wystarcza jeden żywy obraz. Pas muru między nimi rysuje room_transition.gd.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D screen_tex : hint_screen_texture, repeat_disable, filter_nearest;
uniform vec2 rect_size;  // węzeł, px
uniform vec2 room;  // sala, px (bez zapasu pod panelem)
uniform vec2 pos_old;  // lewy górny róg starej sali
uniform vec2 pos_new;
uniform vec4 inner;  // skąd wolno próbkować: x0, y0, x1, y1

varying vec2 local;

void vertex() {
	local = VERTEX;
}

void fragment() {
	vec2 k = vec2(dFdx(SCREEN_UV.x) / dFdx(local.x), dFdy(SCREEN_UV.y) / dFdy(local.y));
	bool old_first = pos_old.x + pos_old.y < pos_new.x + pos_new.y;
	vec2 a = old_first ? pos_old : pos_new;  // sala z lewej / z góry
	vec2 b = old_first ? pos_new : pos_old;
	bool vert = abs(pos_old.y - pos_new.y) > 0.5;
	bool in_a = vert ? local.y < a.y + room.y : local.x < a.x + room.x;
	vec2 q = clamp(local - (in_a ? a : b), inner.xy, inner.zw);
	COLOR = vec4(texture(screen_tex, SCREEN_UV + (q - local) * k).rgb, 1.0);
}
