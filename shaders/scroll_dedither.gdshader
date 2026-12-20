// Zwój schematu (ReelBonusPrize, 20.12.2026; autor: bez szachownicy-poświaty przy krawędziach): pomija samotne
// piksele taśmy (najwyżej 1 z 4 sąsiadów kryjący) – kratkową „mgiełkę” wokół pergaminu – i miejsca między nimi.
// Taśmy animatora zostają bez zmian; filtr działa tylko przy rysowaniu. Kolor bez zmian (COLOR = tekstura × modulate).
shader_type canvas_item;

// kryjący piksel taśmy w odległości (dx, dy) od piksela p (poza teksturą – przycięty do brzegu)
#define S(dx, dy) (texelFetch(TEXTURE, clamp(p + ivec2(dx, dy), ivec2(0), sz - 1), 0).a > 0.5)
// samotny = najwyżej jeden kryjący sąsiad w krzyżu (kropki kratki, też te dotykające brzegu pergaminu)
#define N(dx, dy) (int(S(dx + 1, dy)) + int(S(dx - 1, dy)) + int(S(dx, dy + 1)) + int(S(dx, dy - 1)))
#define LONELY(dx, dy) (N(dx, dy) <= 1)

void fragment() {
	ivec2 sz = textureSize(TEXTURE, 0);
	ivec2 p = ivec2(floor(UV * vec2(sz)));
	if (S(0, 0)) {
		if (LONELY(0, 0)) {
			discard;
		}
	} else {
		// przezroczysty piksel: zostaje tylko brzeg prawdziwego kształtu (sąsiad kryjący i nie samotny)
		bool keep = (S(1, 0) && !LONELY(1, 0)) || (S(-1, 0) && !LONELY(-1, 0)) || (S(0, 1) && !LONELY(0, 1))
			|| (S(0, -1) && !LONELY(0, -1));
		if (!keep) {
			discard;
		}
	}
}
