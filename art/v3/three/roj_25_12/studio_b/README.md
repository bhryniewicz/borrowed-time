# studio_b – plansza studia: świeca pod szyldem nad drzwiami lochu

`scene.js` + `render.mjs` (three.js, osobny render na światło) → `paint.py` (relighting, mgła, pędzel, tusz) → tło i znak;
`tape.py` → taśma płomienia 12 × 200×240 (0–3 zapalenie, 4–11 pętla); `preview.py` → podgląd z nazwą fontem gry.
Uruchomienie: `THREE_DIR=<pakiet three> ./go.sh <katalog roboczy z fragment.json> [x = bez renderu]`.
Nazwy studia nie ma w grafice – miejsce na nią i pozycje warstw są w `fragment.json`.
