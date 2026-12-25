# Kondensator Strachu v2 (`trap_v2_fear_condenser`, rój 25.12.2026)

Wersja pod 120 px na ekranie. `THREE_DIR=<…>/node_modules/three sh run.sh <katalog roboczy>` → `assets/sprites/v3/roj/`:
`trap_v2_fear_condenser.png` (240×240), `_idle.png` (6 kl.), `_work.png` (8 kl.); piksel ×2, kotwica środek dołu, 10 kl./s.

- `scene.js` – dwie warstwy: nieruchoma rama i kryształy; `render.mjs` – przebiegi; `pack.py` – paleta, ruch, prąd, kontrola, podgląd.
- **`hit_frame` = 5** (od 0). Praca: 0 spoczynek · 1–3 iskra po cewkach i przewodach, poziom strachu rośnie, kryształy
  zsuwają się · 4 styk · 5 odrzut i wyładowanie · 6 dopalanie, dym · 7 prawie puste kryształy.
- Klatka 0 obu taśm = sprite spoczynku. Rama zmienia się tylko pod prądem, płomieniami i błyskiem (kl. 5–6).
