# „Krwawy deszcz” i „Nadgodziny” – taśmy z three.js

Aparat poza grą, jak `../skill_bolt/` (wspólny `render.mjs`):

1. `THREE_DIR=<pakiet three 0.188> node ../skill_bolt/render.mjs splash0,splash1,splash2,gush,lamp --dir=. --out=<k>`
2. z katalogu repo: `python3 art/v3/three/skill_fx/pack.py <k>`, potem `godot --headless --import`

- `splash0…2` – rozbryzg kropli (12 klatek, 30/s), `gush` – chlust z automatu przez pole (14 klatek, 30/s);
- `lamp` – lampa alarmowa, 24 klatki = pół obrotu.

Deszcz, kałuże, snopy lamp i stempel to shadery (`shaders/skill_rain_*`, `skill_shift_*`), bez taśm.
W grze: `scripts/ui/reel_skill_rain_show.gd`, `reel_skill_shift_show.gd`.
