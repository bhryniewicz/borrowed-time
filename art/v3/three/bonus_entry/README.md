# Wejście w bonus ze stemplem („TRZYNASTKA” / „HAZARD PAY”)

three.js jako aparat poza grą; wspólny warsztat: `../controller/shot.js`, `../transitions/`.

- `blast.js` – wybuch wolumetryczny (raymarching) spod prostokąta stempla + snopy światła + filtr Kuwahary. Taśma bez
  barw, kolor z palety nadaje `shaders/bonus_blast.gdshader`.
- `slam.js` – żelazny stempel (rodzina `../transitions/stamp.js`), odłamki, skrawki druków, krople tuszu.
- `seal.js`, `seal_mask.png` – pieczęć z odrzuconej makiety (wariant C), gra jej nie używa.
- znak odcisku: `art/v3/gen_bonus_signs.py`.

1. `THREE_DIR=<pakiet three 0.188> node render.mjs <blast|slam> --out=<k>/<rodzaj>`
2. `python3 pack.py <k>` → `assets/sprites/v3/bonus_entry/`, potem `godot --headless --import`
   (obie taśmy: import „VRAM Compressed” z „High Quality” – BC7).

W grze: `scripts/ui/j4/bonus_stamp_entry.gd` (reżyseria: `reel_bonus.gd`), dźwięki `tools/audio/gen_bonus_entry_sfx.py`,
sonda `tests/scenes/bonus_stamp_probe.tscn`.
