# Karty schematów – komplet 16 pułapek (25.12.2026)

Bryły pochodzą wprost ze scen `../trap_<id>/scene.js` (tylko czytane): `hook.js` podstawia się za `three` i łapie
siatki przy pierwszym renderze (poza spoczynku). `draw.js` dzieli je na powierzchnie i renderuje z ukosa bufory
164×138 bez AA; `pack.py` robi kreskę 1 px, papier i druk (tylko tokeny palety, alfa 0/255). Ton (żar / tkanina)
bierze z gotowych sprite'ów `trap_<id>.png`. Kąty kamery: `views.json`; ręczne poprawki tonu: `PAINT`, `PLAIN` w `pack.py`.

    THREE_DIR=<.../node_modules/three> node render.mjs <bufory> [id…]
    python3 pack.py <bufory> <repo>/assets/sprites/v3/roj [podglad.png]

Karta 200×260, PNG bez tekstu poza nazwą firmy w belce. Miejsca na treść z gry (px karty):
- nagłówek „SCHEMATIC" (do lewej, x 14) i numer (do prawej, x 190): y 31–47;
- nazwa – dwie linie: x 14–104, linie na y 225 i 241;
- stempel – ramka x 112–190, y 209–247 (stemple 480×237 -> 74×37).
