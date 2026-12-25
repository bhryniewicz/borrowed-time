# Klatka Rezonansu v2 (`trap_v2_resonance_cage`, rój 25.12.2026)

Wersja pod 120 px. `THREE_DIR=<…>/node_modules/three sh run.sh <katalog roboczy> <zrzut planszy>` → `assets/sprites/v3/roj/`:
`trap_v2_resonance_cage.png` (240×240), `_idle.png` (6 kl., 5 kl./s), `_work.png` (8 kl., 10 kl./s). Komórka 2 px, kotwica: środek dołu.

- **`hit_frame` = 4** (od 0). Praca: 0 spoczynek · 1–3 pierścień obraca się, zieleń wypełnia latarnię i rury · 4 pierścień
  staje płasko, duszek zamknięty, fala · 5 fala odchodzi · 6–7 mgła uchodzi górą, wraca żar.
- Klatka 0 obu taśm = sprite spoczynku. Pierścień w pracy obraca się tylko w przód: 180° na pętlę (`poses.json`), w spoczynku kołysze się ±10°.
- `scene.js` – bryła nieruchoma i pierścień jako osobne warstwy; `pack.py` – kolory, stany klatek (`ST`), kontrola, podgląd.
- Bryła nieruchoma jest cieniowana raz, więc nie drga; w pracy zmienia się na niej tylko odblask latarni (czerwony → zielony).
