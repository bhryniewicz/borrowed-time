# trap_relic_mill – Młyn Relikwii (rój 25.12.2026)

`./run.sh <katalog roboczy>` → `assets/sprites/v3/roj/trap_relic_mill.png` (spoczynek) i `trap_relic_mill_work.png` (praca),
oba 240×240 px, komórka 2 px, ten sam kadr (można podmieniać klatki w miejscu) + `podglad.png` w katalogu roboczym.

- `scene.js` – bryła; `build(0|1)` = klatka. Obrót żaren `run.rotation.y`, kół `big`/`pin`, korby `ck`.
- `render.mjs` – przebiegi `lit` (światło z lewej-góry + cienie), `red` (żar), `id` (część + głębokość); `THREE_DIR` = pakiet three.
- `pack.py` – tony z ramp `RAMP` (tokeny i ich mieszanki), kontur, pył (`WORK`) i iskry.
