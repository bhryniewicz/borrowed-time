# Kondensator Strachu (`trap_fear_condenser`, rój 25.12.2026)

`THREE_DIR=<…>/node_modules/three sh run.sh <katalog roboczy>` → `assets/sprites/v3/roj/trap_fear_condenser.png`
(spoczynek) i `trap_fear_condenser_work.png` (iskra, jaśniejsza płyta); oba 240×240, ta sama kotwica, piksel ×2.

- `scene.js` – bryły (1 jednostka = 1 komórka siatki 120×120) i przebiegi: część/materiał/ścianka, światło, żar, iskra.
- `pack.py` – rampy z tokenów, kontur, żar, iskry (`main` / `side` / `tips`), manometr; drugi argument = podgląd.
