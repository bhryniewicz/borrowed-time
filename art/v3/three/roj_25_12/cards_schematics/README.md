# Karty schematów pułapek (próba, 25.12.2026)

Rysunek konturowy z brył three.js: `scene.js` (4 pułapki) -> `render.mjs` (bufory numer ściany + głębokość + normalna,
164×138, bez AA) -> `pack.py` (kreska 1 px, kreskowanie cienia, papier, druk; tylko tokeny palety, alfa 0/255).

    THREE_DIR=<.../node_modules/three> node render.mjs <bufory>
    python3 pack.py <bufory> <repo>/assets/sprites/v3/roj

Karta 200×260. Miejsca na treść z gry (px karty): nazwa – dwie linie, x 14–104, linie na y 225 i 241;
stempel – ramka x 112–190, y 209–247 (stemple 480×237 -> 74×37).
