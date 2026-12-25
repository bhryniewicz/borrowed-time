# trap_sin_archive – Archiwum Grzechów (rodzina Pieczęci, rój 25.12.2026)

`./run.sh <katalog roboczy>` → `assets/sprites/v3/roj/trap_sin_archive.png` (spoczynek) i `trap_sin_archive_work.png` (praca),
oba 240×240 px, komórka 2 px, ten sam kadr + `podglad.png` w katalogu roboczym.

- `scene.js` – bryła; `build(0|1)` = klatka. Ruch: `e` (wysunięcie szuflady), `ph` (bęben i koła), `ck` (korba), karty w locie na końcu `build`.
- `render.mjs` – przebiegi `lit`, `red`, `id` + `parts_<klatka>.json`; `THREE_DIR` = pakiet three.
- `pack.py` – tony z ramp `RAMP` (tokeny i ich mieszanki), kontur, żar, iskry (z `trap_relic_mill`).
