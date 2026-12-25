# Animacje Pompy Solnej (`anim_trap_salt_pump`)

```
export THREE_DIR=<…>/node_modules/three        # Playwright globalny
node render.mjs --out=<raw>                    # 14 stanów: 0–5 spoczynek, 6–13 praca
python3 pack.py <raw> [katalog podglądu]       # assets/sprites/v3/roj/anim_trap_salt_pump_{idle,work}.png
```

- Klatka 240×240 (piksel ×2), kadr i kotwica jak `trap_salt_pump.png`; 10 kl./s; `idle` 6 klatek, `work` 8, obie w pętli.
- **`hit_frame` = 4** (licząc od 0): sól uderza w kopczyk, wskazówka na maksimum, żar najjaśniejszy.
- Praca: 0 spoczynek · 1–2 korba rusza, strumień słabnie, ciśnienie rośnie · 3 sól wystrzela z wylotu · 4 uderzenie ·
  5 pełny strumień, odpryski · 6 szczyt kopczyka · 7 osypka. Koło robi 360° zgodnie z zegarem.
- Klatka 0 obu taśm = sprite spoczynku co do piksela.
- Stany klatek: `IDLE` / `WORK` w `scene.js`; żar (`GLOW`) i ziarno strumienia (`FLOW`) w `pack.py`.
- `pack.py` bierze światło części nieruchomych z klatki 0 i przerywa, gdy poza ruchem i odblaskiem żaru zmieni się piksel.
