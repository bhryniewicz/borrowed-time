# Boss główny – figura w sali (29.12.2026, ROBOCZE)
`figure.js` – bryła SDF i pozy 5 taśm (idle 8, walk 12, attack 6, hit 3, die 8); `look_toy.json` – barwy na ekranie. Narzędzia: `../../bossy/kit/`.
```
export THREE_DIR=<pakiet three>;  B=art/v3/three/boss_figures/main;  K=art/v3/three/bossy/kit
node $K/render.mjs $B <raw> [idle:0 …]  &&  python3 $K/toy.py $B <raw> <klatki> boss_main [idle:0 …]
python3 $K/pack_same.py <raw> <klatki> boss_main [--gra]      # --gra: zapis taśm do assets/anim/boss/ i sprite'a, potem import
```
Wzór: `bosscard_main_boss`, medalion `boss_bar_medal_main`. Kadry, klatki i kotwice jak w `data/assets.json`.
