# Animacje Rozdzielacza Klątw (`anim_trap_curse_splitter`, rój 25.12.2026)

```
THREE_DIR=<…>/node_modules/three node render.mjs <katalog renderów>
python3 pack.py <katalog renderów> [katalog podglądu]
```

Wynik: `assets/sprites/v3/roj/anim_trap_curse_splitter_idle.png` (6 klatek) i `_work.png` (8 klatek); klatka 240×240,
piksel ×2, kadr i kotwica jak `trap_curse_splitter.png`, 10 kl./s.

- **`hit_frame` = 5** (licząc od 0): klątwa rozszczepia się na trzy gałęzie i napełnia słoje.
- Praca: 0 spoczynek · 1–3 dźwignie przeskakują od brzegów do środka, zawory się obracają, wskazówki idą w czerwone
  pole, pieczęć się rozżarza · 4 jedna gruba klątwa spływa z pieczęci do węzła · 5 rozszczepienie · 6 resztki gałęzi,
  iskry, pełne słoje · 7 płyn opada, dźwignie wracają.
- Spoczynek: płyn w słojach (falowanie, bąble), pulsowanie pieczęci, proporzec, drgnięcia wskazówek (klatki 2 i 4).
- `frames.json` – stan klatki: `lev` (sześć dźwigni 0–1), `swing` (wskazówki), `valve`, `wind`, `full` / `heat` /
  `slosh` (płyn), `mark` (pieczęć), `seal` / `arc` / `jar` (poświata), `bolt` / `node` / `sparks` (klątwa).
- Kształt gałęzi: `TRUNK`, `FORK`, `TWIG` w `pack.py` (komórki 120×120).
- Klatka 0 obu taśm = sprite spoczynku co do piksela. Części nieruchome mają stałe światło; w pracy zmienia je tylko
  poświata i klątwa (głównie klatki 5–6).
- Podgląd bierze kadr posadzki z katalogu roboczego sesji (`SCR` w `pack.py`).
