# fx_cage_hold, fx_soul_pull (rój 25.12.2026)

```
THREE_DIR=<…>/node_modules/three node render.mjs /tmp/raw
python3 pack.py /tmp/raw [<katalog podglądu> <zrzut gry>]     # → assets/sprites/v3/roj/
```

- `fx_cage_hold_back.png`, `fx_cage_hold_front.png` – 8 klatek 128×160 w poziomie, pętla (ok. 10 kl./s). Kolejność rysowania:
  back → stwór → front; ta sama pozycja i ta sama klatka. Stopy stwora na y = 138 klatki, środek x = 64; stwór ok. 108 px wysokości.
- `fx_soul_pull.png` – 8 klatek 96×128, jednorazowo (nie pętla); podstawa rozbłysku na y ≈ 120, środek x = 48.
- Piksel 2 px, filtr Nearest. Zacisk pierścieni i najjaśniejsze runy: klatka 0.
