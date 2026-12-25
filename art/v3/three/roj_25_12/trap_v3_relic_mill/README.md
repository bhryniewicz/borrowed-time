# trap_v3_relic_mill – Młyn Relikwii bez złota (25.12.2026)

`THREE_DIR=<pakiet three> ./run.sh <katalog roboczy>` → `assets/sprites/v3/roj/trap_v3_relic_mill.png` (240×240),
`_idle.png` (6 kl.), `_work.png` (8 kl., **`hit_frame` = 5**, licząc od 0). Bryła, kadr, kotwica i ruch jak w `anim_trap_relic_mill`.

Zmienione tylko kolory: `brass` → `steel` (jasna stal z blikiem) i `steel_d` (obręcz manometru), iskry bez złota,
smuga za korbą w `void`, proporzec w ciemniejszym bordo. Zieleń: tylko pęk ziół. Prądu brak, więc bez `volt`.
`volt-dark` to jedynie domieszka chłodu w stali. `pack.py` na końcu drukuje sprawdzenie złota, alfy i liczby pikseli niebieskich/zielonych.
