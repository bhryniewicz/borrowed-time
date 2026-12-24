# Wejście w bonus ze stemplem (makieta, 25.12.2026)

three.js jako aparat poza grą; wspólny warsztat: `../controller/shot.js`, `../transitions/`.

- `blast.js` – wybuch wolumetryczny (raymarching) + snopy światła + filtr Kuwahary; `blast` spod prostokąta stempla,
  `blast_seal` spod okrągłej pieczęci. Taśma bez barw, kolor z palety nadaje `shaders/bonus_blast.gdshader`.
- `slam.js` – `slam`: stempel, odłamki, skrawki druków; `wax`: same odłamki laku.
- `seal.js` – pieczęć lakowa (jedna klatka), `pack.py` tnie ją na kawałki; pękanie i rozrzut robi kod.
- znaki odcisków i `seal_mask.png`: `art/v3/gen_bonus_signs.py`.

1. `THREE_DIR=<pakiet three 0.188> node render.mjs <blast|blast_seal|slam|wax|seal> --out=<k>/<rodzaj>`
2. `python3 pack.py <k>` → `assets/sprites/v3/bonus_entry/`, potem `godot --headless --import`.

Pokaz: `scripts/ui/j4/bonus_stamp_entry.gd`, sonda `tests/scenes/bonus_stamp_probe.tscn` (`--variant=0|a|b|c`).
