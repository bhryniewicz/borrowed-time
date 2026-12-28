# trap_damage – uszkodzone i zniszczone pułapki (29.12.2026, ROBOCZE)

`THREE_DIR=<pakiet three> ./run.sh <katalog podglądu>` → `scene.js` (three.js) → `render.mjs` (Chromium) → `pack.py`
(kratka 8×8 → piksel, tony z tokenów, ×2). `ONLY=wisp,smoke` przerabia tylko podane taśmy.
Wynik: `assets/anim/trap_damage/trap_dmg_*.png`; klatki, tempo, kotwice: wpisy `trap_dmg_*` w `data/assets.json`.

Piksel taśmy = piksel bryły `trap_v3_*` (płótno 120×120, plik ×2), więc nakładka zawsze ma skalę bryły. Mieszanie zwykłe
(nie addytywne). Gra: `scripts/ui/machine_damage_fx.gd` + `shaders/machine_damage.gdshader` (osmalenie i pęknięcia z maski).
