# anim_trap_relic_mill – animacje Młyna Relikwii (rój 25.12.2026)

`THREE_DIR=<pakiet three> ./run.sh <katalog roboczy>` → taśmy 240×240 px na klatkę (komórka 2 px, kadr i kotwica jak `trap_relic_mill.png`):

- `assets/sprites/v3/roj/anim_trap_relic_mill_idle.png` – 6 klatek, pętla, ok. 6–8 kl./s; klatka 0 = sprite spoczynku co do piksela.
- `assets/sprites/v3/roj/anim_trap_relic_mill_work.png` – 8 klatek, pętla, 10 kl./s, **`hit_frame` = 5** (licząc od 0): kamień siada na bryle,
  błysk szczeliny, najwięcej iskier, szczyt pyłu przy żarnach; pył nad skrzynką ma szczyt klatkę później.

`scene.js` – `pose(taśma, klatka)`: praca = żarno, koło i korba po 45° na klatkę (pełny obrót), zębnik 3 zęby na pętlę (celowo wolniej
niż wynika z przełożenia, inaczej migocze). `render.mjs` – przebiegi `lit/red/id/rest` + `bare` (scena bez części ruchomych, z ich cieniem z klatki 0).
`pack.py` – komórki nieruchome brane z klatki 0, szum materiału próbkowany po `rest` (plamy obracają się z częścią), pył `DUST`, iskry, smuga za korbą;
na końcu drukuje test bezruchu (ma być 0) i zgodność klatki 0 ze sprite'em.
