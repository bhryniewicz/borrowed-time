# spellfx_overtime – Nadgodziny (+3 s na zegar)

`THREE_DIR=<pakiet three> sh run.sh <katalog roboczy>` → trzy taśmy w `assets/sprites/v3/roj/`, podgląd i `fx_fragment.json`.
`scene.js` – sceny three.js, `pack.py` – siatka 2×2 px, tony z tokenów, warstwy z krycia, podgląd na zrzucie gry.

| taśma | klatka | klatek × kl./s | kotwica | hit_frame | „Ogranicz ruch” |
| --- | --- | --- | --- | --- | --- |
| `cast` | 144×176 | 12 × 18 | (72, 92) = `ctx.chamber` | 3 | 6 |
| `stream` | 232×320 | 12 × 18 | (92, 292) = `ctx.chamber` | 6 (piasek na obudowie licznika) | 6 |
| `hit` | 480×336 | 14 × 16, 2 rzędy (`cols` 8) | (240, 208) = `ctx.ground.get_center()` | 4 (skok wskazówki) | 7 |

`stream` to cała droga piasku na jednej nieruchomej taśmie: użyj `ctx.tape("stream", ctx.chamber)`, nie `ctx.fly`.
`hit` leży na warstwie `ground` (pod pułapkami); pole tarczy prawie puste, czytelne są obręcz, kreski i wskazówki.
Układ: `cast` od 0 s, `stream` od 0,15 s, `hit` od 0,4 s (uderzenie w 0,65 s). Bez trafień w stwory i bez błysku.
Kształt strugi jest policzony dla wnęki (1773, 895) i licznika (1661, 642); inny układ panelu = popraw `path` w `scene.js`.
