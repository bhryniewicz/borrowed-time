# Destylator Ektoplazmy v2 (`trap_v2_ecto_still`, rój 25.12.2026)

Wersja pod 120 px na ekranie. `THREE_DIR=<pakiet three> sh run.sh <katalog roboczy> <zrzut planszy>` → `assets/sprites/v3/roj/`:
`trap_v2_ecto_still.png` (240×240), `_idle.png` (6 kl.), `_work.png` (8 kl.); kratka 120×120 ×2, kotwica jak w v1 (dół bryły w wierszu 230).

- `scene.js` – bryła; ruszają się koło zaworu, wskazówka, proporzec, pęcherze (nie rzucają cienia). `pack.py` – tony, płyn, bąble, znak ducha, mgła, kropla. `preview.py` – podgląd i kontrola części nieruchomych.
- **`hit_frame` = 6** (od 0). Praca: 0 spoczynek · 1–3 mgła zasysana do wylotu, płyn i wskazówka rosną · 3–4 zbiera się kropla · 5 spada · 6 uderza w kocioł · 7 opada.
- Klatka 0 obu taśm = sprite spoczynku. Koło zaworu: 4 szprychy, 22,5° na klatkę (1/4 podziałki), 180° na pętlę.
- Mgła ma alfę pośrednią (4 poziomy) – nie progować.
