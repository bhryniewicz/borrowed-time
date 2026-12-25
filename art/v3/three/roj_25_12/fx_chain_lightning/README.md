# fx_chain_lightning – piorun łańcuchowy pułapki Tesla

three.js to aparat poza grą: `kit.js` (kopia z `../../skill_bolt/`, dodany parametr `min`), `sets.js` (łuk, trafienie),
`pack.py` (komórka 2 px, tokeny palety, twarda siatka), `podglad.py`. Całość z katalogu repo:

`THREE_DIR=<pakiet three> sh art/v3/three/roj_25_12/fx_chain_lightning/run.sh <roboczy> <kadr gry 1920x1080>`

- `assets/sprites/v3/roj/fx_chain_lightning.png` – 6 klatek 256x96 w rzędzie. Zaczep: start (0, 48), cel (232, 48).
  Klatki: 0 lider do 56% drogi, 1 pełny błysk, 2-3 przeskok kształtu, 4-5 gaśnięcie. Proponowane ok. 18 kl./s.
- `assets/sprites/v3/roj/fx_chain_lightning_hit.png` – 6 klatek 64x64, środek (32, 32). Start razem z klatką 1 łuku.
- Wstawianie: skala x = odległość / 232, skala y = clamp(skala x, 0,6, 1), obrót do celu, filtr Nearest.
- Kolory: `bone`, `bone-shade`, `alarm`, `blood`, `scab` (poświata z alfą i ditherem). W tokenach nie ma niebieskiego.
