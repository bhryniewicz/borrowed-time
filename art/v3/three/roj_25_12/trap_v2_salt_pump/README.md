# Pompa Solna v2 (`trap_v2_salt_pump`)

```
export THREE_DIR=<…>/node_modules/three        # Playwright globalny
node render.mjs --out=<raw>                    # 14 stanów: 0–5 spoczynek, 6–13 praca
python3 pack.py <raw> [katalog podglądu]       # assets/sprites/v3/roj/trap_v2_salt_pump{,_idle,_work}.png
```

- Klatka 240×240 (piksel ×2), kotwica: środek dołu jak w v1 (dół y = 238); 10 kl./s; `idle` 6 klatek, `work` 8, obie w pętli.
- **`hit_frame` = 4** (od 0): tłok dobity do dna, sól uderza, wskazówka w czerwonym polu, żar najjaśniejszy.
- Praca: 0 spoczynek · 1–2 tłok w górę · 3 opada, sól rusza · 4 uderzenie · 5–6 pełny strumień, para · 7 powrót.
- Zębatka: 8 zębów, 4 szprychy, pętla = 90°, krok ≤ 18° (poniżej pół zęba 22,5°), więc nie „cofa się”.
- Klatka 0 obu taśm = `trap_v2_salt_pump.png`. `pack.py` wypisuje „DRGNĘŁO”, gdy zmieni się część nieruchoma.
