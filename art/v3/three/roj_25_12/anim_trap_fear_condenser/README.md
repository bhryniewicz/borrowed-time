# Animacje Kondensatora Strachu (`anim_trap_fear_condenser`, rój 25.12.2026)

`THREE_DIR=<…>/node_modules/three sh run.sh <katalog roboczy>` → `assets/sprites/v3/roj/anim_trap_fear_condenser_idle.png`
(6 klatek) i `_work.png` (8 klatek); klatka 240×240, piksel ×2, kadr i kotwica jak `trap_fear_condenser.png`, 10 kl./s.

- `scene.js`, `render.mjs` – kopia bez zmian ze sprite'a statycznego (jeden render; ruch powstaje w `pack.py`).
- `pack.py` – stan każdej klatki w tabelach `IDLE` / `WORK`; skrypt wypisuje różnice klatek i robi podglądy.
- **`hit_frame` = 5** (licząc od 0): wyładowanie między kryształami i do płyty.
- Praca: 0 spoczynek · 1–3 iskra pełznie po cewkach, czerwień i wskazówka rosną · 4 iskra w przewodach, pełne
  kryształy · 5 uderzenie · 6 dopalanie · 7 wygaszenie, dym.
- Klatka 0 obu taśm = sprite spoczynku co do piksela (przejście spoczynek ↔ praca bez skoku). Rama i podest zmieniają
  się tylko od błysku w klatkach 5–6 (samo światło, kontur stały).
