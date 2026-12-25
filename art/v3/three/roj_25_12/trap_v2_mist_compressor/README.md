# Kompresor Mgły v2 (`trap_v2_mist_compressor`, rój 25.12.2026)

Wersja pod 120 px na ekranie (kratka 120×120, zapis ×2 = 240×240, kotwica: środek dołu jak w v1, 10 kl./s).
Wynik w `assets/sprites/v3/roj/`: `trap_v2_mist_compressor.png`, `_idle.png` (6 kl.), `_work.png` (8 kl.).

    THREE_DIR=<…>/node_modules/three sh run.sh <katalog roboczy> <plansza.png>

- `scene.js` – bryły; `render.mjs` – kąty wentylatora, skok zaworu, tło pod proporcem; `pack.py` – paleta, ruch, kontrola;
  `preview.py` – porównanie z v1, maska zmian, GIF.
- **`hit_frame` = 5** (od 0). Praca: 0 spoczynek · 1–4 zasysanie mgły, kolba i wskazówka rosną · 5 kolba pełna, wskazówka
  na czerwonym, czerwony zawór skacze i syczy · 6–7 para rzednie, ciśnienie spada.
- Klatka 0 obu taśm = sprite spoczynku. Wentylator: 3 łopaty (podziałka 120°), 20° na klatkę w spoczynku, 45° w pracy
  – zawsze poniżej pół podziałki, więc koło się nie cofa.
