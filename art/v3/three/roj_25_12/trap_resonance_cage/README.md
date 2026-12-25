# Klatka Rezonansu (`trap_resonance_cage`)

three.js poza grą → `assets/sprites/v3/roj/trap_resonance_cage.png` (spoczynek) i `_work.png` (praca), 240×240, piksel 2 px.

    THREE_DIR=<…>/node_modules/three ./go.sh <katalog roboczy>   # rendery w raw/, podglad.png

- `scene.js` – bryły (1 jednostka = 1 komórka 2 px), dwa stany w `build(work)`: kąty pierścieni w `q`, duszek.
- `pack.py` – komórki 120×120 z przebiegów id/normalna/położenie, schodki tonów z tokenów, żar i zielony odblask, kontur.
