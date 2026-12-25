# trap_horn_crusher – Kruszarka Rogów

three.js = aparat poza grą. `scene.js` (bryły, światło, 4 przebiegi: id / nrm / lit / glow, 960×960) → `render.mjs` (Chromium)
→ `pack.py` (kratka 120×120, rampy tokenów, szwy, kontur, ×2) → `assets/sprites/v3/roj/trap_horn_crusher.png` i `_work.png`.

- Całość z podglądem: `bash run.sh` (ok. 10 s). THREE_DIR i katalog roboczy są ustawione w `run.sh`.
- Klatka `_work`: koła i walce obrócone o pół własnego zęba, odpryski rogu, mocniejszy żar; reszta bez zmian.
- Kadr: `yaw`, `pit`, `at`, `cam.zoom` w `render()`; kolory materiałów: `RAMP` / `GAIN` w `pack.py`.
