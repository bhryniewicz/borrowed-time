# Animacje Generatora Pieczęci (`anim_trap_seal_generator`, rój 25.12.2026)

```
THREE_DIR=<…>/node_modules/three node render.mjs <katalog renderów>
python3 pack.py <katalog renderów> [katalog podglądu]
```

Wynik: `assets/sprites/v3/roj/anim_trap_seal_generator_idle.png` (6 klatek) i `_work.png` (8 klatek); klatka 240×240,
piksel ×2, kadr i kotwica jak `trap_seal_generator.png`, 10 kl./s.

- **`hit_frame` = 5** (licząc od 0): matryca wybija pieczęć – błysk, iskry, poświata na kolumnach.
- Praca: 0 spoczynek · 1–3 tłok w górę, żar i wskazówka rosną · 4 spadek · 5 uderzenie · 6 odbicie, rozżarzona
  pieczęć · 7 powrót, pieczęć stygnie.
- Spoczynek: żar w cylindrze i piecyku, proporzec, drgnięcia wskazówki (klatki 2 i 4).
- `frames.json` – stan każdej klatki (`n` = przesunięcie tłoka w komórkach, `heat`, `hand`, `wind`, `burst`, `seal`…).
- Klatka 0 obu taśm = sprite spoczynku co do piksela. Części nieruchome mają stałe światło i kontur; w pracy
  zmienia je tylko poświata (głównie klatki 5–7).
- Podgląd bierze kadr posadzki z katalogu roboczego sesji (`SCR` w `pack.py`).
