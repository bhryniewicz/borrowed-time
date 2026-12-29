# trap_damage – zniszczona pułapka (29–30.12.2026, ROBOCZE)

Pułapka ma dwa stany: zwykła i zniszczona (autor 30.12.2026).

`THREE_DIR=<pakiet three> ./run.sh <katalog podglądu>` → `scene.js` (three.js) → `render.mjs` (Chromium) → `pack.py`
(kratka 8×8 → piksel, tony z tokenów, ×2). `ONLY=wreck,spark` przerabia tylko podane taśmy.
Wynik: `assets/anim/trap_damage/trap_dmg_*.png`; klatki, tempo, kotwice: wpisy `trap_dmg_*` w `data/assets.json`.
`python3 stamp.py` – trójkątny znak `assets/ui/stamp/stamp_trap_broken.png` (tusz i odcisk jak inne pieczątki).

Piksel taśmy = piksel bryły `trap_v3_*` (płótno 120×120, plik ×2), więc nakładka zawsze ma skalę bryły. Mieszanie zwykłe
(nie addytywne). Gra: `scripts/ui/machine_damage_fx.gd` + `shaders/machine_damage.gdshader` (osmalenie i pęknięcia z maski).
