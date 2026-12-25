# fx_sigil_shield – pieczęć-tarcza nad pułapką (25.12.2026)

`THREE_DIR=<pakiet three> node render.mjs <surowe>`, potem `python3 pack.py <surowe> <repo>/assets/sprites/v3/roj`.

- `scene.js` – bryły i pęknięcie (15 odłamków, voronoi w shaderze); render to dane: R światło, G część, B żar.
- `pack.py` – siatka 80×80 komórek po 2 px, tony z tokenów (`grace*`, `gold*`, `bone`, `void`), poświata i szyba.
- Taśmy, klatka 160×160: `fx_sigil_shield` i `_immune` 8 klatek w pętli (obrót o sektor 45°, puls), `_break` 6 klatek.
- Proponowane tempo: pętla 6–8 kl./s, pęknięcie 14 kl./s. Środek klatki ok. 5 px nad środkiem pułapki (nie zasłania paska życia).
